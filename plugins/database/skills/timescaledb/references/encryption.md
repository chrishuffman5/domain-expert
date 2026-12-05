# TimescaleDB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- **Self-hosted TimescaleDB inherits PostgreSQL: no native storage encryption.** Use volume encryption and encrypted backups. See `postgresql` skill `references/encryption.md`.
- **Tiger Cloud** (Tiger Data managed service): active databases and backups encrypted with AES-256, keys in AWS KMS.

## Transport encryption

- Tiger Cloud: TLS-only connections; TLS version not stated on the page read.
- Self-hosted: identical to PostgreSQL (`ssl_min_protocol_version`, `ssl_groups` on 18+).

## Post-quantum status

- Follows PostgreSQL: hybrid key exchange via `ssl_groups` on PostgreSQL 18+ built against OpenSSL 3.5+. No Tiger Data statement on PQC found.

## Actions

1. Self-hosted: apply the PostgreSQL actions; compression and tiered storage do not add encryption.
2. Tiger Cloud: confirm the negotiated TLS version from the client (`SELECT version, cipher FROM pg_stat_ssl WHERE pid = pg_backend_pid();`).

## Verification gaps

- Self-hosted treated as inheriting PostgreSQL; the Tiger Data pages read cover only the cloud service.

## Sources

- https://www.tigerdata.com/docs/deploy/tiger-cloud/tiger-cloud-aws/security/overview
- https://www.postgresql.org/docs/current/encryption-options.html
