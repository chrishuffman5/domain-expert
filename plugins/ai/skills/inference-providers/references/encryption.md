# Inference Providers Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Each provider is cited only for its own product.

## Storage encryption

- **Amazon Bedrock (AWS):**
  - Model providers have no access to Bedrock logs or to customer prompts and completions.
  - Customer-managed KMS keys can encrypt customization jobs and custom models (`customModelKmsKeyId`), agents (`customerEncryptionKeyArn`), knowledge-base ingestion (`kmsKeyArn`), evaluation jobs (`customerEncryptionKeyId`) and S3 data (SSE-KMS).
  - Default at-rest key type for invocation data is not stated on the pages read. See `data-retention.html`, which was not fetched.
- **Google Vertex AI / Agent Platform (Google):**
  - In-memory cache is deleted within 24 h. Durable cache uses Google default encryption, is deleted within 24 h, and **does not support CMEK**. Turn caching off with `cacheConfig` `disableCache: true`.
  - Google may log prompts for abuse detection.
  - Claude Advanced AI / CVP-enabled Claude models retain prompts and responses for up to 30 days by default.
  - Grounding with Google Search stores derived queries for 3 days and cannot be disabled.
  - Google won't train on your data without permission.
- **Microsoft Foundry (Microsoft):**
  - Data at rest stays in the deployment's Azure geography for every deployment type. Global/DataZone choices govern only where inference is processed.
  - The Developer tier auto-deletes fine-tuned deployments after 24 h.
  - CMEK for Foundry resources: not re-fetched this round.
- **OpenRouter (OpenRouter):**
  - Provider routing can require `zdr: true` (Zero Data Retention endpoints) and `data_collection: "deny"` (excludes hosts with non-transient logging).
  - BYOK provider keys are stored encrypted (algorithm not stated).
- **Local credentials:** AWS profiles, ADC JSON, Azure keys and OpenRouter keys live in plaintext dotfiles or env vars. Prefer IAM roles, workload identity and Entra ID keyless auth over static keys.

## Transport encryption

- **Bedrock:** AWS requires TLS 1.2 and recommends TLS 1.3. FIPS 140-3 endpoints are available. Inter-Region (cross-Region inference) traffic stays on the AWS network, encrypted. PrivateLink is available.
- **Vertex AI:** `*.googleapis.com` over TLS.
- **Foundry:** `*.services.ai.azure.com`. TLS versions not re-fetched this round.
- **OpenRouter:** `openrouter.ai/api` over HTTPS. TLS versions not stated on the pages read.
- **Client runtime decides the client offer:**
  - AWS publishes per-SDK PQ TLS minimums: Node.js v22.20/v24.9, AWS CLI v2.34.54 (Linux), Boto3 via Python linked to OpenSSL 3.5+ with a PQ-enabled crypto policy on Linux, Go 1.24.
  - For Java, hybrid TLS in the JDK is on by default in JDK 27+ and 25.0.5+ (JEP 527). The AWS CRT HTTP client (SDK v2.35.11+) is the documented path.

## Post-quantum status

- Google: `*.googleapis.com` and Cloud load balancers offer hybrid ML-KEM by default.
- AWS: its SDK PQ TLS page covers clients only and names no Bedrock endpoint, so Bedrock endpoint support is [UNVERIFIED]. (S3 endpoints have offered hybrid ML-KEM since 2025-11.)
- Azure Foundry and OpenRouter endpoints: no PQ statement found [UNVERIFIED].

## Actions

1. Set customer-managed KMS keys on every Bedrock resource that accepts one, and SSE-KMS on training/data buckets.
2. On Vertex, disable caching and avoid Search grounding when ZDR is required. Enrol Claude Advanced AI models in the required safeguards before assuming ZDR.
3. On OpenRouter, set `zdr: true` and `data_collection: "deny"` for regulated traffic.
4. Upgrade SDK/runtime to AWS's PQ minimums (OpenSSL 3.5+), then verify each endpoint with `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768`.
5. Replace static API keys with role/workload identity auth.

## Verification gaps

- Not stated or not fetched as of 2026-12-05: Bedrock invocation-data retention and default key type (`data-retention.html`), Bedrock-runtime PQ TLS, Foundry CMEK and TLS policy, OpenRouter at-rest cipher and TLS.

## Sources

- https://docs.aws.amazon.com/bedrock/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/bedrock/latest/userguide/data-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-05)
- https://docs.cloud.google.com/gemini-enterprise-agent-platform/resources/zero-data-retention (fetched 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- https://learn.microsoft.com/en-us/azure/ai-foundry/foundry-models/concepts/deployment-types (fetched 2026-08-05 via `azure-foundry.md`)
- https://openrouter.ai/docs/features/provider-routing and https://openrouter.ai/docs/use-cases/byok (fetched 2026-08-05 via `openrouter.md`)
