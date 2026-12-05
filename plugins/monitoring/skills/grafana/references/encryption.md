# Grafana Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the Grafana version and edition (OSS, Enterprise, Cloud) in use.

Read this for: how Grafana encrypts data-source and notification secrets, envelope encryption and KMS providers, HTTPS/data-source TLS, PQ status, actions.

## Storage encryption

- **What is encrypted:** secrets stored in the Grafana database (data-source credentials, alert contact-point secrets) are encrypted before being written. Dashboards and other DB content are not covered by this feature: encrypt the database volume or use an encrypted managed DB.
- **Algorithm:** AES-CFB by default; Enterprise can switch to AES-GCM with `algorithm` in `[security.encryption]`. Key size not stated.
- **Envelope encryption (default since v9.0):** data encryption keys encrypt secrets; a key encryption key wraps the DEKs. The KEK comes from `secret_key` or, in Enterprise, a KMS: AWS KMS, Azure Key Vault, Google Cloud KMS or HashiCorp Vault. Disable only via feature toggle `disableEnvelopeEncryption` (do not).
- **`secret_key`:** set a unique value on every new instance; losing it makes stored secrets undecryptable. Keep it in an env var or secret store, not in a committed `grafana.ini`.
- **Rotation:** `grafana cli admin secrets-migration re-encrypt`, `rollback`, `re-encrypt-data-keys`; rotate DEKs via API `/encryption/rotate-data-keys` (does not re-encrypt secrets; HA nodes wait for the data-key cache TTL).
- **Grafana Cloud:** Grafana-operated storage; at-rest algorithm and BYOK not checked this round [UNVERIFIED].

## Transport encryption

- **Browser/API:** set `protocol = https` (or `h2`) with `cert_file`/`cert_key` in `[server]`, or terminate TLS at a reverse proxy (see the `nginx`/`haproxy` skills). Key names from existing skill knowledge, not re-fetched this round [UNVERIFIED].
- **Data sources:** each (Prometheus, Loki, Tempo, SQL) is a separate client TLS leg with its own CA/client-cert/skip-verify options. Never leave `tlsSkipVerify` on in production [UNVERIFIED: key name not re-fetched].
- **Database:** use TLS to MySQL/PostgreSQL backends (`ssl_mode` in `[database]`) [UNVERIFIED].
- **TLS library:** Go `crypto/tls` for both server and outbound connections.

## Post-quantum status

- No Grafana Labs PQC statement found on the pages read.
- Go 1.24+ offers hybrid `X25519MLKEM768` by default when the binary's go.mod `go` line is >= 1.24; check with `go version -m` (look for `tlsmlkem=0`, which disables it).
- Behind a reverse proxy, the proxy decides the browser leg. Grafana Cloud endpoint PQ support is not documented.
- Stored secrets use AES (symmetric); KMS key types for the KEK are the cloud provider's concern.

## Actions

1. Set a unique `secret_key` per instance, stored outside the config repo; Enterprise: move the KEK to a KMS.
2. Enterprise: switch `[security.encryption] algorithm` to AES-GCM, then re-encrypt secrets.
3. Serve HTTPS (or a TLS proxy) and require TLS to the Grafana database and every data source.
4. Remove `tlsSkipVerify` from provisioned data sources.
5. Verify hybrid support: `openssl s_client -connect grafana.example.com:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- AES key size, `[server]` TLS minimum-version keys, Grafana Cloud at-rest/BYOK: not stated on the page read as of 2026-12-05.

## Sources

- https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/ (fetched 2026-12-05)
- https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/encrypt-secrets-using-aws-kms/ (located via search 2026-12-05, not fetched)
- https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/encrypt-secrets-using-hashicorp-key-vault/ (located via search 2026-12-05, not fetched)
