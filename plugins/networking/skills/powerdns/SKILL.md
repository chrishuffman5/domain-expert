---
name: powerdns
description: "Expert coverage of the PowerDNS suite (Authoritative Server 5.1, Recursor 5.4, and DNSdist 2.1): pluggable backends (MySQL/PostgreSQL/LDAP), DNSSEC auto-signing, REST API, Lua scripting, views, RPZ threat blocking, YAML configuration, DoH/DoT termination, and DNS load balancing. Use for \"PowerDNS\", \"pdns\", \"pdnsutil\", \"Recursor\", \"DNSdist\", \"PowerDNS API\", \"PowerDNS backend\", \"PowerDNS DNSSEC\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill."
license: MIT
---

# PowerDNS

This skill covers the PowerDNS suite -- three distinct products with separate roles.

**Current releases (as of December 2026):**

| Product | Current train (latest) | Older trains, critical fixes only | Pre-release only |
|---|---|---|---|
| Authoritative Server | 5.1 (5.1.8) | 5.0 (until about March 2027), 4.9 | 5.2 |
| Recursor | 5.4 (5.4.9) | 5.3 | 5.5 (release candidate) |
| DNSdist | 2.1 (2.1.4) | 2.0 (until 2 July 2027); 1.9 is end of life | 2.2 |

Only the latest minor release of a train gets open-source support.

Areas of expertise include:

- **Authoritative Server 5.x**: pluggable backends (gmysql, gpgsql, gsqlite3, gldap, bind, pipe, remote), DNSSEC auto-signing with `pdnsutil`, REST API for zone/record CRUD, LUA records, experimental views for split-horizon DNS
- **Recursor 5.4**: high-performance recursive resolver, YAML configuration, DNSSEC validation, RPZ (Response Policy Zones) for threat blocking, Lua scripting, serve-stale/serve-expired resilience, conditional forwarding
- **DNSdist 2.x**: DNS load balancer and protocol frontend, YAML or Lua configuration, DoH/DoT/DoQ/DoH3 termination, rate limiting, dynamic blocking, query routing rules

## How to Approach Tasks

1. **Classify** the request:
   - **Authoritative DNS** -- Backend selection, zone management, DNSSEC, API, LUA records, views
   - **Recursive resolution** -- Recursor configuration, DNSSEC validation, RPZ, forwarding
   - **Load balancing / Security** -- DNSdist deployment, DoH/DoT, rate limiting, DDoS protection
   - **Architecture** -- Load `references/architecture.md` for component relationships and deployment patterns

2. **Identify component** -- Authoritative, Recursor, or DNSdist. These are separate binaries with separate configurations. Never combine authoritative and recursive in the same PowerDNS instance.

3. **Identify version** -- Auth 5.0 introduced views and the `pdnsutil <object> <action>` syntax; 5.1 refuses LUA record updates (AXFR, DNS Update, API) unless `enable-lua-record-updates=yes`. Recursor 5.2+ refuses old-style settings by default. DNSdist 2.0 added YAML; 2.1 looks for `dnsdist.yml` first and dropped `h2o` for DoH.

4. **Recommend** -- Provide specific configuration (YAML for Recursor/DNSdist, pdnsutil commands for Auth, API calls for automation).

## Authoritative Server 5.x

### Backend Architecture

PowerDNS Auth does NOT perform recursive lookups. It answers queries for zones it is authoritative for, using pluggable backends:

| Backend | Database | Use Case |
|---|---|---|
| gmysql | MySQL/MariaDB | Common production choice |
| gpgsql | PostgreSQL | Production; advanced SQL |
| gsqlite3 | SQLite3 | Dev/small deployments |
| lmdb | LMDB | Embedded key-value store; supports views |
| ldap | LDAP | Directory-based hosting |
| bind | Zone files | Legacy compatibility |
| pipe | External process | Custom backends |
| remote | JSON over Unix socket, pipe, HTTP or ZeroMQ | External integration |

### DNSSEC

Built in, with signing performed by the server:

```bash
pdnsutil zone secure example.com           # enable DNSSEC
pdnsutil zone set-nsec3 example.com        # NSEC3, default '1 0 0 -' (RFC 9276)
pdnsutil zone show example.com             # keys and DS records
pdnsutil zone export-ds example.com        # DS records for the parent
```

