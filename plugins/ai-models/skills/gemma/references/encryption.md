# Gemma Encryption and Post-Quantum Status

> Baseline from Google documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Gemma is open-weight: you own storage and transport unless you use a Google-hosted endpoint.

## Storage encryption

- Checkpoints carry no encryption of their own. Encrypt the weight store (volume encryption, or object storage with KMS keys) and the serving host's cache directories.
- Hosted Gemma on Vertex AI follows Vertex controls: Google default encryption at rest; caching, logging and ZDR behavior are described in the `gemini` skill's `references/encryption.md`.
- Integrity: download from Google's official Hugging Face org (`huggingface.co/google`) or Google's channels, pin the revision and record SHA-256 digests. Gated checkpoints require accepting the Gemma terms.

## Transport encryption

- Self-hosted serving (Ollama, vLLM, llama.cpp, TGI): your TLS terminator decides protocol and groups; keep the inference port private.
- Vertex AI endpoints are `*.googleapis.com` hosts behind Google front ends.
- Downloads from Hugging Face use Hugging Face's TLS endpoint; its PQ status is not documented by Google [UNVERIFIED].

## Post-quantum status

- Google states googleapis.com endpoints and Cloud load balancers offer hybrid ML-KEM (LBs by default since Oct 2026), so Vertex-hosted Gemma is PQ-capable server-side; the client must offer the group.
- Self-hosted Gemma is PQ only if your terminator is (OpenSSL 3.5+ default includes X25519MLKEM768; Go 1.24+ with go.mod `go 1.24`+).
- Weight signatures (e.g. OpenSSF `model-signing` [UNVERIFIED]) are classical today; SHA-256 digests resist quantum attack.

## Actions

1. Put self-hosted servers behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator, or a Google Cloud load balancer.
2. Pin weights by revision and SHA-256 digest; verify before load.
3. Encrypt weight stores and model caches with KMS-backed keys.
4. Test any endpoint: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).

## Verification gaps

- No Gemma signature or checksum manifest was found on the pages cited (not re-fetched 2026-12-05); Hugging Face transport PQ status not documented.

## Sources

- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified in an earlier round 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/vertex-ai-zero-data-retention (fetched 2026-12-05)
- https://ai.google.dev/gemma/terms/ (cited in SKILL.md; not re-fetched)
- https://huggingface.co/google/gemma-4-31B-it (cited in SKILL.md; not re-fetched)
