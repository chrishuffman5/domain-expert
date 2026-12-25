---
name: unbound
description: "Expert coverage of Unbound recursive resolver: unbound.conf tuning, DNSSEC validation, DoT/DoH encrypted DNS, module architecture (validator, iterator, cachedb, python), local zones, pfSense/OPNsense integration, Pi-hole upstream configuration, and qname minimisation. Use for \"Unbound\", \"unbound.conf\", \"recursive resolver\", \"pfSense DNS\", \"OPNsense DNS\", \"Pi-hole upstream\", \"qname minimisation\", \"Unbound DNSSEC\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill."
license: MIT
---

# Unbound

This skill covers Unbound (NLnet Labs), a high-performance recursive DNS resolver.

**Current version (as of December 2026):** 1.26.3, released 9 December 2026 as a security release (several CVEs, including DNS-over-QUIC code-execution flaws). Run `unbound -V` and upgrade older builds, or confirm the distributor has backported the fixes.

Areas of expertise include:

- Multi-threaded architecture with shared cache and per-thread iterators
- `unbound.conf` configuration and performance tuning
- DNSSEC validation with automatic trust anchor management (RFC 5011)
- DNS over TLS (DoT) upstream forwarding and incoming DoT, DoH (1.12.0+) and DoQ (1.22.0+) service
- Module pipeline architecture: validator, iterator, respip, cachedb, python, dynlib
- Local zones and local-data for split-horizon, internal resolution, and ad-blocking
- pfSense and OPNsense integration (standard resolver on OPNsense since 17.7)
- Pi-hole upstream configuration for DNSSEC + ad-blocking combination
- Serve-expired for DNS resilience during upstream outages
- Qname minimisation (RFC 9156) for privacy

## How to Approach Tasks

1. **Classify** the request:
   - **Configuration** -- `unbound.conf` settings, forwarding, local zones, access control
   - **Performance tuning** -- Thread count, cache sizing, prefetch, outgoing ports
   - **Security** -- DNSSEC validation, DoT/DoH, access control, hardening
   - **Integration** -- pfSense/OPNsense GUI config, Pi-hole upstream, systemd-resolved
   - **Architecture** -- Load `references/architecture.md` for module pipeline and deployment patterns

2. **Identify deployment** -- Standalone recursive, forwarder to upstream, pfSense/OPNsense appliance, Pi-hole upstream, or stub/authority hybrid.

3. **Identify scale** -- Home/small office (1-100 clients), campus (1000+), or ISP-scale (100k+). Scale determines thread count, cache sizes, and architecture.

4. **Recommend** -- Provide specific `unbound.conf` configuration blocks with explanations.

## Core Architecture

### Multi-Threaded Design

- `num-threads`: worker threads handling queries in parallel (match CPU core count)
- Caches are shared across threads; `*-cache-slabs` partition them to reduce lock contention
- Each thread runs independent iterator state machine for recursive lookups
- Infra cache: tracks per-server performance (RTT, lame detection)
- Key cache: DNSSEC key material for validated zones

### Module Pipeline

`module-config` lists the modules in processing order (default `"validator iterator"`):

- **validator**: DNSSEC validation (signature verification, chain of trust)
- **iterator**: recursive resolution (root -> TLD -> authoritative); listed last
- **respip**: response-IP actions and RPZ; place first
- **dns64**: AAAA synthesis; list after respip
- **subnetcache**: EDNS Client Subnet; place just before iterator
- **cachedb**: second-level external cache (Redis); between validator and iterator
- **python** / **dynlib**: custom query/response logic in Python or a C shared library

Optional modules require the matching build flag (for example `--enable-cachedb`, `--enable-subnet`).

## Core Configuration

### Essential Settings