Algorithms: ED25519, ED448, ECDSA P-256/P-384, RSA. Key material is stored in the backend. Signatures are refreshed automatically; key rollovers are operator actions (CDS/CDNSKEY publication helps parents that consume it).

### REST API

Full CRUD for zone and record management:

```bash
# Create zone
curl -X POST http://localhost:8081/api/v1/servers/localhost/zones \
  -H "X-API-Key: secret" \
  -d '{"name":"example.com.","kind":"Native","nameservers":["ns1.example.com."]}'

# Add/replace record
curl -X PATCH http://localhost:8081/api/v1/servers/localhost/zones/example.com. \
  -H "X-API-Key: secret" \
  -d '{"rrsets":[{"name":"www.example.com.","type":"A","ttl":300,
       "changetype":"REPLACE","records":[{"content":"10.1.1.1","disabled":false}]}]}'
```

### LUA Records

Dynamic answers are expressed as `LUA` records (geo and health-aware responses, weighted pools). Enable with `enable-lua-records` or per zone with `ENABLE-LUA-RECORDS` metadata. The `preresolve`/`postresolve` query hooks belong to the Recursor, not Auth.

### Views (5.0+, experimental)

Split-horizon DNS: a client network maps to a view, and a view selects zone variants (`example.com..internal`). Requires `views=yes` and the zone cache; backends: LMDB, plus PostgreSQL from 5.2 (pre-release). MySQL and SQLite do not support views. The narrowest matching network wins.

```bash
pdnsutil network set 10.0.0.0/8 internal
pdnsutil zone create example.com..internal
pdnsutil view add-zone internal example.com..internal
```

## Recursor 5.4

### YAML Configuration

```yaml
dnssec:
  validation: validate          # off | process-no-validate | process (default) | log-fail | validate

incoming:
  listen: ["0.0.0.0:53", "[::]:53"]
  allow_from: ["127.0.0.0/8", "192.168.0.0/16"]

recursor:
  forward_zones:                # to authoritative servers (no recursion desired)
    - zone: internal.corp
      forwarders: ["10.0.0.53"]
  rpzs:
    - name: rpz.example.com     # zone name when addresses is set, else a file path
      addresses: ["192.0.2.4"]
      defpol: Drop
      refresh: 300
```

Use `forward_zones_recurse` for forwarding to another resolver. Convert old settings with `rec_control show-yaml`.

### DNSSEC Validation

`process` (default) validates only when the client asks (AD/DO); `log-fail` validates everything and logs; `validate` returns SERVFAIL for bogus data regardless of client flags (unless CD is set). Root trust anchors are built in.

### RPZ (Response Policy Zones)

DNS-based threat blocking, loaded from a file or by AXFR/IXFR from a primary:
- Override policies (`defpol`): Custom, Drop, NXDOMAIN, NODATA, Truncate, NoAction
- Multiple zones with priority ordering
- Providers: Spamhaus, SURBL, self-managed
- `includeSOA` (4.9+) adds the RPZ SOA to rewritten answers
- `dumpFile`/`seedFile` speed up loading after a restart

### Serve-Stale / Serve-Expired

Return expired cache entries when they cannot be refreshed. Set `recordcache.serve_stale_extensions` (default 0, off): each extension adds 30 seconds.

## DNSdist 2.x

### Architecture

Sits in front of DNS servers providing: load balancing, DoH/DoT/DoQ/DoH3 frontend termination, rate limiting, DDoS protection, query routing.

### YAML Configuration (2.0+)

```yaml
binds:
  - listen_address: "0.0.0.0:53"
    protocol: Do53
  - listen_address: "0.0.0.0:853"
    protocol: DoT
    tls:
      certificates:
        - certificate: "/etc/ssl/dns.pem"
          key: "/etc/ssl/dns.key"
  - listen_address: "0.0.0.0:443"
    protocol: DoH
    doh:
      paths: ["/dns-query"]
    tls:
      certificates:
        - certificate: "/etc/ssl/dns.pem"
          key: "/etc/ssl/dns.key"

backends:
  - address: "192.168.1.10:53"
    name: "recursor1"
    protocol: Do53
  - address: "192.168.1.11:53"
    name: "recursor2"
    protocol: Do53

load_balancing_policies:
  default_policy: "leastOutstanding"
```

### Rules Engine (Lua)

