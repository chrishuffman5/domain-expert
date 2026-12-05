# DuckDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Native, per database file: `ATTACH 'file.duckdb' AS db (ENCRYPTION_KEY '...')`.
- **AES-256-GCM default** (authenticated), CBC or CTR selectable. The only engine in this plugin whose documented default is an authenticated mode.
- Covers the main database file, WAL and temporary files.
- Key is supplied at attach time; key derivation is not documented. Never embed the key in SQL scripts checked into source control; pass it from a secret store.
- Crypto: built-in mbedTLS, or OpenSSL through `httpfs` (faster). Load `httpfs` for large encrypted databases.
- Encryption arrived in 1.4; versions before 1.4 cannot open or create encrypted files.

## Transport encryption

- In-process for normal use. The **Quack** remote protocol runs over HTTP:
  - Non-local URIs default to HTTPS with a self-signed certificate.
  - **Local URIs use plain HTTP.**
  - Docs recommend a TLS-terminating reverse proxy, plus token authentication.
- `httpfs` (S3, HTTPS reads) uses the client TLS library.

## Post-quantum status

- Not documented. Quack's PQ posture depends on the reverse proxy and client TLS library; terminate TLS on an OpenSSL 3.5+ proxy with hybrid groups if PQ transport is required.

## Actions

1. Keep the GCM default; do not switch to CTR (no integrity).
2. Front any Quack server that leaves localhost with a TLS proxy and real certificates.

## Sources

- https://duckdb.org/docs/2.0/sql/statements/attach.html
- https://duckdb.org/docs/2.0/quack/security.html
