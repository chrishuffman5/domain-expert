# Evals Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Each vendor is cited only for its own product.

## Storage encryption

An eval harness stores test sets, golden answers, model outputs, grader transcripts and API keys. Unless a hosted service is used, all of these are ordinary files you own.
- **Local/CI harnesses:** open-source frameworks such as `openai/evals` and `anthropics/evals`, and repo trigger-eval JSON, add no encryption. Results and `.jsonl` logs land on disk or as CI artifacts. Encrypt the volume or bucket, and keep held-out sets out of public repos to avoid contamination.
- **API keys:** read from environment or CI secrets. Never commit them in eval configs or notebooks.
- **OpenAI hosted Evals:**
  - `/v1/evals` application state is kept **until deleted**, plus abuse-monitoring logs for up to 30 days. Not ZDR-eligible.
  - Uploaded datasets (`/v1/files`) follow the same rule, and can auto-delete via `expires_after`.
  - EKM (keys in your AWS KMS, Google Cloud KMS or Azure Key Vault) encrypts application state.
  - Hosted Evals is winding down (see `versions/openai-hosted-evals-2026.md`). Export and delete data before shutdown.
- **Anthropic Console evaluation tool / Claude API:** retention and encryption were not re-fetched this round. Use the `claude-api` skill for Anthropic data-retention specifics.
- **Bedrock model evaluation jobs** (AWS): pass a customer-managed KMS key in `customerEncryptionKeyId` on `CreateEvaluationJob`.

## Transport encryption

- Evals call model APIs over HTTPS. The client runtime's TLS decides key exchange: Python `ssl`/OpenSSL for most harnesses, Node.js bundled OpenSSL for JS harnesses.
- Bedrock requires TLS 1.2 and recommends TLS 1.3 (AWS). OpenAI TLS versions are not stated on the page read.

## Post-quantum status

- Evals carry no crypto of their own. PQ depends on each model endpoint and on the harness runtime (OpenSSL 3.5+ default group list includes `X25519MLKEM768`).
- No OpenAI or Anthropic PQ TLS statement was found in this round. A PQ-readiness eval must grade the negotiated group, never a model's claim.

## Actions

1. Keep held-out sets and transcripts in encrypted, access-controlled storage, and never in public repos.
2. Delete hosted eval runs and files when done. Set `expires_after` on OpenAI files.
3. Enable EKM (OpenAI) or KMS keys on evaluation jobs (Bedrock) when key custody matters.
4. Pin harness runtimes to OpenSSL 3.5+ and record `ssl.OPENSSL_VERSION` in eval run metadata.

## Verification gaps

- At-rest cipher for OpenAI Evals data and Anthropic Console eval data: not stated or not fetched as of 2026-12-05.

## Sources

- https://developers.openai.com/api/docs/guides/your-data (fetched 2026-12-05)
- https://docs.aws.amazon.com/bedrock/latest/userguide/data-encryption.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/bedrock/latest/userguide/data-protection.html (fetched 2026-12-05)
