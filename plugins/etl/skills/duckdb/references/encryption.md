# DuckDB (ETL) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Engine-level detail (file encryption, Quack protocol) is in the database plugin's `duckdb` skill, `references/encryption.md`; this file adds the pipeline angle.

## Storage encryption

- **Database files**: native per-file encryption (1.4+) via `ATTACH 'file.duckdb' AS db (ENCRYPTION_KEY '...')`, AES-256-GCM by default, covering the file and its WAL. Set `temp_file_encryption = true` to cover spill files as well (default `false`). **Creating or writing an encrypted file requires `LOAD httpfs`;** without it only `READ_ONLY` attaches work (run on 1.4.5, 1.5.6, 2.0.0 and 2.0.1). An offline worker therefore needs `httpfs` baked into its image. Pass the key from the orchestrator's secret store, never in pipeline SQL.
- **Secrets (`CREATE SECRET`)**: temporary by default (in memory, instance lifetime). **Persistent secrets are stored in "unencrypted binary format"** in `~/.duckdb/stored_secrets` (change with `SET secret_directory`, not persisted), protected only by file mode `600`.
- Prefer the `credential_chain` provider (S3, GCS, R2, Azure) so the pipeline uses the runtime's IAM role/managed identity instead of stored keys.
- **Pipeline outputs** (`COPY ... TO` Parquet/CSV in object storage or local disk) are not encrypted by DuckDB: they take the bucket's server-side encryption or the host's disk encryption.

## Transport encryption

- In-process engine: no listener in normal pipeline use.
- `httpfs` / cloud reads and writes (S3, GCS, R2, Azure, HTTP) use HTTPS through the extension's TLS library; attached `postgres`/`mysql` databases use those client libraries' TLS settings.
- If a pipeline exposes DuckDB via the Quack protocol, local URIs are plain HTTP; front it with a TLS proxy (database plugin's `duckdb` skill).

## Post-quantum status

- No DuckDB PQC statement on the pages read (2026-12-05).
- Object-store legs depend on the extension's TLS stack and the endpoint (AWS S3 endpoints accept hybrid ML-KEM since 2025-11-19 when the client offers it). Encrypted files use AES-256-GCM (symmetric, not Shor-exposed).

## Actions

1. Never use `CREATE PERSISTENT SECRET` on shared pipeline hosts; use temporary secrets with `credential_chain`.
2. Load `httpfs`, then encrypt local `.duckdb` staging databases with `ENCRYPTION_KEY` fed from the secret store, and turn on `temp_file_encryption`; delete staging files after the run.
3. Enforce encryption on target buckets (SSE-KMS) for `COPY` outputs.

## Verification gaps

- The TLS library and PQ group support of `httpfs` per platform: not stated in the pages read as of 2026-12-05.

## Sources

- https://duckdb.org/docs/2.0/configuration/secrets_manager.html (fetched 2026-12-05)
- https://duckdb.org/docs/2.0/sql/statements/attach.html (verified for the database plugin 2026-12-04)
- https://duckdb.org/docs/2.0/quack/security.html (verified for the database plugin 2026-12-04)