```ini
server:
    num-threads: 4                         # match CPU cores
    interface: 0.0.0.0                     # listen address
    port: 53
    access-control: 10.0.0.0/8 allow       # allow internal clients
    access-control: 192.168.0.0/16 allow
    access-control: 127.0.0.0/8 allow

    # DNSSEC
    auto-trust-anchor-file: "/var/lib/unbound/root.key"
    root-hints: "/etc/unbound/root.hints"

    # Privacy
    hide-identity: yes
    hide-version: yes
    qname-minimisation: yes                # RFC 9156; default

    # Performance
    prefetch: yes                          # refresh popular entries before TTL expiry
    prefetch-key: yes                      # prefetch DNSKEY for DNSSEC
    msg-cache-size: 128m
    rrset-cache-size: 256m                 # should be 2x msg-cache-size
    cache-min-ttl: 60                      # floor for cached TTLs
    cache-max-ttl: 86400

    # Resilience
    serve-expired: yes                     # serve stale if resolution fails or is slow
    serve-expired-ttl: 86400              # max stale age (24 hours; default)

    # Hardening
    harden-glue: yes
    harden-dnssec-stripped: yes
    harden-below-nxdomain: yes
    use-caps-for-id: yes                   # 0x20 encoding; experimental, default no
```

### DoT Upstream Forwarding

```ini
forward-zone:
    name: "."
    forward-tls-upstream: yes
    forward-addr: 1.1.1.1@853#cloudflare-dns.com
    forward-addr: 1.0.0.1@853#cloudflare-dns.com
    forward-addr: 8.8.8.8@853#dns.google
    forward-addr: 8.8.4.4@853#dns.google
```

### DoH Server (Incoming, 1.12.0+, libnghttp2 build)

```ini
server:
    interface: 0.0.0.0@443
    https-port: 443
    tls-service-key: "/etc/unbound/server.key"
    tls-service-pem: "/etc/unbound/server.pem"
    http-endpoint: "/dns-query"
```

Full encrypted path: clients connect via DoH -> Unbound resolves via DoT upstream.

### Local Zones and Overrides

```ini
# Internal hostname resolution
local-zone: "home.lab." static
local-data: "server1.home.lab. IN A 10.0.0.10"
local-data: "server2.home.lab. IN A 10.0.0.11"

# Block a domain
local-zone: "ads.example.com." refuse

# Redirect domain
local-zone: "override.example.com." redirect
local-data: "override.example.com. IN A 10.0.0.1"
```

### Conditional Forwarding

```ini
# Forward internal domain to corporate DNS
forward-zone:
    name: "corp.internal."
    forward-addr: 10.0.0.53
    forward-addr: 10.0.0.54

# Forward reverse lookups to internal DNS
forward-zone:
    name: "10.in-addr.arpa."
    forward-addr: 10.0.0.53
```

## pfSense and OPNsense Integration

### OPNsense (Default Resolver)

- Unbound is default DNS resolver since OPNsense 17.7
- GUI: Services > Unbound DNS > General (enable, interfaces, access networks)
- No GUI custom-options box (removed in 21.x): put extra config in `/usr/local/etc/unbound.opnsense.d/`
- DNS block lists are built in (Services > Unbound DNS > Blocklist)
- DoT upstream: configurable in GUI (Services > Unbound DNS > DNS over TLS)
- DHCP registration: optional registration of ISC DHCPv4 leases and ISC/Kea static mappings

### pfSense

- Unbound is default resolver (Services > DNS Resolver)
- GUI for common settings; advanced via custom options
- DHCP integration: static mappings and leases registered automatically
- Host overrides: GUI-managed local-data entries

### Pi-hole + Unbound Stack

Recommended architecture for ad-blocking with full DNSSEC:

```
Client ──► Pi-hole (ad filter) ──► Unbound (recursive + DNSSEC)
                                       │
                                   Root/TLD/Auth
                                   (full recursion)
```

Pi-hole handles ad/tracker filtering. Unbound performs full recursive resolution with DNSSEC validation. No upstream forwarder needed -- Unbound queries root servers directly.

Configuration for Pi-hole upstream:
```ini
server:
    interface: 127.0.0.1
    port: 5335                             # non-standard port for Pi-hole
    do-not-query-localhost: no
    access-control: 127.0.0.0/8 allow

    # Full recursion (no forwarding)
    # Do NOT add forward-zone for "."
```

Pi-hole Custom DNS: set upstream to `127.0.0.1#5335`.

