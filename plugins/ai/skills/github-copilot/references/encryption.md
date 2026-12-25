# GitHub Copilot Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Model hosting decides where prompts go** (docs.github.com model-hosting reference):
  - OpenAI models: OpenAI and GitHub's Azure infrastructure, under a zero data retention agreement with OpenAI.
  - Anthropic models: hosted via AWS (Amazon Bedrock "doesn't store or log your prompts and completions"), Anthropic PBC and Google Cloud. ZDR covers GA features only. **Claude Fable 5.1, Fable 5.2 and Opus 5.6 are not covered by default**: Anthropic retains prompts and outputs for safety classifiers; eligible Business/Enterprise customers may be approved for zero data retention. Some beta features (e.g. tool search) are excluded too.
  - Google Gemini on GCP: GitHub uses Google durable caching; "Cached data is encrypted and held for up to 24 hours."
  - xAI: zero data retention API policy, in-memory only.
  - Microsoft MAI models: Azure, inside GitHub's tenant.
  - Open-weight (Kimi K3.1 Pro): hosted by GitHub on Fireworks AI; prompts are not sent to the original model developer.
  - Inline suggestions: Azure for Business/Enterprise; Fireworks AI for Free and Student.
- **Training:** GitHub does not train on Copilot Business/Enterprise customer data. Individual-plan data may be used unless the user opts out.
- **Audit log:** 180-day retention; stream to a SIEM for longer. No client-session or local-prompt capture.
- **At-rest algorithm and customer-managed keys for Copilot data: not stated** on the pages read.
- **Local secrets:** never put tokens in instruction/prompt/agent files. Cloud-agent automation sessions are visible to everyone with repo access, so keep secrets out of their prompts.

## Transport encryption

- IDE traffic uses the editor's TLS stack (VS Code: Electron/Node.js and Chromium). GitHub does not document TLS versions for Copilot endpoints on the pages read.
- The cloud agent runs on GitHub Actions runners. Its integrated firewall restricts egress, but it does not work with self-hosted or Windows runners. There, set proxy env vars and control egress yourself.
- MCP: each URL server is its own TLS endpoint; stdio servers have no network transport.

## Post-quantum status

- GitHub documents no PQC setting or statement for Copilot as of 2026-12-05 [UNVERIFIED that none exists elsewhere].
- The PQ outcome depends on the client runtime (editor, Copilot CLI on Node.js, runner OpenSSL) and on GitHub's/hosting providers' TLS termination, which is undocumented. A TLS-inspecting proxy decides each leg separately.

## Actions

1. Block models outside ZDR (Claude Fable 5.1/5.2, Opus 5.6, excluded beta features) in Copilot policies if prompts must not be retained.
2. Confirm the org is on Business/Enterprise so the no-training commitment applies. Individual users should opt out.
3. Stream the audit log to a SIEM before the 180-day window drops events.
4. On self-hosted runners, use an OS image with OpenSSL 3.5+ and a controlled egress proxy, because the firewall is off there.
5. Test PQ with `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768` from the actual client network path.

## Verification gaps

- Copilot at-rest encryption algorithm, CMEK/BYOK, and TLS versions are not stated on the model-hosting page. The Copilot Product Specific Terms page returned only a header when fetched on 2026-12-05.

## Sources

- https://docs.github.com/en/copilot/reference/ai-models/model-hosting (fetched 2026-12-05)
- https://github.com/customer-terms/github-copilot-product-specific-terms (fetched 2026-12-05; body not returned)
- Audit-log and firewall statements: see `admin-and-governance.md` and `cloud-agent.md` sources (docs.github.com, fetched 2026-08-05).
- Re-verified 2026-12-25 (model retention and open-weight hosting only): https://docs.github.com/en/copilot/reference/ai-models/model-hosting (docs source)
