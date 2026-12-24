# PostgreSQL Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

Read this for: encryption at rest options, TLS hardening, `ssl_groups`, hybrid/post-quantum key exchange, PQC migration planning.

## Storage encryption

- **Core PostgreSQL has no transparent data encryption** (docs read: PostgreSQL 19). Never tell a user to "enable TDE" on community PostgreSQL.
- Documented options: file-system or block encryption (dm-crypt + LUKS), `pgcrypto` for column-level encryption, or client-side encryption.
- Always pair volume encryption with encrypted backups and WAL archives (`pg_basebackup`, archive_command targets): volume encryption does not follow the data off the host.
- `pgcrypto` keys passed in SQL appear in logs and `pg_stat_statements` unless you parameterize and restrict logging. Prefer client-side encryption when keys must never reach the server.

## Transport encryption

- OpenSSL-based. `ssl_min_protocol_version` defaults to TLSv1.2; TLS 1.3 is available. Set `ssl_min_protocol_version = 'TLSv1.3'` where all clients support it.
- `ssl_groups` (PostgreSQL 18+) controls key-exchange groups; default `X25519:prime256v1`.
- GSSAPI encryption is an alternative transport on Kerberos estates.
- Enforce TLS server-side with `hostssl` lines in `pg_hba.conf`; client `sslmode=verify-full` is the only mode that checks the server identity.

```ini
# postgresql.conf (18+, server built against OpenSSL 3.5+)
ssl = on
ssl_min_protocol_version = 'TLSv1.3'
ssl_groups = 'X25519MLKEM768:X25519:prime256v1'   # hybrid first, classical fallback
```

## Post-quantum status

- PostgreSQL docs are silent on PQC. The hybrid group is settable through `ssl_groups` on 18+ when the server's OpenSSL is 3.5+; the client's libpq/OpenSSL must also support it or the handshake falls back.
- AWS lists RDS and Aurora PostgreSQL 18+ as PQ-capable (opt-in).
- Versions before 18 have no `ssl_groups` (only `ssl_ecdh_curve`, single curve): upgrade to 18 to get hybrid key exchange.

## Actions

1. Upgrade to 18+ and an OpenSSL 3.5+ build, then add the hybrid group to `ssl_groups`.
2. Require `hostssl` and `verify-full` everywhere, including replication connections.
3. Encrypt volumes, backups and WAL archives; core PostgreSQL will not.

## Sources

- https://www.postgresql.org/docs/current/encryption-options.html
- https://www.postgresql.org/docs/current/interactive/runtime-config-connection.html
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/
