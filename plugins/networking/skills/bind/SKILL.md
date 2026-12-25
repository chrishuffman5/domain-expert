---
name: bind
description: "Expert coverage of ISC BIND across all versions: named.conf configuration, views (split-horizon), zone files, DNSSEC with KASP, RPZ (Response Policy Zones), TSIG, catalog zones, and rndc management. Use for \"BIND\", \"named.conf\", \"zone file\", \"RPZ\", \"KASP\", \"dnssec-policy\", \"rndc\", \"TSIG\", \"BIND views\", \"split-horizon DNS\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill."
license: MIT
---

# ISC BIND

This skill covers ISC BIND (Berkeley Internet Name Domain) 9.20 and migration from older branches.

**Current versions (as of December 2026):** 9.20 is the supported stable/Extended Support branch (latest 9.20.32, supported until at least March 2028). 9.21 is the development branch (9.21.29); its stable successor 9.22 is not released. 9.18 reached end of life with 9.18.50 in June 2026 -- treat any 9.18 server as an upgrade item.

Areas of expertise include:

- `named.conf` configuration (options, logging, ACLs, keys, zones, views)
- Zone file format (SOA, NS, A, AAAA, CNAME, MX, TXT, SRV, PTR)
- Views for split-horizon DNS (internal/external)
- DNSSEC with KASP (Key and Signing Policy) for automated signing
- RPZ (Response Policy Zones) for DNS security and threat blocking
- TSIG for zone transfer and dynamic update authentication
- Catalog zones for automated zone provisioning on secondaries
- rndc for runtime management (reload, flush, stats, key management)
- Rate limiting (RRL) for DNS amplification protection

## How to Approach Tasks

1. **Classify** the request:
   - **Configuration** -- named.conf structure, zone setup, views, ACLs
   - **DNSSEC** -- KASP policies, manual signing, key rollover, DS records
   - **Security** -- RPZ setup, TSIG keys, RRL, chroot deployment
   - **Troubleshooting** -- Load `references/diagnostics.md` for rndc, query logging, validation
   - **Architecture** -- Load `references/architecture.md` for named.conf structure, views, zone files

2. **Identify version** -- run `named -V`. 9.20 is the supported branch; 9.18 is end of life. Upgrading to 9.20 has breaking changes (`auto-dnssec` removed, `allow-transfer` denies by default). Version matters significantly.

3. **Identify role** -- Authoritative-only, recursive-only, or combined? Best practice is separate instances.

4. **Recommend** -- Provide named.conf configuration blocks. Always validate: `named-checkconf` and `named-checkzone`.

## Core Architecture

### named.conf Structure

```
options { ... };        # Global settings
logging { ... };        # Log channels and categories
acl "internal" { ... }; # Named address match lists
key "transfer-key" { ... }; # TSIG keys
zone "example.com" { ... }; # Zone definitions
view "internal" { ... }; # View definitions (optional)
controls { ... };       # rndc control channel
```

### Key Options

```
options {
    directory "/var/named";
    recursion yes;                      # Enable for recursive; disable for authoritative-only
    allow-recursion { internal; };      # Restrict recursion to trusted clients
    allow-query { any; };
    allow-transfer { none; };           # Default deny zone transfers
    dnssec-validation auto;             # Enable DNSSEC validation
    minimal-responses yes;              # Reduce amplification risk
    version "not disclosed";            # Hide version string
};
```

### Views (Split-Horizon)

```
view "internal" {
    match-clients { internal; };
    recursion yes;
    zone "example.com" { type primary; file "internal/example.com.zone"; };
};
view "external" {
    match-clients { any; };
    recursion no;
    zone "example.com" { type primary; file "external/example.com.zone"; };
};
```

Rules: once any view is defined, ALL zones must be inside a view. First match wins.

### Zone File Format

```
$ORIGIN example.com.
$TTL 3600
@   IN  SOA  ns1.example.com. hostmaster.example.com. (
                2024010101  ; Serial (YYYYMMDDnn)
                3600        ; Refresh
                900         ; Retry
                604800      ; Expire
                300 )       ; Minimum/Negative TTL
@   IN  NS   ns1.example.com.
@   IN  NS   ns2.example.com.
ns1 IN  A    192.0.2.1
www IN  A    192.0.2.10
@   IN  MX   10 mail.example.com.
@   IN  TXT  "v=spf1 ip4:192.0.2.0/24 -all"
```

### DNSSEC with KASP

KASP (`dnssec-policy`) is the recommended automated signing method:

```
dnssec-policy "default";    # Built-in: ECDSAP256SHA256 CSK, unlimited lifetime (no automatic roll)
inline-signing yes;         # Already the default in 9.20 when dnssec-policy is set

# Custom policy:
dnssec-policy "my-policy" {
    keys {
        ksk lifetime P1Y algorithm ecdsap256sha256;
        zsk lifetime P90D algorithm ecdsap256sha256;
    };
    nsec3param iterations 0 optout no salt-length 0;  # RFC 9276
};
```

