# Claude Agent SDK Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- `query()` spawns the bundled Claude Code binary, which writes JSONL transcripts **in plaintext** to `~/.claude/projects/<encoded-cwd>/` (or `$CLAUDE_CONFIG_DIR/projects/`); retention follows Claude Code's `cleanupPeriodDays` (30 days default).
- `SessionStore` mirrors transcripts to S3/Redis/Postgres/custom backends; encryption at rest is whatever that backend provides. It does not mirror `CLAUDE.md` memory or working-directory files.
- Credentials: `ANTHROPIC_API_KEY` or cloud-provider credentials from the environment; Claude Code's own credential storage applies if the binary is signed in (see the `claude-code` skill's `references/encryption.md`).
- Provider side: Anthropic API AES-256 disk encryption, ZDR/CMEK options; Bedrock/Agent Platform keys as documented by those clouds (see the `claude-api` skill).

## Transport encryption

- API traffic leaves from the Claude Code subprocess over TLS 1.2+, not from your Node/Python process. Proxy, CA and mTLS settings are Claude Code's (`HTTPS_PROXY`, `NODE_EXTRA_CA_CERTS`, `CLAUDE_CODE_CLIENT_CERT`/`_KEY`, `CLAUDE_CODE_CERT_STORE`), passed via `env` or settings.
- SDK-to-subprocess is stdio: no network crypto.
- In-process custom tools (SDK MCP servers) make outbound calls with your runtime's TLS; external HTTP/SSE MCP servers are separate TLS endpoints.

## Post-quantum status

- No SDK PQC setting. Hybrid key exchange on the API leg depends on the bundled binary's TLS library, not documented [UNVERIFIED], and on Anthropic's endpoint, not stated [UNVERIFIED].
- Your own tool code: Node.js v22.20+/v24.9+ and Python on OpenSSL 3.5+ offer `X25519MLKEM768` by default.

## Actions

1. Configure a `SessionStore` backend with encryption at rest and a KMS key; transcripts are long-lived harvest-now-decrypt-later data.
2. Shorten `cleanupPeriodDays` and keep the config dir on encrypted, per-tenant storage in multi-tenant hosts.
3. Pass proxy/CA/mTLS variables explicitly to the subprocess `env` so every session gets them.
4. Keep custom-tool runtimes on OpenSSL 3.5+ and never pin classical curve lists.

## Sources

- https://code.claude.com/docs/en/data-usage (fetched 2026-12-05)
- https://code.claude.com/docs/en/network-config (fetched 2026-12-05)
- https://code.claude.com/docs/en/agent-sdk/sessions (fetched 2026-08-05 for this skill)
- https://code.claude.com/docs/en/agent-sdk/hosting (fetched 2026-08-05 for this skill)
- https://nodejs.org/en/blog/release/v22.20.0 (cited by sibling skills, not re-fetched)
