# Grafana (BI/Dashboarding) Encryption and Post-Quantum Status

> Baseline reusing the `monitoring` plugin's Grafana encryption notes (Grafana Labs docs fetched 2026-12-05). Documentation baseline, not a runtime audit: verify against the Grafana version and edition (OSS, Enterprise, Cloud). Full operator detail (KMS providers, re-encrypt CLI): `grafana` skill in the `monitoring` plugin, `references/encryption.md`.

## Storage encryption

- **Stored data-source credentials:** passwords, API keys and tokens for SQL/BI data sources (PostgreSQL, MySQL, BigQuery, Snowflake, Athena) and alert contact-point secrets are encrypted before being written to the Grafana database.
- **Algorithm:** AES-CFB by default; Enterprise can switch to AES-GCM via `algorithm` in `[security.encryption]`.
- **Envelope encryption (default since v9.0):** DEKs encrypt the secrets; the KEK is `secret_key` or, in Enterprise, AWS KMS, Azure Key Vault, Google Cloud KMS or HashiCorp Vault.
- **Not covered:** dashboards, queries embedded in panels, annotations and report PDFs stored in the DB. Encrypt the database volume or use an encrypted managed DB.
- **Query caching (Enterprise/Cloud):** cached query results sit in the configured cache backend; its at-rest encryption is that backend's concern (not stated on the page read).
- **Grafana Cloud:** at-rest algorithm and BYOK not checked [UNVERIFIED].

## Transport encryption

- **Browser/API:** `protocol = https` (or `h2`) with `cert_file`/`cert_key` in `[server]`, or TLS at a reverse proxy (key names not re-fetched [UNVERIFIED]).
- **Data sources:** each warehouse or database connection is its own client TLS leg with its own CA, client-cert and skip-verify options; for BI workloads these legs carry full query results.
- **Grafana database:** use TLS to MySQL/PostgreSQL (`ssl_mode` in `[database]`) [UNVERIFIED].
- **TLS library:** Go `crypto/tls` for server and outbound connections (SQL drivers included).

## Post-quantum status

- No Grafana Labs PQC statement on the pages read.
- Go 1.24+ offers hybrid `X25519MLKEM768` by default only when the binary's go.mod `go` line is >= 1.24; 13.4.1 declares `go 1.27.5`, the first release at 1.24+ is [UNVERIFIED]; check with `go version -m <grafana-binary>`.
- Behind a proxy, the proxy decides the browser leg; Grafana Cloud endpoint PQ support is not documented.

## Actions

1. Set a unique `secret_key` per instance outside the config repo; Enterprise: move the KEK to a KMS.
2. Enterprise: switch to AES-GCM and re-encrypt secrets.
3. Require TLS with verification on every BI data-source connection; remove `tlsSkipVerify` from provisioning.
4. Serve HTTPS (or a TLS proxy) and verify hybrid support: `openssl s_client -connect grafana.example.com:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- AES key size, `[server]` TLS minimum-version keys, Grafana Cloud at-rest/BYOK, query-cache encryption: not stated on the page read as of 2026-12-05.

## Sources

- https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/ (fetched 2026-12-05 by the monitoring plugin)
- https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/encrypt-secrets-using-aws-kms/ (located via search 2026-12-05, not fetched)
