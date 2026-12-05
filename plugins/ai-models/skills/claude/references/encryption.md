# Claude Encryption and Post-Quantum Status

> Baseline from Anthropic documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the route and account in use. Cloud-partner routes (Bedrock, Google Cloud, Microsoft Foundry) follow that provider's controls; see the `amazon-nova`, `gemini` and cloud-platforms `aws`/`gcp`/`azure` skills.

## Storage encryption

- Claude API retention: conversation content is not retained by default, except Covered Models (Fable 5.x, Mythos 5.x), which require 30-day retention.
- Feature retention: Batch 29 days; code execution containers up to 30 days; Files API until deleted or expired; structured-output schemas cached up to 24 hours; prompt cache held for the cache TTL; flagged content up to 2 years, even under ZDR or HIPAA arrangements.
- Zero data retention (ZDR) is per organization on request (sales). It covers Messages and Token Counting for eligible features, Claude Code with commercial API keys, Claude Platform on AWS and Claude Models on Google Cloud (Anthropic managed). Excluded: Console, Managed Agents, consumer plans, Files API, Batch, code execution, MCP connector, and Covered Models unless authorized or run under Enterprise Frontier Safeguards.
- CMEK (optional, eligible orgs via account team): AWS KMS, Google Cloud KMS or Azure Key Vault encrypt "certain data at rest". The key protects only data written after it takes effect, cannot be removed or replaced once attached, and disabling it stops decryption within about an hour. A CMEK workspace on Claude Platform must retain data. CMEK enables Access Transparency.
- Default at-rest algorithm: not stated on the pages read.

## Transport encryption

- Anthropic's retention, CMEK and security-posture pages make no TLS-version statement; they point to the Trust Center (trust.anthropic.com) for security detail.
- ZDR and Access Transparency organizations cannot call the API directly from a browser (cross-origin requests rejected).
- `inference_geo` on `/v1/messages`, data residency and IP allowlisting (beta) control where traffic is processed and who can reach the API.
- Client TLS comes from the SDK runtime: Python's linked OpenSSL, Node's bundled OpenSSL, Go's crypto/tls.

## Post-quantum status

- No Anthropic statement on hybrid ML-KEM for the Claude API endpoint [UNVERIFIED]; test it.
- Partner routes inherit the partner endpoint: see `gemini` for googleapis.com and `amazon-nova` for Bedrock.
- Windows/.NET clients use SChannel, whose ML-KEM groups are off by default; see the os `windows-server` and `windows-client` skills.

## Actions

1. Test the host from the SDK base URL: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Request ZDR for sensitive workloads and avoid features excluded from it (Files API, Batch, code execution).
3. Use CMEK where eligible; plan key custody first, because the key cannot be swapped after attachment.
4. Run SDKs on runtimes that offer the hybrid group (OpenSSL 3.5+, Go 1.24+ with go.mod `go 1.24`+).
5. Set `inference_geo` and IP allowlisting where residency or network restriction is required.

## Verification gaps

- TLS versions, cipher policy and default at-rest algorithm not stated on platform.claude.com pages read; Trust Center content not fetched.
- CMEK coverage per product is on separate pages not fetched.

## Sources

- https://platform.claude.com/docs/en/manage-claude/cmek (fetched 2026-12-05)
- https://platform.claude.com/docs/en/manage-claude/api-and-data-retention (fetched 2026-12-05)
- https://platform.claude.com/docs/en/manage-claude/compliance-security-posture/overview (fetched 2026-12-05)
- https://platform.claude.com/docs/en/manage-claude/data-residency (located via fetched page links 2026-12-05, not fetched)
- https://trust.anthropic.com (located via fetched page links 2026-12-05, not fetched)
