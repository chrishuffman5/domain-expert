# Llama Encryption and Post-Quantum Status

> Baseline from Meta documentation, 2026-12-05. Documentation baseline, not a runtime audit: verify against your serving stack.

## Storage encryption

- This skill covers downloadable open weights (Llama 4 Scout, Llama 4 Maverick, Llama 3.3 70B Instruct); Meta holds no inference data for them. Storage encryption is your volume, object-store or artifact-registry encryption.
- Weights are license-gated (`huggingface.co/meta-llama`); Hugging Face access tokens and any signed download URLs are secrets: store them in a secrets manager, not in images or notebooks.
- Maverick's full weight set is a large, high-value artifact: encrypt it at rest and restrict who can read or redistribute it (license terms apply to redistribution).
- Hosted Llama services (Meta or third-party clouds) are out of scope here: use that provider's data-retention and key-management docs.

## Transport encryption

- Self-hosted serving (vLLM, TGI, llama.cpp): the model server or your TLS terminator decides TLS; most servers listen in plaintext unless configured, so keep the inference port off public networks.
- Downloads: integrity comes from pinning the Hugging Face commit and the per-file SHA-256 digests shown in the `meta-llama` repositories.

## Post-quantum status

- Llama weights carry no cryptography of their own; PQC is decided by the TLS terminator in front of the model server and the download client.
- Meta publishes no weight signatures [UNVERIFIED]; signing tools such as OpenSSF `model-signing` are classical today [UNVERIFIED]. SHA-256 digests resist quantum attack.

## Actions

1. Put the model server behind a PQ-capable TLS terminator (OpenSSL 3.5+ or Go 1.24+ proxy, or a cloud load balancer whose documented policy offers hybrid ML-KEM; see the cloud-platforms skills).
2. Test it: `openssl s_client -connect <your-endpoint>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
3. Mirror weights once to an internal encrypted store, pinned to a commit with recorded SHA-256 digests; never re-download at container start.
4. Keep Hugging Face tokens in a secrets manager and scope them read-only.

## Verification gaps

- No Meta statement on weight signing, download-path TLS, or PQ plans found as of 2026-12-05.

## Sources

- https://huggingface.co/meta-llama/Llama-4-Scout-17B-16E-Instruct (cited in SKILL.md; not re-fetched)
- https://huggingface.co/meta-llama/Llama-4-Maverick-17B-128E-Instruct (cited in SKILL.md; not re-fetched)
- https://ai.meta.com/blog/llama-4-multimodal-intelligence/ (cited in SKILL.md; not re-fetched)
