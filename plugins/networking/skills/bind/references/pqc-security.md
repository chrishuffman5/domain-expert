# BIND 9 Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

BIND has two separate quantum exposures that need different treatment:

1. **Encrypted transport (DoT/DoH, `tls` blocks, XoT, `dig +tls`/`+https`)** -- key exchange recorded today can be decrypted later (harvest-now-decrypt-later, HNDL). Fixable now: BIND inherits its TLS key exchange from the OpenSSL it is linked against.
2. **DNSSEC signatures** -- authentication only. There is nothing to decrypt later; the risk is forged signatures once a cryptographically relevant quantum computer (CRQC) exists. No PQC DNSSEC algorithm is standardized in an RFC yet [UNVERIFIED: no vendor or approved standards source fetched], and PQC signatures are far larger than the DNS UDP payload budget.

## Quantum exposure inventory

| Use of crypto | Where in BIND | Quantum risk | Urgency |
|---|---|---|---|
| DoT / DoH listeners (port 853 / 443) | `tls` block + `listen-on ... tls <name> [http <name>]` (9.18+) | HNDL of query/response stream (who looked up what) | **Urgent** where privacy of query logs matters |
| Zone transfer over TLS (XoT) | `primaries { ... tls <name>; }`, `allow-transfer transport tls` | HNDL of whole zone contents in transit | **Urgent** for internal/split-horizon zones that must stay confidential |
| DoT forwarding / client tools | `forwarders { ... tls <name>; }` (9.20 [UNVERIFIED] exact version), `dig +tls`, `dig +https` | HNDL on the forwarder leg | Urgent where the leg crosses untrusted networks |
| DNSSEC zone signing | `dnssec-policy` (KASP), `dnssec-keygen` | Signature forgery later; no retroactive decryption | Lower; follows the IETF/IANA algorithm roadmap |
| DNSSEC validation | `dnssec-validation auto`, trust anchors | Accepting forged RRsets once RSA/ECDSA are broken | Lower; the root KSK is RSA (RSASHA256) |
| TSIG (transfers, dynamic update), rndc | `key { algorithm hmac-sha256; }`, `rndc.key` | Symmetric HMAC: Grover only halves effective strength | **Low** -- keep 256-bit secrets |
| TLS certificates for DoT/DoH | `cert-file`, `key-file`, `ca-file` | RSA/ECDSA certificate forgery later | Lower; ML-DSA certificates are not deployable in public PKI yet |

Prioritise the TLS key exchange on DoT/DoH/XoT. TSIG needs no change beyond 256-bit keys. DNSSEC is a planning item.

## Vendor PQC status

- **TLS key exchange (DoT/DoH/XoT)**: BIND's `tls` statement exposes `protocols`, `ciphers`, `cipher-suites`, `dhparam-file`, `prefer-server-ciphers` and `session-tickets` but **no key-exchange group option** (option list from the BIND source tree `doc/misc/options`). BIND therefore uses OpenSSL's default group list. With **OpenSSL 3.5+** that default offers hybrid `X25519MLKEM768` first, so BIND built against OpenSSL 3.5 negotiates hybrid PQC with capable peers without BIND configuration. [Inferred from source: no group-setting call found in the BIND tree; no ISC document states it explicitly -- treat as UNVERIFIED until tested with the commands below.]
- **OpenSSL 3.0.x builds** (Debian 12, Ubuntu 22.04/24.04, RHEL 9 default) cannot negotiate ML-KEM; RHEL 9.7 can opt in via crypto policy `DEFAULT:PQ`; RHEL 10.1+, Debian 13 and Ubuntu 26.04 ship OpenSSL 3.5 (see the `rhel`, `debian`, `ubuntu` skills).
- **DNSSEC**: stable BIND 9.18/9.20 offer only classical algorithms (RSASHA256/512, ECDSAP256SHA256/P384SHA384, ED25519/ED448). The **9.21 development branch, release 9.21.28, adds the ML-DSA-44 post-quantum DNSSEC algorithm as algorithm number 18** per the ISC release notes (key generation, zone signing and validation via `dnssec-keygen`, `dnssec-signzone` and `dnssec-policy`, only when built against OpenSSL 3.5 or newer; ISC notes keys of about 1.3 KB and signatures of about 2.4 KB). This is a development release; it is not in a stable/ESV branch, and the IANA registry status of number 18 and validator support in other resolvers were not confirmed [UNVERIFIED]. Do not sign production zones with it.
- **TSIG**: HMAC-SHA256/384/512 are symmetric and not meaningfully threatened by quantum computers.
- **FIPS**: BIND's FIPS mode relies on the OpenSSL FIPS provider; FIPS 140-3 validation of ML-KEM in a given OpenSSL FIPS provider build is a distribution/OpenSSL question, not BIND's.

### Why PQC DNSSEC is hard

