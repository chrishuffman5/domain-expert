# DeepSeek Encryption and Post-Quantum Status

> Baseline from DeepSeek documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the deployment in use.

## Storage encryption

- Hosted service: DeepSeek's privacy policy (last updated 2026-02-10) says it collects, processes and stores personal data in the People's Republic of China, keeps account data as long as the account exists, and uses user input to train models (opt-out is listed as a right; method not described).
- End-user data from apps built on the Open Platform (API) is outside that policy's scope; the developer is controller. The Open Platform privacy policy did not load on 2026-12-05.
- Security wording is "commercially reasonable technical, administrative, and physical security measures"; no encryption-at-rest algorithm, ZDR option or customer-managed key is stated.
- Self-hosted R1 weights (`huggingface.co/deepseek-ai`): storage encryption is your volume/object-store encryption.

## Transport encryption

- No TLS-version statement found for the hosted API on the pages read.
- Self-hosted serving (vLLM, SGLang, TGI): your TLS terminator decides the protocol; keep the inference port off public networks.
- Downloads: integrity comes from pinning the Hugging Face commit and SHA-256 digests.

## Post-quantum status

- No DeepSeek PQC statement for the hosted API [UNVERIFIED]; test it.
- DeepSeek publishes no weight signatures [UNVERIFIED]; any signing today would be classical, while SHA-256 digests resist quantum attack.

## Actions

1. Classify data before using the hosted API: storage is in the PRC and input may be used for training.
2. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client). A classical group means harvest-now-decrypt-later exposure.
3. For sensitive workloads self-host R1 behind a PQ-capable TLS terminator (OpenSSL 3.5+ or Go 1.24+ proxy).
4. Pin R1 shards to a commit and verify SHA-256 digests before load; encrypt the weight store.

## Verification gaps

- API retention period, TLS versions, at-rest encryption and any ZDR option not stated as of 2026-12-05.

## Sources

- https://cdn.deepseek.com/policies/en-US/deepseek-privacy-policy.html (fetched 2026-12-05)
- https://chat.deepseek.com/downloads/DeepSeek%20Open%20Platform%20Privacy%20Policy.html (located via search 2026-12-05; fetch failed)
- https://cdn.deepseek.com/policies/en-US/deepseek-open-platform-terms-of-service.html (located via search 2026-12-05, not fetched)
- https://huggingface.co/deepseek-ai/DeepSeek-R1 (cited in SKILL.md; not re-fetched)
