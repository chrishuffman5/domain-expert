# PowerDNS Architecture Reference

## Suite Overview

PowerDNS consists of three separate products with distinct roles:

```
                                    ┌──────────────────────┐
                                    │   PowerDNS Auth 5.x  │
                                    │   (Authoritative)    │
                     ┌──────────►   │   gmysql/gpgsql/...  │
                     │              └──────────────────────┘
┌────────────────┐   │
│  DNSdist 2.x   │───┤
│  (Frontend)    │   │              ┌──────────────────────┐
│  DoH/DoT/LB   │   └──────────►   │  PowerDNS Recursor   │
└────────────────┘                  │  5.4 (Recursive)     │
                                    │  DNSSEC/RPZ/Lua      │
                                    └──────────────────────┘
```

- **Auth**: answers queries for hosted zones; never recurses
- **Recursor**: performs recursive resolution; never hosts zones
- **DNSdist**: frontend load balancer, protocol terminator, firewall

## Authoritative Server 5.x

### Backend Architecture

```
Query ──► Receiver/Distributor threads ──► Backend lookup ──► Cache ──► Response
                                              │
                     ┌────────────────────────┤
                     │                        │
                 ┌───┴───┐              ┌─────┴─────┐
                 │ gmysql│              │  gpgsql   │
                 │ MariaDB│             │ PostgreSQL│
                 └───────┘              └───────────┘
```

- **Receivers**: packet I/O threads handling query distribution
- **Distributors**: distribute queries to backend worker threads
- **Packet cache**: per-answer cache keyed on question section
- **Query cache**: backend query result cache

### Backend Details

**gmysql (MySQL/MariaDB)**:
- Most commonly used production backend
- Schema: `domains`, `records`, `domainmetadata`, `cryptokeys` tables
- Database replication can carry zone data between servers (native replication)

**gpgsql (PostgreSQL)**:
- Same schema concept as gmysql with PostgreSQL syntax
- Supports views from 5.2 (pre-release)

**gsqlite3 (SQLite3)**:
- Single-file database; no daemon required
- Suitable for development, testing, small deployments
- Not recommended for high-query-rate production

**ldap (LDAP)**:
- Maps DNS records to LDAP entries
- ISP/hosting environments with existing LDAP infrastructure

**bind (zone files)**:
- RFC-compliant zone file format
- Legacy compatibility for migration from BIND
- Supports `named.conf`-style zone declarations

**pipe (external process)**:
- Pipes queries to an external process via stdin/stdout
- Protocol: tab-separated question/answer pairs
- Use case: custom resolution logic in any language

**remote (JSON/REST/Unix socket)**:
- Sends queries to external HTTP/Unix socket service as JSON
- Use case: integration with external databases, APIs, or custom resolvers

### DNSSEC Implementation

- **Online signing**: zone data stored unsigned; signing happens at query time
- **Key storage**: key material stored in database (`cryptokeys` table)
- **pdnsutil** commands for key management:
  ```bash
  pdnsutil zone secure example.com          # generate keys, enable signing
  pdnsutil zone set-nsec3 example.com       # switch to NSEC3
  pdnsutil zone unset-nsec3 example.com     # revert to NSEC
  pdnsutil zone show example.com            # display keys and DS records
  pdnsutil zone add-key example.com ksk active published ecdsa256  # add key
  pdnsutil zone remove-key example.com <id> # remove key
  pdnsutil zone activate-key example.com <id>  # activate key
  pdnsutil zone deactivate-key example.com <id>  # deactivate key
  ```

- **Algorithm support**: ED25519 (recommended), ED448, ECDSA P-256, ECDSA P-384, RSA (2048+)
- **NSEC3**: opt-in enumeration defense; configurable iterations and salt
- **Signatures**: refreshed automatically
- **Key rollovers**: operator-driven; publish the new DS at the parent (or CDS/CDNSKEY where the parent consumes it)

### REST API

Base URL: `http://<server>:8081/api/v1/servers/localhost/`

| Method | Endpoint | Action |
|---|---|---|
| GET | `/zones` | List all zones |
| POST | `/zones` | Create zone |
| GET | `/zones/{zone}` | Get zone details + records |
| PATCH | `/zones/{zone}` | Add/modify/delete records |
| DELETE | `/zones/{zone}` | Delete zone |
| PUT | `/zones/{zone}/notify` | Send NOTIFY to secondaries |
| PUT | `/zones/{zone}/axfr-retrieve` | Retrieve zone via AXFR |
| GET | `/zones/{zone}/cryptokeys` | List DNSSEC keys |

Authentication: `X-API-Key` header. Enable with `api=yes` and `api-key=<secret>` in `pdns.conf`.

### LUA Records and Scripts