| Algorithm | Public key | Signature | Source |
|---|---|---|---|
| ECDSAP256SHA256 (today's default) | 64 B | 64 B | RFC 6605 |
| ML-DSA-44 | 1312 B | 2420 B | FIPS 204 |
| SLH-DSA-SHA2-128s | 32 B | 7856 B | FIPS 205 |

The recommended EDNS UDP buffer is 1232 bytes (DNS Flag Day 2020). One ML-DSA-44 RRSIG alone exceeds it, so signed responses truncate (TC=1) and fall back to TCP, and DNSKEY RRsets during rollovers grow by several kilobytes. Research approaches such as Merkle Tree Ladder (MTL) mode for SLH-DSA in DNSSEC exist as IETF individual drafts [UNVERIFIED: draft name and status not re-checked]. Never invent an algorithm number; wait for the IANA "DNS Security Algorithm Numbers" registry.

## Configuration

### DoT/DoH listener on an OpenSSL 3.5 build

```
tls dot-cert {
    cert-file "/etc/bind/tls/dns.example.com.crt";
    key-file  "/etc/bind/tls/dns.example.com.key";
    protocols { TLSv1.3; };          # hybrid ML-KEM groups are TLS 1.3 only
    session-tickets no;
};
http doh { endpoints { "/dns-query"; }; };

options {
    listen-on port 853 tls dot-cert { any; };
    listen-on port 443 tls dot-cert http doh { any; };
};
```

There is no BIND knob for groups. To pin or reorder them, use the OpenSSL configuration BIND loads (system `openssl.cnf`, or `OPENSSL_CONF` in the service environment):

```
# openssl.cnf fragment
[openssl_init]
ssl_conf = ssl_sect
[ssl_sect]
system_default = system_default_sect
[system_default_sect]
Groups = X25519MLKEM768:X25519:secp256r1
```

On RHEL-family systems prefer crypto policies (`update-crypto-policies --set DEFAULT:PQ` on 9.7; default on 10.1+) over editing `openssl.cnf`.

### XoT (zone transfer over TLS)

```
tls xot { protocols { TLSv1.3; }; ca-file "/etc/bind/tls/ca.pem"; remote-hostname "ns1.example.com"; };
zone "internal.example" { type secondary; primaries { 192.0.2.1 key "transfer-key" tls xot; }; file "..."; };
```

Keep TSIG on top of XoT: TLS protects confidentiality (HNDL), TSIG authenticates the transfer with a quantum-safe symmetric MAC.

### DNSSEC

Keep `dnssec-policy` on ECDSAP256SHA256 (or ED25519) for production. Make the policy crypto-agile: practise algorithm rollovers now (change `algorithm` in the policy; KASP performs the double-signature rollover), because the move to a PQC algorithm will be an algorithm rollover.

## Verification

```bash
named -V | grep -i openssl                    # linked OpenSSL version (needs 3.5+)
openssl s_client -connect ns1.example.com:853 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -i 'negotiated\|group'                # expect: Negotiated TLS1.3 group: X25519MLKEM768
openssl list -tls-groups | tr ':' '\n' | grep -i mlkem   # groups the local OpenSSL offers
dig +tls @ns1.example.com example.com SOA    # functional DoT check
dig +dnssec example.com DNSKEY | grep -i 'MSG SIZE'      # watch response sizes vs 1232
```

Packet capture: in Wireshark, the TLS ClientHello `key_share` / ServerHello shows group `X25519MLKEM768` (0x11EC).

## Interim hardening

- Restrict DoT/DoH/XoT to `protocols { TLSv1.3; };` so a PQ group can be selected whenever the peer supports it.
- Use TSIG with `hmac-sha256` or stronger and 256-bit secrets (`tsig-keygen -a hmac-sha256`); never `hmac-md5`.
- Rebuild or move to a distribution with OpenSSL 3.5 before declaring DoT/XoT confidential against HNDL.
- Keep DNSSEC on ECDSA P-256/Ed25519, set `max-zone-ttl` and short-ish signature validity so a future algorithm rollover is fast.
- Inventory every TLS peer (forwarders, secondaries, DoH clients): the session falls back to classical X25519 if either side lacks ML-KEM.

## Gaps and roadmap

- No `tls` option to set key-exchange groups; control is only through OpenSSL configuration.
- ML-DSA-44 DNSSEC (algorithm 18) exists only in the 9.21 development branch as of 9.21.28; production availability depends on the next stable branch [UNVERIFIED timeline].
- No ML-DSA TLS certificates in public PKI (CA/Browser Forum has not allowed them).
- Root zone and TLD DNSSEC remain RSA/ECDSA; a PQC validator path is useless until parents sign with a PQC algorithm.

## Sources

- BIND 9 release notes (9.21.28: "Add support for the ML-DSA-44 post-quantum DNSSEC algorithm", algorithm 18, OpenSSL 3.5+): https://bind9.readthedocs.io/en/latest/notes.html (fetched 2026-12-05)
- ISC BIND 9 source tree: https://gitlab.isc.org/isc-projects/bind9 (`doc/notes/notes-9.21.28.rst`, located via code search 2026-12-04, not fetched)
- ISC BIND 9 source, `doc/misc/options` (`tls` clause options) (located via code search 2026-12-04, not fetched)
- OpenSSL 3.5 release notes: https://openssl-library.org/news/openssl-3.5-notes (reused from sibling skills, fetched 2026-12-04 by another agent)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (fetched 2026-12-04 by a sibling agent; reused)
- NIST FIPS 204 (ML-DSA): https://csrc.nist.gov/pubs/fips/204/final (fetched 2026-12-04 by a sibling agent; reused)
- NIST FIPS 205 (SLH-DSA): https://csrc.nist.gov/pubs/fips/205/final (fetched 2026-12-04 by a sibling agent; reused)
- IETF draft-ietf-tls-ecdhe-mlkem: https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/ (fetched 2026-12-04 by a sibling agent; reused)
- NIST IR 8547 (transition timeline): https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by another agent)
