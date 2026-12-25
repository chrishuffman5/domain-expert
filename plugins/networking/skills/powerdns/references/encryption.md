# PowerDNS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (Auth 5.1, Recursor 5.4, DNSdist 2.1 as of December 2026).

## Storage encryption

- **PowerDNS encrypts nothing at rest itself.** Zone data and DNSSEC keying material live in the configured backend; the docs say DNSSEC material "is often stored within the same database, but within separate tables". Encrypt the backend database volume (or use the database engine's own at-rest encryption; see the `database` plugin skills).
- **DNSSEC private keys**: stored in the backend by default; Auth can instead keep them in an HSM through PKCS#11 (doc.powerdns.com `dnssec/pkcs11.html`), or serve pre-signed zones "without knowledge of private keys".
- **Secrets in config files**: `api-key`, webserver passwords and TSIG secrets sit in `pdns.conf` / `recursor.conf` / `dnsdist.conf` and in the backend (TSIG). Restrict file permissions.
- Recursor and DNSdist hold only caches in memory; nothing to encrypt on disk beyond configs, certificates and keys.

## Transport encryption

- **DNSdist DoT/DoH**: OpenSSL by default ("Default is to use OpenSSL when available"), or GnuTLS for DoT. `ecdheCurves` takes an OpenSSL group list. **`minTLSVersion` defaults to TLS 1.0**; set `tls1.3` (or at least `tls1.2`). TLS 1.3 ciphers are set separately with `ciphersTLS13`.
- **DNSdist backends**: `newServer{tls=...}` encrypts the backend leg; `ecdheCurves` was added to the server table too.
- **DoQ / DoH3**: quiche-based; its TLS stack and PQ status are not documented by PowerDNS [UNVERIFIED].
- **Recursor**: outgoing DoT to port-853 forwarders; no group setting documented, so OpenSSL defaults apply.
- **Auth/Recursor HTTP API and webserver**: plain HTTP with an `X-API-Key`; bind to localhost or a management network and put a TLS proxy in front.
- **Zone transfers / updates**: TSIG (HMAC) authenticates but does not encrypt; AXFR content is cleartext.

## Post-quantum status

- No PowerDNS PQC statement. DNSdist inherits PQ key exchange from the linked OpenSSL: with OpenSSL 3.5+ the default groups include `X25519MLKEM768`, or set `ecdheCurves='X25519MLKEM768:X25519:prime256v1'`.
- DNSSEC: no post-quantum algorithm on the supported-algorithms list (5, 7, 8, 10, 13, 14, 15, 16). Details, YAML config and verification: `pqc-security.md`.

## Actions

1. Set `minTLSVersion='tls1.3'` on every DNSdist TLS/DoH frontend; the default accepts TLS 1.0.
2. Run DNSdist on an OpenSSL 3.5+ host and confirm the negotiated group with `openssl s_client -groups X25519MLKEM768`.
3. Encrypt DNSdist-to-backend legs that leave the host.
4. Keep the Auth/Recursor API off public interfaces and front it with TLS.
5. Move DNSSEC KSKs to PKCS#11 HSM storage where key custody matters; otherwise encrypt the backend volume.

## Verification gaps

- At-rest encryption by PowerDNS itself: not stated in the DNSSEC overview (2026-12-05); treat as none.
- `newServer` TLS option descriptions were beyond the portion of the config reference read.
- PKCS#11 page linked but not fetched; HSM details unverified.

## Sources

- https://doc.powerdns.com/authoritative/dnssec/index.html (fetched 2026-12-05)
- https://doc.powerdns.com/authoritative/dnssec/profile.html (fetched 2026-12-05)
- https://www.dnsdist.org/reference/config.html (fetched 2026-12-05)
- https://doc.powerdns.com/authoritative/dnssec/pkcs11.html (located via the DNSSEC overview 2026-12-05, not fetched)
- https://openssl-library.org/news/openssl-3.5-notes (embedded TLS library; fetched 2026-12-04)