Dynamic answers use `LUA` records. Auth also has a DNS Update policy script (`lua-dnsupdate-policy-script`). Query-pipeline hooks such as `preresolve` are Recursor features.

### Views (5.0+, experimental)

- A network (CIDR) maps to a view name; the narrowest network wins, order is irrelevant
- A view selects zone variants such as `example.com..internal`; other zones resolve normally
- Requires `views=yes` and the zone cache; LMDB backend, PostgreSQL from 5.2
- Managed with `pdnsutil network` / `pdnsutil view` or the HTTP API

## Recursor 5.4

### Architecture

```
Query ──► Receiver threads ──► MTasker (cooperative threads) ──► Iterator
                                        │                            │
                                   ┌────┴────┐                  ┌───┴────┐
                                   │  Cache  │                  │  RPZ   │
                                   │(answers)│                  │ Engine │
                                   └─────────┘                  └────────┘
```

- **MTasker**: cooperative multi-threaded query processing
- **Iterator**: recursive resolution state machine
- **Cache**: response cache with DNSSEC-aware entries
- **RPZ engine**: policy evaluation against loaded RPZ feeds

### YAML Configuration (required by default since 5.2)

Key sections:
```yaml
incoming:
  listen: ["0.0.0.0:53"]
  allow_from: ["127.0.0.0/8", "10.0.0.0/8"]

outgoing:
  source_address: ["0.0.0.0"]

dnssec:
  validation: validate

recursor:
  forward_zones_recurse:
    - zone: "."
      forwarders: ["8.8.8.8", "1.1.1.1"]
  forward_zones:
    - zone: internal.corp
      forwarders: ["10.0.0.53"]
  rpzs:
    - name: threat.rpz.example
      addresses: ["192.0.2.4"]
      defpol: NXDOMAIN

recordcache:
  max_entries: 1000000
  max_negative_ttl: 3600
  serve_stale_extensions: 120

logging:
  loglevel: 4
```

### DNSSEC Validation

- Built-in root zone trust anchors; `trustanchorfile` can supply updated ones
- Validation modes: off, process-no-validate, process (default), log-fail, validate
- Validation state is available to Lua hooks
- Negative trust anchors: override validation for specific domains with known DNSSEC issues

### RPZ Implementation

- Multiple RPZ feeds loaded simultaneously with priority ordering
- Zone sources: AXFR/IXFR from a primary, local file
- Override policies: Custom (CNAME), Drop, NXDOMAIN, NODATA, Truncate, NoAction
- Triggers: qname, client-ip, response-ip, nsdname, nsip
- `seedFile`/`dumpFile`: load large zones from disk at startup

### Lua Scripting

```lua
function preresolve(dq)
    if dq.qname:equal(newDN("blocked.example.com")) then
        dq:addAnswer(pdns.A, "0.0.0.0")
        return true
    end
    return false
end
```

Hooks: `preresolve`, `postresolve`, `nxdomain`, `nodata`, `preoutquery`, `ipfilter`.

## DNSdist 2.x

### Load Balancing Policies

| Policy | Description |
|---|---|
| leastOutstanding | Route to backend with fewest pending queries |
| wrandom | Weighted random distribution |
| whashed | Weighted, sticky by query name hash |
| roundrobin | Sequential rotation |
| firstAvailable | First healthy backend |
| chashed | Consistent hashing (query name based) |

### DoH / DoT / DoQ Frontend

- **DoT (DNS over TLS)**: port 853; standard TLS termination
- **DoH (DNS over HTTPS)**: port 443; HTTP/2 with `/dns-query` endpoint
- **DoQ (DNS over QUIC)**: port 853 (QUIC)
- **DoH3 (DNS over HTTP/3)**: port 443 (QUIC)

### Health Checks

- TCP connect checks to backend port
- DNS query-based checks (send query, expect answer)
- Lazy health checking: only check when backend starts failing
- Auto-recovery when health checks pass again

### Rules Engine Architecture

Rules evaluated in order. First matching rule's action is applied.

Selectors: `QTypeRule`, `QNameRule`, `QNameSuffixRule`, `NetmaskGroupRule`, `MaxQPSIPRule`, `RegexRule`, `TagRule`.

Actions: `PoolAction`, `DropAction`, `RCodeAction`, `SpoofAction`, `DelayAction`, `LogAction`, `TeeAction`.

### Dynamic Blocking

- Rules driven by live traffic rings: query rate, response-code rate, response bandwidth
- Actions include drop, truncate and refuse for offending clients
- Used against floods, pseudo-random subdomain and amplification abuse

### Metrics and Monitoring

- Built-in web dashboard: `webserver("127.0.0.1:8083")` with `setWebserverConfig({password=...})`, or the YAML `webserver` section
- Prometheus metrics endpoint
- Carbon/Graphite export
- Per-backend query statistics, latency percentiles, error rates
