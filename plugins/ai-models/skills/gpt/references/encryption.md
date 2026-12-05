# OpenAI GPT Encryption and Post-Quantum Status

> Baseline from OpenAI documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the route and project in use. Cloud routes (Microsoft Foundry, Amazon Bedrock, Vertex AI) follow that provider's controls; see the cloud-platforms `azure`, `aws`, `gcp` skills and the `amazon-nova` and `gemini` skills.

## Storage encryption

- OpenAI API data is encrypted at rest with AES-256 (enterprise privacy page).
- No training on API data by default (since 2023-03-01) unless you opt in.
- Abuse monitoring logs: up to 30 days by default for most endpoints; none for transcriptions, translations and moderations.
- Application state: Responses stored 30 days by default (`store`); Chat Completions none by default (audio outputs 1 hour); Conversations, Files, Batches, fine-tuning jobs, Evals, vector stores and Assistants threads kept until deleted (Assistants objects purged 30 days after deletion). Files support `expires_after`.
- Prompt caching keeps encrypted tensors in GPU-local storage for up to 24 hours.
- Zero Data Retention (ZDR) or Modified Abuse Monitoring (MAM): approval required, chosen per organization or project. Under ZDR `store` is always treated as `false` on `/v1/responses` and `/v1/chat/completions`; ZDR-ineligible endpoints may still store state. Image/file inputs flagged by CSAM scanning are retained for review even under ZDR/MAM.
- Enterprise Key Management (EKM): customer content (application state) encrypted with your key in AWS KMS, Google Cloud KMS or Azure Key Vault. Not supported: Assistants (`/v1/assistants`) and vision fine-tuning (calls error in EKM projects).
- Data residency is configured per project (separate guide, not fetched).

## Transport encryption

- TLS 1.2+ between customers and OpenAI and between OpenAI and its service providers.
- Cipher policy and key-exchange groups are not stated on the pages read.
- Client TLS comes from the SDK runtime: Python's linked OpenSSL, Node's bundled OpenSSL (v22.20.0 bundles OpenSSL 3.5.2, v24.9.0 bundles 3.5.3 per nodejs.org), Go's crypto/tls.

## Post-quantum status

- No OpenAI statement on hybrid ML-KEM for the API endpoint [UNVERIFIED]; test it.
- Cloud routes inherit the cloud endpoint: see `gemini` (googleapis.com), `amazon-nova` (Bedrock) and the cloud-platforms `azure` skill (Foundry).
- Windows/.NET clients use SChannel, whose ML-KEM groups are off by default; see the os `windows-server` and `windows-client` skills.

## Actions

1. Test the host from the SDK base URL: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Apply for ZDR or MAM for sensitive workloads and set `store=false` explicitly; avoid stateful endpoints you do not need.
3. Use EKM where eligible; keep Assistants and vision fine-tuning out of EKM projects.
4. Run SDKs on runtimes that offer the hybrid group (OpenSSL 3.5+, Node 22.20+/24.9+, Go 1.24+ with go.mod `go 1.24`+).
5. Set `expires_after` on uploaded Files and delete Conversations and vector stores you no longer need.

## Verification gaps

- TLS 1.3 support, key-exchange groups and PQ roadmap not stated on the pages read; trust.openai.com not fetched.
- Data residency regions and EKM key-rotation behavior not fetched.

## Sources

- https://openai.com/enterprise-privacy/ (fetched 2026-12-05)
- https://developers.openai.com/api/docs/guides/your-data (fetched 2026-12-05)
- https://developers.openai.com/api/docs/guides/private-safety-processing (located via search 2026-12-05, not fetched)
- https://openai.com/business-data/ (located via search 2026-12-05, not fetched)
- https://openai.com/security-and-privacy/ (located via search 2026-12-05, not fetched)
- https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (Node runtime vendor; verified in an earlier round 2026-12-05)
