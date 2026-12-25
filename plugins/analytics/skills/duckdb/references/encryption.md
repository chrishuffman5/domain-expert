# DuckDB (BI Backend) Encryption and Post-Quantum Status

> Baseline reusing the `database` plugin's verified DuckDB notes (vendor docs fetched 2026-12-04) plus DuckDB docs located via search 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Engine internals (key handling, Quack protocol): `duckdb` skill in the `database` plugin.

## Storage encryption

- **Database files:** native per-file encryption since 1.4: `ATTACH 'file.duckdb' AS db (ENCRYPTION_KEY '...')`. AES-256-GCM by default (CBC/CTR selectable); covers the main file and WAL. Off unless a key is given. For temporary files, set `temp_file_encryption = true` (default `false`). **Creating or writing an encrypted file requires `LOAD httpfs`;** without it only `READ_ONLY` attaches work (run on 1.4.5, 1.5.6, 2.0.0 and 2.0.1).
- **BI angle:** a `.duckdb` file shipped to analysts, embedded in a dashboard container or cached by a BI tool is plaintext unless attached with a key. Parquet/CSV extracts that DuckDB reads or writes are not covered: encrypt the bucket or volume that holds them.
- **Key handling:** the key is supplied at attach time and key derivation is not documented. Never put the key in a BI tool's saved SQL, a dashboard definition or a notebook committed to Git; inject it from the BI tool's secret store or an env var.
- **Cloud credentials:** object-store credentials created with `CREATE SECRET` are in-memory unless made persistent; persistent secrets are written to disk unencrypted per DuckDB's securing guide [UNVERIFIED: page located via search, not fetched this round].
- Versions before 1.4 cannot open or create encrypted files.

## Transport encryption

- **In-process:** an embedded DuckDB inside a BI tool (Superset, Metabase driver, Evidence, notebooks) has no network listener; the BI tool's own HTTPS covers the browser leg.
- **Remote reads (`httpfs`):** S3/GCS/Azure/HTTPS reads are separate client TLS handshakes; keep `s3_use_ssl` on. The TLS library the httpfs build uses is [UNVERIFIED] (the `database` skill confirms httpfs brings OpenSSL for encryption work; the HTTPS client library was not re-fetched).
- **Quack remote protocol (beta):** non-local URIs default to HTTPS with a self-signed certificate; local URIs use plain HTTP. Front it with a TLS-terminating proxy and token auth before exposing it to BI users.

## Post-quantum status

- DuckDB documents no PQC. At-rest encryption is symmetric AES-256 (not the urgent quantum target).
- PQ protection of remote Parquet reads depends on the httpfs TLS library version and on the object-store endpoint (AWS S3 endpoints have negotiated hybrid ML-KEM since 2025-11; see the `aws` skill).
- For Quack, PQ is decided by the fronting proxy (OpenSSL 3.5+ offers X25519MLKEM768 by default).

## Actions

1. Load `httpfs`, then attach any DuckDB file that leaves a developer laptop with `ENCRYPTION_KEY` (GCM default) and keep the key in the BI tool's secret store.
2. Encrypt the storage that holds Parquet/CSV extracts; DuckDB file encryption does not cover them.
3. Keep `s3_use_ssl` on and use HTTPS for every remote read.
4. Never expose Quack beyond localhost without a TLS proxy and real certificates.

## Verification gaps

- httpfs TLS library and certificate-verification settings, persistent-secret storage format: not re-fetched as of 2026-12-05 (fetch budget).

## Sources

- https://duckdb.org/docs/2.0/sql/statements/attach.html (fetched 2026-12-04 by the database plugin)
- https://duckdb.org/docs/2.0/quack/security.html (fetched 2026-12-04 by the database plugin)
- https://duckdb.org/docs/2.0/operations_manual/securing_duckdb/overview (located via search 2026-12-05, not fetched)
- https://duckdb.org/docs/2.0/core_extensions/httpfs/https.html (located via search 2026-12-05, not fetched)
- https://duckdb.org/2025/11/19/encryption-in-duckdb (located via search 2026-12-05, not fetched)
