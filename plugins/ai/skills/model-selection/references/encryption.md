# Model Selection: Encryption and Data Handling as Selection Criteria

> Baseline from vendor documentation fetched 2026-12-04/05. Documentation baseline, not a runtime audit. Encryption is a property of the platform and contract, not of the model: compare vendors on these rows, then read the vendor skill for detail.

## Storage encryption (data handling and residency)

- **Anthropic:** AES-256 at rest; CMEK (AWS KMS, Google Cloud KMS, Azure Key Vault) by account-team enablement; ZDR per feature. Fable 5.2 and Opus 5.6 require 30-day retention unless the organization is eligible for ZDR on them. `inference_geo: "us"` costs 1.1x. Detail: `claude-api` skill's `references/encryption.md`.
- **OpenAI:** AES-256 at rest; EKM/BYOK with AWS KMS, Google Cloud, Azure Key Vault; 30-day abuse-monitoring logs; ZDR/MAM by approval, not available for Conversations, Files, Vector stores or Batch. Regional residency +10% for models released on/after 2026-03-05; some models are residency-limited (see `openai-catalog.md`). Detail: `openai-api` skill's `references/encryption.md`.
- **Google (Gemini API / Vertex):** at-rest, CMEK and residency are documented by Google Cloud; not re-fetched here. Regional endpoints cost +10% over global.
- **Clouds (Bedrock, Foundry, Vertex):** the cloud's KMS, retention and residency apply instead of the model maker's; verify the model is offered in the region you need (`cloud-availability.md`).

## Transport encryption

- All first-party APIs are HTTPS. OpenAI states TLS 1.2+ for all customer traffic; Anthropic states TLS 1.2+ for Claude Code API traffic (see `claude-api`). The client runtime chooses the TLS stack (see each vendor skill).

## Post-quantum status

- PQC is not a model attribute. Google states hybrid ML-KEM on `*.googleapis.com`. No fetched Anthropic or OpenAI page states hybrid ML-KEM on its API endpoint [UNVERIFIED]; Bedrock runtime and Azure endpoints are covered by the `inference-providers` skill.

## Actions

1. Shortlist on residency, retention (ZDR eligibility of the features you need) and customer-managed keys before comparing quality or price.
2. Apply residency multipliers in cost estimates.
3. If PQ transport is mandatory, test the exact endpoint with `openssl s_client -tls1_3 -groups X25519MLKEM768` rather than choosing by model tier.

## Sources

- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- https://developers.openai.com/api/docs/guides/your-data (fetched 2026-12-05)
- https://openai.com/enterprise-privacy/ (fetched 2026-12-05)
- https://platform.claude.com/docs/en/manage-claude/api-and-data-retention (fetched 2026-12-05 for the `claude-api` skill)
- https://platform.claude.com/docs/en/manage-claude/cmek (fetched 2026-12-05 for the `claude-api` skill)
