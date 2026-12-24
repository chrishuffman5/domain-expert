# Fine-Tuning Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Each vendor is cited only for its own product.

## Storage encryption

**Self-hosted (Unsloth):** Unsloth adds no encryption. Datasets, checkpoints, LoRA adapters, merged weights and GGUF files are plain files on your disk or bucket.
- Encrypt them with volume or object-store encryption, using KMS-wrapped keys.
- `push_to_hub*` uploads weights to Hugging Face. Keep the `token=` argument out of code and notebooks; read it from the environment.

**OpenAI fine-tuning:**
- `/v1/fine_tuning/jobs`, `/v1/files` and `/v1/evals` keep application state **until deleted**. Abuse-monitoring logs are kept up to 30 days. None of the three is ZDR-eligible.
- Files can auto-delete via `expires_after`.
- API data is not used for training unless you opt in.
- **Enterprise Key Management (EKM)** encrypts customer content at OpenAI with keys in your AWS KMS, Google Cloud KMS or Azure Key Vault. It does **not** cover vision fine-tuning (or Assistants).
- At-rest algorithm: not stated on the page read.

**Vertex AI (Gemini tuning):**
- Google won't train or fine-tune on your data without permission.
- Gemini caching is deleted within 24 hours; durable cache uses Google default encryption and does not support CMEK.
- CMEK for tuning jobs and tuned models: not stated on the page read.

**Amazon Bedrock model customization:**
- Custom models are encrypted at rest.
- Pass a customer-managed KMS key via `customModelKmsKeyId` on `CreateModelCustomizationJob` to cover the job and the output model.
- Training, validation and output data in S3 can use SSE-KMS.

## Transport encryption

- **Bedrock:** AWS requires TLS 1.2 and recommends TLS 1.3. FIPS 140-3 endpoints are available.
- **Vertex AI:** uses `*.googleapis.com` over TLS.
- **OpenAI:** TLS versions are not stated on the page read.
- **Client runtime decides the client side:** Python `ssl` (OpenSSL it links), Node.js bundled OpenSSL, Go `crypto/tls`. Hugging Face Hub uploads use the same Python stack.

## Post-quantum status

- Training frameworks add no PQC.
- `*.googleapis.com` offers hybrid ML-KEM (Google). AWS documents client-side PQ TLS minimums per SDK, but no Bedrock endpoint statement was found on the AWS SDK PQ TLS page.
- OpenAI states nothing on PQ TLS on the page read.
- ML-DSA support in model-signing tooling is not confirmed [UNVERIFIED].

## Actions

1. Encrypt datasets, checkpoints and exported weights at rest with KMS-wrapped keys, and delete intermediate checkpoints after export.
2. On OpenAI, delete training files and jobs when done (`expires_after` on files), and enable EKM if key custody is required (not for vision fine-tuning).
3. On Bedrock, always set `customModelKmsKeyId` and SSE-KMS on the training buckets.
4. Run Python clients on OpenSSL 3.5+ (`python3 -c "import ssl; print(ssl.OPENSSL_VERSION)"`). On Linux, also check that the system crypto policy enables PQ groups.
5. Keep weight signing crypto-agile so keys and algorithms can rotate.

## Verification gaps

- OpenAI at-rest cipher and TLS versions; Vertex tuning-job CMEK; Bedrock-runtime PQ TLS: not stated on the pages read 2026-12-05.

## Sources

- https://developers.openai.com/api/docs/guides/your-data (fetched 2026-12-05)
- https://docs.cloud.google.com/gemini-enterprise-agent-platform/resources/zero-data-retention (fetched 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- https://docs.aws.amazon.com/bedrock/latest/userguide/data-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/bedrock/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-05)
