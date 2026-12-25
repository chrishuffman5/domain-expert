# Memcached Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Not applicable: in-memory only. Docs do not address storage. Do not cache secrets you would not store unencrypted in RAM; extstore (flash) files are plaintext.

## Transport encryption

- TLS since 1.5.13. Requires OpenSSL 1.1.1+ and an `--enable-tls` build.
- `-Z` enables TLS; `ssl_ciphers`, `ssl_chain_cert`, `ssl_key`, `ssl_ca_cert`, `ssl_verify_mode` via `-o`.
- **Client certificate check is off by default** (`ssl_verify_mode=0`). Set it to require client certs where the network is not trusted.
- Default minimum protocol is TLS 1.2 (`stats settings` shows `ssl_min_version tlsv1.2` on 1.6.47).

## Post-quantum status

- No vendor statement found. An OpenSSL 3.5+ build is a precondition for hybrid key exchange.

## Actions

1. Build with TLS and enable `-Z`; set `ssl_verify_mode` to require client certificates.
2. Never expose Memcached outside a private network, TLS or not.

## Sources

- https://docs.memcached.org/features/tls/
