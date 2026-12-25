# Antigravity Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-25. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Sign-in tokens:** stored in the OS secure keychain (Keychain, Secret Service, Windows Credential Manager). A file-backed fallback (`~/.gemini/antigravity-cli/antigravity-oauth-token`) is used when the keyring is unavailable, over SSH, or by Remote Control daemons; its encryption is not stated.
- **MCP OAuth tokens:** `~/.gemini/antigravity/mcp_oauth_tokens.json`. The MCP page states no file permissions or encryption at rest.
- **MCP config:** `mcp_config.json` can hold tokens in `env` and `headers`; the CLI writes it with owner-only permissions (1.5.29+), which is not encryption.
- **Local state:** settings (mode 0600), conversations (SQLite), logs and backups under `~/.gemini/`. No application-level encryption is documented.
- **Plugin import:** staged `mcp_config.json` files are written `0600` (1.5.31+).
- **Google side:** Google Cloud states storage-level AES-256 by default for customer content, with data keys wrapped by key encryption keys in its Keystore. That page covers Google infrastructure and Google Cloud; an Antigravity consumer-plan statement was not found.
- **Customer keys:** Gemini Enterprise through the Admin Console has no CMEK. Through the Google Cloud console, CMEK applies to Cloud Logging buckets in your project, not to inference.

## Transport encryption

- **Updates and install:** HTTPS; the installer checks the download against a SHA-512 from the manifest.
- **Remote MCP:** Streamable HTTP. `agy mcp add` accepts both `http://` and `https://`, so TLS is not forced. 1.6.4 blocks `https://` to `http://` OAuth redirect downgrades.
- **Enterprise model gateway:** must be `https://` unless localhost (1.5.5+).
- **Local listeners:** `--hub` and `agy mic-serve` are local services. Keep them on loopback and reach them through SSH.
- **Remote Control:** WebRTC sessions; the host strictly checks SHA-256 DTLS fingerprints.
- **Proxy:** `HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`, `NO_PROXY`. `sandboxProxy` takes a certificate file for your own proxy. A custom CA bundle variable is not documented.

## Post-quantum status

- Antigravity pages checked document no PQC setting [UNVERIFIED].
- Google states `google.com` and `*.googleapis.com` endpoints offer hybrid ML-KEM; load balancer support was opt-in at first. Other Antigravity hosts are not named.
- Google's roadmap targets full PQC readiness by 2029.

## Actions

1. Keep the OS keyring unlocked so tokens do not fall back to a file.
2. Protect `~/.gemini/` with full-disk encryption and keep it out of unencrypted backups.
3. Use `https://` MCP URLs and keep secrets out of committed `.agents/mcp_config.json`.
4. Keep `--hub` and `mic-serve` on loopback.
5. Behind a TLS-inspecting proxy, check the negotiated group on both legs before any PQ claim.

## Verification gaps

- Not stated in the pages read: client TLS versions and library, mTLS, conversation-store encryption, fallback token file protection, consumer-plan at-rest terms.

## Sources

- https://antigravity.google/docs/cli/troubleshooting (fetched 2026-12-25)
- https://antigravity.google/docs/mcp (fetched 2026-12-25)
- https://antigravity.google/docs/enterprise (fetched 2026-12-25)
- https://antigravity.google/docs/cli/reference (fetched 2026-12-25)
- https://antigravity.google/docs/settings (fetched 2026-12-14)
- https://antigravity.google/cli/install.sh (fetched 2026-12-14)
- https://github.com/google-antigravity/antigravity-cli/blob/main/CHANGELOG.md (read 2026-12-25)
- https://docs.cloud.google.com/docs/security/encryption/default-encryption (fetched 2026-12-25)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-25)
