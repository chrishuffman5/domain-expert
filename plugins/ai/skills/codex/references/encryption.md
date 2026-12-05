# Codex Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Credentials:** Codex caches login details "in a plaintext file at `~/.codex/auth.json` or in your OS-specific credential store". `cli_auth_credentials_store` selects `file` (auth.json under `CODEX_HOME`), `keyring` (OS store, fails if unavailable), `auto` (OS store, falls back to file) or `ephemeral` (memory only). The default value is not stated on the auth page. Admins can enforce it via managed requirements.
- OpenAI says to treat `~/.codex/auth.json` like a password: it contains access tokens.
- **Local state:** config, history (cap with `history.max_bytes`), logs (`log_dir`) and session files live under `CODEX_HOME` (default `~/.codex`) unencrypted by Codex; `codex exec --ephemeral` avoids persisting session files on shared runners.
- **Codex cloud:** environment secrets are stored encrypted and exposed only to the setup script (see `references/cloud-and-environments.md`).
- **Provider side:** OpenAI states AES-256 encryption at rest for business data. API-key sign-in follows the API organization's retention (up to 30 days for abuse monitoring, ZDR for eligible endpoints); ChatGPT sign-in follows the workspace's retention/residency settings. No Codex-specific retention statement on the page read. BYOK/EKM is not mentioned there.

## Transport encryption

- OpenAI states TLS 1.2+ in transit between customers and OpenAI.
- The CLI is Rust. The `codex-rs` workspace pins `rustls` 0.23.46 with the `aws_lc_rs` provider (used by `tokio-tungstenite` websockets with native roots) and `reqwest` 0.12 without an explicit TLS-backend feature in the workspace manifest, so the HTTPS backend is not determined from the manifest alone [UNVERIFIED].
- Custom CA: `CODEX_CA_CERTIFICATE`, falling back to `SSL_CERT_FILE`, then system roots (openai/codex PR #14239; confirm in your release).
- Streamable HTTP MCP servers and the `[otel]` OTLP/HTTP exporter are separate TLS endpoints.

## Post-quantum status

- OpenAI documents no PQC setting for Codex and no hybrid ML-KEM support on its API endpoints [UNVERIFIED].
- rustls 0.23 with aws-lc-rs offers `X25519MLKEM768` by default (see the `api-realtime:grpc` skill's rustls notes); if the websocket path uses that config it is hybrid-capable on the client side [UNVERIFIED]. The reqwest path depends on its TLS backend [UNVERIFIED].

## Actions

1. Set `cli_auth_credentials_store = "keyring"` (or `ephemeral` in CI) so tokens are not left in plaintext `auth.json`.
2. Use `--ephemeral` and a short-lived `CODEX_HOME` on shared runners; keep `~/.codex` on an encrypted volume.
3. Put anything sensitive for Codex cloud in Secrets, not environment variables.
4. Behind a TLS-inspecting proxy, set `CODEX_CA_CERTIFICATE` and confirm the proxy's upstream groups.
5. Test endpoints: `openssl s_client -connect api.openai.com:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+); results are [UNVERIFIED] until OpenAI states support.

## Verification gaps

- Default `cli_auth_credentials_store`; reqwest TLS backend in release builds; exact session-file path; Codex-specific retention.

## Sources

- https://learn.chatgpt.com/docs/auth (fetched 2026-12-05; developers.openai.com/codex/auth redirects here)
- https://openai.com/enterprise-privacy/ (fetched 2026-12-05)
- https://github.com/openai/codex/blob/main/codex-rs/Cargo.toml (fetched 2026-12-05)
- https://github.com/openai/codex/pull/14239 (fetched 2026-12-05)