```lua
addAction(MaxQPSIPRule(100), DropAction())                         -- rate limit per IP
addAction(QTypeRule(DNSQType.ANY), RCodeAction(DNSRCode.REFUSED))  -- refuse ANY queries
addAction(QNameSuffixRule("internal.corp."), PoolAction("internal"))
```

### Dynamic Blocking

Dynamic block rules act on live traffic statistics (query rate, response codes, response bytes) to throttle or block abusive clients, including pseudo-random subdomain attacks.

### Health Checks and Monitoring

```yaml
backends:
  - address: "192.168.1.10:53"
    name: "recursor1"
    protocol: Do53
    health_checks:
      interval: 5

webserver:
  listen_addresses: ["127.0.0.1:8083"]
  password: "change-me"
  api_key: "change-me-too"
```

Built-in web dashboard, Prometheus metrics endpoint, Carbon/Graphite export. Per-backend query statistics and latency.

## Deployment Patterns

### Authoritative + Recursor Behind DNSdist

```
Internet ──► DNSdist (port 53, DoH, DoT)
                │
       ┌────────┴────────┐
       │                 │
  Auth Server       Recursor
  (zones you own)   (recursive for clients)
```

DNSdist routes based on zone ownership. Queries for hosted zones go to Auth; everything else goes to Recursor.

### Authoritative with Database Backend

```
DNSdist ──► Auth Server 1 ──► MySQL Primary
                │                    │
            Auth Server 2 ──► MySQL Replica (read)
```

Multiple Auth instances load-balanced by DNSdist. MySQL replication for zone data redundancy. Native zone replication via AXFR/IXFR also supported.

### Recursor with RPZ Threat Blocking

```
Internal clients ──► Recursor
                        ├── RPZ Feed 1 (Spamhaus)
                        ├── RPZ Feed 2 (SURBL)
                        └── RPZ Feed 3 (Custom blocklist)
```

Multiple RPZ feeds loaded with priority ordering. Blocked domains return NXDOMAIN, NODATA, or redirect to walled garden.

### High Availability with DNSdist

```
Anycast VIP ──► DNSdist Active
                    │
                DNSdist Standby (keepalived)
                    │
            ┌───────┴───────┐
            │               │
       Recursor 1      Recursor 2
```

DNSdist HA via keepalived with shared anycast VIP. Backend health checks with automatic failover.

## Authoritative Server Configuration

### pdns.conf Core Settings

```ini
# Backend
launch=gmysql
gmysql-host=127.0.0.1
gmysql-dbname=pdns
gmysql-user=pdns
gmysql-password=secret

# API
api=yes
api-key=changeme
webserver=yes
webserver-address=10.0.0.5
webserver-port=8081
webserver-allow-from=10.0.0.0/8

# Performance
receiver-threads=4
distributor-threads=4
cache-ttl=60
query-cache-ttl=60
negquery-cache-ttl=60

# DNSSEC
default-soa-content=ns1.example.com hostmaster.@ 0 10800 3600 604800 300

# Security
allow-axfr-ips=10.0.0.0/8
disable-axfr=no
only-notify=10.0.0.100,10.0.0.101
```

### Zone Management via pdnsutil

The pre-5.0 verbs (`create-zone`, `secure-zone`, ...) still work; use the new syntax in new scripts.

```bash
# Create zone
pdnsutil zone create example.com

# Add records (names are absolute)
pdnsutil rrset add example.com example.com NS 3600 ns1.example.com
pdnsutil rrset add example.com www.example.com A 300 10.1.1.1
pdnsutil rrset add example.com example.com MX 300 "10 mail.example.com"
pdnsutil rrset add example.com example.com TXT 300 '"v=spf1 ip4:10.1.1.0/24 -all"'

# List zone contents
pdnsutil zone list example.com

# DNSSEC operations
pdnsutil zone secure example.com
pdnsutil zone show example.com
pdnsutil zone set-nsec3 example.com '1 0 0 -'
pdnsutil zone rectify example.com

# Zone transfer management
pdnsutil zone increase-serial example.com
```

## Recursor Lua Scripting

### Request Filtering

```lua
function preresolve(dq)
    -- Block specific domain
    if dq.qname:equal(newDN("malware.example.com")) then
        dq.rcode = pdns.NXDOMAIN
        return true
    end

    -- Log all queries from specific subnet
    if dq.remoteaddr:isPartOf(newNMG({"10.100.0.0/16"})) then
        pdnslog("Query from monitored subnet: " .. dq.qname:toString())
    end

    return false
end
```