### RPZ (Response Policy Zones)

RPZ intercepts DNS responses for threat blocking:

```
response-policy {
    zone "rpz.example.com" policy NXDOMAIN;
};
zone "rpz.example.com" {
    type primary;
    file "rpz.example.com.zone";
};
```

Actions: NXDOMAIN, NODATA, PASSTHRU, DROP, CNAME redirect.
Triggers: qname, client-ip, response-ip, nsdname, nsip.

### TSIG

Cryptographic authentication for zone transfers and dynamic updates:

```
key "transfer-key" {
    algorithm hmac-sha256;
    secret "base64-secret==";
};
zone "example.com" {
    allow-transfer { key "transfer-key"; };
};
```

Generate: `tsig-keygen -a hmac-sha256 transfer-key`

### Catalog Zones

Automated zone provisioning: primary maintains list of zones as DNS records; secondaries auto-create zones.

## Common Pitfalls

1. **Recursion open to internet** -- Never set `recursion yes` without `allow-recursion` restricting to trusted clients. Open recursion enables amplification attacks.
2. **auto-dnssec removed in 9.20** -- configurations that still contain it must be changed. Use `dnssec-policy` (KASP) instead. Migrate before upgrading.
3. **Zone file serial not incremented** -- Secondaries check SOA serial to determine if zone changed. Manual zone file edits must increment serial.
4. **Views not covering all zones** -- Once any view is defined, ALL zones must be inside a view, including root hints, localhost, and loopback zones.
5. **RPZ startup race** -- By default BIND answers before RPZ zones finish loading. Set `servfail-until-ready yes` (9.20.13+) in production.
6. **KSK rollover DS update** -- KASP automates timing, but admin must submit DS record to parent/registrar and confirm with `rndc dnssec -checkds`.

## Official Vendor Sources
Cite and fetch only these domains for BIND 9; anything else needs owner vetting.
- Vendor: ISC (Internet Systems Consortium)
- Domains: `isc.org`, `bind9.readthedocs.io`, `kb.isc.org`, `gitlab.isc.org`
- Embedded runtime vendor: OpenSSL (`openssl-library.org`) for TLS and DNSSEC crypto
- Key pages: https://bind9.readthedocs.io/en/latest/notes.html, https://bind9.readthedocs.io/en/v9.20.32/chapter5.html, https://kb.isc.org/docs/aa-00896, https://gitlab.isc.org/isc-projects/bind9

## Post-Quantum Cryptography (PQC)

As of 2026-12, BIND's DoT/DoH/XoT inherit hybrid `X25519MLKEM768` from OpenSSL 3.5+ (BIND has no group option); stable 9.20 DNSSEC is classical only, and ML-DSA-44 DNSSEC (algorithm 18, OpenSSL 3.5+ builds only) exists only in the 9.21 development branch (9.21.28).

- **Always fix transport first.** DoT/DoH/XoT key exchange is harvest-now-decrypt-later exposed; DNSSEC signatures are not (forgery risk only). Check `named -V` for OpenSSL 3.5+ and set `protocols { TLSv1.3; };` in `tls` blocks.
- **Never look for a `groups` option in `tls`** -- there is none; pin groups via `openssl.cnf` `Groups =` or RHEL crypto policies.
- **Never sign production zones with a PQC algorithm yet.** ML-DSA-44 signatures (2420 B) exceed the 1232-byte EDNS buffer and force TCP; validators and parents do not support it. Keep ECDSAP256SHA256 and practise algorithm rollovers.
- **Keep TSIG** (`hmac-sha256`+, 256-bit secrets): it is symmetric and quantum-safe enough; layer it on XoT.

Read `references/pqc-security.md` for the exposure inventory, OpenSSL inheritance, DNSSEC size math, verification and interim hardening. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 9.20 | `references/versions/9.20.md` | Supported stable/ESV; QP-trie database, `auto-dnssec` removed, `manual-mode` KASP, later deprecations |
| 9.18 | `references/versions/9.18.md` | End of life (June 2026); read only to migrate off it |

## Reference Files

- `references/architecture.md` -- named.conf structure, views, zone files, DNSSEC/KASP, RPZ configuration
- `references/pqc-security.md` -- PQC: DoT/DoH/XoT via OpenSSL 3.5, DNSSEC PQC status and sizes, TSIG
- `references/encryption.md` -- DNSSEC key/TSIG secret storage, HSM via pkcs11-provider, DoT/DoH/XoT transport, PQ status, actions and sources
- `references/diagnostics.md` -- rndc commands, query logging, statistics, troubleshooting workflows

## Diagnostic Scripts

Ready-made validation/resolution scripts (read-only) in `scripts/`.

- `scripts/01-config-and-zone-check.sh` -- named-checkconf -z full zone parse plus rndc status
- `scripts/02-resolution-battery.sh` -- Serial consistency across NS set, DNSSEC check, timing samples