## Performance Tuning

### Thread and Cache Sizing

| Deployment | Threads | msg-cache | rrset-cache |
|---|---|---|---|
| Home (1-10 clients) | 1-2 | 8m | 16m |
| Small office (10-100) | 2-4 | 32m | 64m |
| Campus (100-1000) | 4-8 | 128m | 256m |
| ISP (1000+) | 8-16 | 512m | 1g |

### Slab Configuration

Slabs should be a power of 2 close to `num-threads`:
```ini
msg-cache-slabs: 4
rrset-cache-slabs: 4
infra-cache-slabs: 4
key-cache-slabs: 4
```

Left unset, current releases size slabs automatically from `num-threads`.

### TCP Optimization

```ini
outgoing-range: 8192                       # ports per thread (keep about 2x queries)
num-queries-per-thread: 4096
so-reuseport: yes                          # default; per-thread listening sockets
```

## Common Pitfalls

1. **rrset-cache-size < 2x msg-cache-size** -- RRset cache should be approximately 2x message cache. Incorrect ratio causes premature cache evictions and query amplification.
2. **Forwarding with DNSSEC validation** -- When forwarding, validation needs an upstream that returns DNSSEC records; a non-DNSSEC upstream makes signed names fail. Internal unsigned zones need `domain-insecure`. TLS to the forwarder protects the transport and does not replace validation.
3. **serve-expired limit disabled** -- `serve-expired-ttl: 0` removes the stale-age limit. Keep it at the 86400 default or within the RFC 8767 range (1 to 3 days).
4. **Pi-hole + Unbound port conflict** -- Both default to port 53. Run Unbound on a non-standard port (5335) when co-located with Pi-hole.
5. **qname-minimisation breaking legacy authoritative servers** -- Some old authoritative servers do not handle minimized queries correctly. Keep `qname-minimisation-strict: no` (default) to fall back gracefully.
6. **OPNsense generated config overwritten** -- Never edit the generated `unbound.conf`. Use the GUI, or drop-in files in `/usr/local/etc/unbound.opnsense.d/`.

## Official Vendor Sources
Cite and fetch only these domains for Unbound; anything else needs owner vetting.
- Vendor: NLnet Labs
- Domains: `unbound.docs.nlnetlabs.nl`, `nlnetlabs.nl`, `github.com/NLnetLabs`
- Key pages: https://unbound.docs.nlnetlabs.nl/en/latest/manpages/unbound.conf.html, https://unbound.docs.nlnetlabs.nl/en/latest/topics/privacy/dns-over-quic.html
- Embedded runtime: OpenSSL (`openssl-library.org`)

## Post-Quantum Cryptography (PQC)

As of 2026-12, Unbound has no PQC-specific option or statement; DoT/DoH (incoming and `forward-tls-upstream`) negotiate hybrid `X25519MLKEM768` only when Unbound is linked to OpenSSL 3.5+, and DNSSEC validation supports no PQC algorithm.

- **Always check `unbound -V` for OpenSSL 3.5+** before calling DoT/DoH quantum-resistant; the encrypted legs are harvest-now-decrypt-later exposed, DNSSEC is not.
- **Never search for a groups directive** -- `tls-ciphers`/`tls-ciphersuites` only pick ciphers; pin groups via `openssl.cnf` `Groups =` or RHEL crypto policies.
- **Always treat the forwarder leg as the priority**: it aggregates every client's queries and is only PQ if the upstream also supports ML-KEM.
- **Never expect PQC-signed zones to validate**: an unsupported algorithm makes the zone insecure (not bogus), and PQC signatures blow past `edns-buffer-size: 1232`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, OpenSSL inheritance, DNSSEC size impact, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Recursive resolver architecture, DNSSEC, DoT/DoH, modules, pfSense/OPNsense/Pi-hole
- `references/encryption.md` -- Storage (cache, keys) and transport (DoT/DoH/DoQ, upstream TLS, unbound-control) encryption, PQ status, actions, sources
- `references/pqc-security.md` -- PQC: DoT/DoH via OpenSSL 3.5, DNSSEC PQC status and sizes, verification
