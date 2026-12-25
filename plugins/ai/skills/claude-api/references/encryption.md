# Claude API Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Anthropic side:** infrastructure-level disk encryption (AES-256) for the first-party API (stated on the Claude Code data-usage page). Key hierarchy is not described.
- **CMEK (optional, by account-team enablement):** your key in AWS KMS, Google Cloud KMS or Azure Key Vault encrypts "certain data at rest"; coverage differs per product. Once attached, a key can't be removed or replaced; it protects only data written afterwards; about an hour after you disable it Anthropic can no longer decrypt; deleting it makes the data unrecoverable. Enabling CMEK also enables Access Transparency, which blocks direct browser calls to the API.
- **Retention (per feature):** conversation content is not retained by default except Covered Models (30 days); flagged content up to 2 years. Not ZDR-eligible: Files API (until deleted/expired), Message Batches (29 days), Agent Skills and MCP connector (standard policy), code execution containers (up to 30 days). Prompt caching is ZDR-eligible: KV cache and hashes are held in memory for the TTL. Message threads are encrypted under a server-managed key and never written to durable storage.
- **Client side:** API keys are bearer secrets in your environment or secret manager; the SDKs do not encrypt them.

## Transport encryption

- TLS 1.2+ for API traffic (stated for Claude Code's API traffic on the data-usage page; the retention and CMEK pages make no TLS statement). The certificates for `api.anthropic.com` are changing to P-384 keys: a TLS 1.2 client or proxy needs P-384 (`secp384r1`), and the Claude API will require TLS 1.3 in the future. Enable TLS 1.3 and remove leaf or intermediate certificate pins. (https://platform.claude.com/docs/en/api/errors#tls-handshake-errors, read 2026-12-25)
- The SDK's runtime decides the TLS stack: Python `ssl` (system OpenSSL), Node.js bundled OpenSSL, Go `crypto/tls`, Java JSSE. Custom `httpx`/undici clients passed to the SDK inherit their own TLS config.
- Bedrock, Google Cloud's Agent Platform and Foundry endpoints are TLS-terminated by those clouds.
- Remote MCP servers used through the MCP connector are reached by Anthropic's servers, not your client.

## Post-quantum status

- No PQC parameter in the Messages API and no Anthropic statement on hybrid ML-KEM at `api.anthropic.com` [UNVERIFIED].
- Client side: Node.js v22.20+/v24.9+ (OpenSSL 3.5) and Python linked to OpenSSL 3.5+ offer `X25519MLKEM768` by default; Go needs 1.24+ with `go.mod` `go` >= 1.24; Java needs JDK 27+ or 25.0.5+ (JEP 527).
- Vertex/Agent Platform: Google states `*.googleapis.com` offers hybrid ML-KEM. Bedrock: AWS PQ TLS SDK minimums apply.

## Actions

1. Keep API keys in a secret manager; rotate them; never ship them to browsers.
2. Turn on ZDR or CMEK where retention or key control is required; check feature eligibility first (Files, Batches, Skills, MCP connector are not ZDR).
3. Upgrade client runtimes to OpenSSL 3.5+ and do not pin classical curve lists.
4. Test the endpoint: `openssl s_client -connect api.anthropic.com:443 -tls1_3 -groups X25519MLKEM768`; record as [UNVERIFIED] observation.

## Verification gaps

- Anthropic's minimum TLS version for the API on a platform.claude.com page; data classes covered by CMEK on Claude Platform (separate coverage page not fetched).

## Sources

- https://platform.claude.com/docs/en/manage-claude/api-and-data-retention (fetched 2026-12-05)
- https://platform.claude.com/docs/en/manage-claude/cmek (fetched 2026-12-05)
- https://code.claude.com/docs/en/data-usage (fetched 2026-12-05)
- https://trust.anthropic.com (linked, not fetched)
- https://nodejs.org/en/blog/release/v22.20.0 (cited by sibling skills, not re-fetched)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (Vertex platform vendor; fetched 2026-12-04 by an earlier agent)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (Bedrock platform vendor; fetched 2026-12-04 by an earlier agent)