### Response Modification

```lua
function postresolve(dq)
    -- Add response header for debugging
    if dq.qtype == pdns.A then
        for i, rec in ipairs(dq:getRecords()) do
            pdnslog("Response: " .. rec:getContent())
        end
    end
    return false
end
```

### Source-Based Responses (Auth LUA record)

```
view.example.com  60  IN  LUA  A ("view({ {{'10.0.0.0/8'}, {'10.1.1.1'}}, "
                                   "{{'0.0.0.0/0'}, {'203.0.113.1'}} })")
```

For location- or latency-aware answers use `country()`, `pickclosest()` and `ifportup()` (geographic functions need the `geoip` backend).

## Common Pitfalls

1. **Mixing authoritative and recursive** -- PowerDNS Auth and Recursor are separate products. Never configure recursion on Auth or authoritative zones on Recursor. Use DNSdist to combine them behind a single IP.
2. **DNSSEC without DS at parent** -- Securing a zone with `pdnsutil zone secure` only signs locally. The DS record must be published at the parent registrar, or DNSSEC validation will fail for resolvers.
3. **Slow RPZ loads** -- Large zones take time to transfer. Configure `dumpFile` and `seedFile` so a restart loads policy from disk. (`servfail-until-ready` is a BIND option, not a Recursor one.)
4. **Upgrade notes** -- Read every version step in the upgrade notes. 5.0 changed the LMDB schema (no downgrade); 5.1 blocks LUA record updates by default.
5. **DNSdist YAML vs Lua confusion** -- If `dnsdist.yml` exists, a `dnsdist.lua` beside it is loaded without configuration directives. Do not mix formats. Choose one and use it consistently.
6. **Recursor YAML migration** -- Since 5.2.0 old-style settings stop the service from starting unless `--enable-old-settings` is passed. Convert to YAML.

## Official Vendor Sources
Cite and fetch only these domains for PowerDNS; anything else needs owner vetting.
- Vendor: PowerDNS (Open-Xchange)
- Domains: `doc.powerdns.com`, `www.dnsdist.org`, `github.com/PowerDNS`
- Key pages: https://doc.powerdns.com/authoritative/dnssec/profile.html , https://doc.powerdns.com/authoritative/dnssec/pkcs11.html , https://www.dnsdist.org/reference/config.html , https://doc.powerdns.com/authoritative/appendices/EOL.html , https://doc.powerdns.com/recursor/appendices/EOL.html , https://www.dnsdist.org/eol.html
- Embedded TLS library vendor: OpenSSL (`openssl-library.org`)

## Post-Quantum Cryptography (PQC)

As of 2026-12, PowerDNS publishes no PQC statement; DNSdist DoT/DoH frontends and backends accept an OpenSSL group list (`ecdheCurves` in Lua, `ecdhe_curves` in YAML), so with OpenSSL 3.5+ they can prefer hybrid `X25519MLKEM768`; Auth DNSSEC has no PQC algorithm.

- **Always set `ecdheCurves='X25519MLKEM768:X25519:prime256v1'` and `minTLSVersion='tls1.3'`** on DNSdist TLS/DoH frontends built on OpenSSL 3.5+; this is the harvest-now-decrypt-later exposure. Never list a group the host OpenSSL lacks -- DNSdist refuses to start.
- **Always encrypt DNSdist-to-backend legs that leave the host** with the same group list.
- **Never sign zones with a PQC algorithm yet** -- none is supported, PQC signatures exceed the 1232-byte EDNS buffer, and validators treat unknown algorithms as insecure. Keep ECDSA P-256/ED25519; TSIG (HMAC) needs no change.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, DNSdist Lua/YAML config, Recursor/Auth inheritance, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Auth Server (backends, DNSSEC, API), Recursor (RPZ, Lua), DNSdist (LB, DoH/DoT)
- `references/pqc-security.md` -- PQC: DNSdist `ecdheCurves` with OpenSSL 3.5, DNSSEC PQC status, verification
- `references/encryption.md` -- At-rest (backend DB, PKCS#11 DNSSEC keys) and transport (DoT/DoH, API, TSIG) encryption, `minTLSVersion` default, PQ status, sources
