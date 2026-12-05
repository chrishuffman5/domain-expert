# Claude Code Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Credentials:** API keys and OAuth tokens go to the macOS Keychain when available; on Linux a file with mode `0600` (`~/.claude/.credentials.json`); on Windows a file that inherits the user-profile ACLs. The Linux/Windows files are protected by file permissions, not encryption.
- **Local transcripts:** stored **in plaintext** under `~/.claude/projects/` for 30 days by default (`cleanupPeriodDays`) to enable resume. Desktop/Cowork transcripts are exempt from that limit by default. Debug logs go to `~/.claude/debug/`.
- **Feedback bundles:** on Bedrock/Agent Platform/Foundry/gateway sessions, `/feedback` and survey uploads are written to `~/.claude/feedback-bundles/` (known key/token patterns redacted) instead of being sent.
- **Provider side (at rest):** Anthropic API: infrastructure disk encryption (AES-256); ZDR available for qualified Claude for Enterprise orgs. Bedrock: AES-256 with AWS-managed keys, customer-managed keys via AWS KMS. Google Cloud's Agent Platform: Google-managed keys, CMEK available. Foundry: depends on hosting option.
- **Retention:** commercial (Team/Enterprise/API) 30 days standard; consumer 30 days, or 5 years when model-improvement is allowed. `/feedback`, `/bug`, `/share` transcripts kept 5 years; survey-shared transcripts up to 6 months. `/feedback` data lands in Google Cloud Storage (encrypted at rest by default).
- **Cloud sessions:** Anthropic stores the session transcript; GitHub credentials are stored encrypted on Anthropic's servers and never enter the VM.

## Transport encryption

- All prompts and outputs are sent over **TLS 1.2+**; telemetry and error reports also go over TLS.
- Trust store: bundled Mozilla CA set plus the OS store by default (`CLAUDE_CODE_CERT_STORE=bundled,system`). Add a corporate CA with `NODE_EXTRA_CA_CERTS`.
- mTLS: `CLAUDE_CODE_CLIENT_CERT`, `CLAUDE_CODE_CLIENT_KEY`, `CLAUDE_CODE_CLIENT_KEY_PASSPHRASE`; files are re-read on connection-level errors (v2.1.232+). OTLP exporters keep their first-loaded cert until restart.
- Proxy: `HTTPS_PROXY`/`HTTP_PROXY`/`NO_PROXY`; no SOCKS. TLS-inspection proxies work when their root is in the OS store, which means the proxy, not Claude Code, negotiates the upstream TLS.
- Desktop-managed sessions read TLS/proxy variables only from managed settings and `~/.claude/settings.json`; cloud sessions ignore them in settings `env`.
- Remote MCP (`--transport http`) and OTel collectors are separate TLS endpoints; stdio MCP has no transport crypto.

## Post-quantum status

- No Claude Code PQC setting or statement. The TLS library the native binary uses is not named in the docs read [UNVERIFIED], so hybrid `X25519MLKEM768` support on the client side is unknown.
- Whether `api.anthropic.com` accepts hybrid ML-KEM is not stated by Anthropic [UNVERIFIED]. On Google Cloud, `*.googleapis.com` endpoints offer hybrid ML-KEM; on Bedrock, AWS's PQ TLS minimums apply (see SKILL.md PQC section).

## Actions

1. Set `cleanupPeriodDays` to the shortest workable value and keep `~/.claude/` on an encrypted volume; transcripts are plaintext.
2. On shared Linux/Windows hosts, confirm `.credentials.json` permissions, or use `apiKeyHelper` / cloud-provider credentials instead of stored keys.
3. Deliver proxy, CA and mTLS variables through managed settings so background agents and Desktop sessions get them.
4. Use ZDR (Anthropic) or CMEK/KMS (Agent Platform, Bedrock) where retention or key control is a requirement.
5. Test the hybrid group from the same network path: `openssl s_client -connect api.anthropic.com:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+); treat the result as a point-in-time observation [UNVERIFIED].

## Verification gaps

- Runtime/TLS library of the native installer binary; minimum TLS version beyond "1.2+"; key hierarchy behind Anthropic's AES-256 disk encryption.

## Sources

- https://code.claude.com/docs/en/data-usage (fetched 2026-12-05)
- https://code.claude.com/docs/en/security (fetched 2026-12-05)
- https://code.claude.com/docs/en/network-config (fetched 2026-12-05)
- https://platform.claude.com/docs/en/manage-claude/cmek (fetched 2026-12-05)
- https://trust.anthropic.com (linked from the pages above, not fetched)
