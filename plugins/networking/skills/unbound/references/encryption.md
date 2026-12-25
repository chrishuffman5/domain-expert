# Unbound Encryption and Post-Quantum Status

> Baseline from NLnet Labs documentation fetched 2026-12-05 plus this skill's existing references. Documentation baseline, not a runtime audit: verify with `unbound -V` on the running build. Detailed PQC inventory: `pqc-security.md`.

## Storage encryption

- Unbound keeps its cache in memory; nothing is encrypted at rest by Unbound itself.
- Files on disk: `unbound.conf`, TLS private keys (`tls-service-key`, `unbound_server.key`, `unbound_control.key`), the DNSSEC trust anchor (`auto-trust-anchor-file`) and, when the `cachedb` module is used, an external cache backend. All are plaintext; protect them with file permissions, disk encryption and the backend's own encryption.

## Transport encryption

- **Client to resolver**: port 53 cleartext by default. Encrypted options: DoT (`interface: ...@853` with `tls-service-key`/`tls-service-pem`), DoH (1.12.0+, `https-port`, `http-endpoint`) and DoQ (1.22.0+, `quic-port`, libngtcp2; 1.24.0+ works with OpenSSL 3.5.0+ instead of the openssl+quic fork).
- **Resolver to upstream**: plaintext iteration by default; `forward-tls-upstream: yes` / `tls-upstream: yes` with `tls-cert-bundle` for DoT to forwarders.
- **unbound-control**: TLS with `control-use-cert` and its own key pair, or a local Unix socket (preferred).
- **TLS library**: OpenSSL (or the configured backend). `tls-ciphers` (TLS 1.2) and `tls-ciphersuites` (TLS 1.3) pick ciphers only; there is no key-exchange group option, so groups follow OpenSSL defaults or system policy.
- DNSSEC provides authenticity, not confidentiality.

## Post-quantum status

- No NLnet Labs PQC statement or option. DoT/DoH/DoQ get hybrid `X25519MLKEM768` only when linked to OpenSSL 3.5+ (OpenSSL 3.5 default groups include it); OpenSSL 3.0.x builds are classical only.
- The forwarder leg carries every client's queries and is PQ-protected only if the upstream also negotiates ML-KEM.
- DNSSEC validation supports no PQC algorithm; PQC-only signed zones would validate as insecure. Details: `pqc-security.md`.

## Actions

1. Run `unbound -V` and confirm the OpenSSL version (3.5+) before calling DoT/DoH/DoQ quantum-resistant.
2. Enable `forward-tls-upstream` with `tls-cert-bundle` when forwarding; choose upstreams that document hybrid ML-KEM.
3. Use a Unix socket for `unbound-control`; keep TLS keys root-only on encrypted storage.
4. Pin groups via `openssl.cnf` `Groups =` or RHEL crypto policies, never via Unbound options (none exist).

## Verification gaps

- The `unbound.conf` manual was not re-fetched in this pass; the absence of a groups option rests on the Unbound source (`util/net_help.c`, `SSL_CTX_set_ecdh_auto`) located via code search.
- NLnet Labs does not state default TLS versions for DoT/DoH.

## Sources

- https://unbound.docs.nlnetlabs.nl/en/latest/topics/privacy/dns-over-quic.html (fetched 2026-12-05)
- https://unbound.docs.nlnetlabs.nl/en/latest/manpages/unbound.conf.html (located via search 2026-12-05, not fetched)
- https://github.com/NLnetLabs/unbound (source; located via code search 2026-12-04, not fetched)
- https://openssl-library.org/news/openssl-3.5-notes (fetched 2026-12-04 by a sibling agent; reused)
