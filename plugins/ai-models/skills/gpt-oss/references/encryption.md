# gpt-oss Encryption and Post-Quantum Status

> Baseline from OpenAI documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. gpt-oss is open-weight: you own storage and transport unless a managed host serves it; managed routes (Bedrock, Vertex AI, Microsoft Foundry) follow that provider's controls (see `amazon-nova`, `gemini` and the cloud-platforms `aws`/`gcp`/`azure` skills).

## Storage encryption

- Weights: Apache 2.0, safetensors (BF16 plus U8 tensors), MoE weights in MXFP4; gpt-oss-120b fits one 80 GB GPU. Checkpoints carry no encryption of their own.
- Encrypt the weight store (volume encryption or KMS-backed object storage) and every cache the serving stack writes (Hugging Face cache, Ollama model dir, vLLM compile caches).
- Prompts, outputs and logs live wherever your serving stack writes them; apply the same at-rest controls to inference logs and KV-cache offload storage.
- Integrity: the official model card (`huggingface.co/openai/gpt-oss-120b`) gives no checksum, signature or verification step. Download only from `huggingface.co/openai` or `github.com/openai/gpt-oss`, pin the revision and record SHA-256 digests.

## Transport encryption

- Downloads: `huggingface-cli download openai/gpt-oss-120b --include "original/*" --local-dir gpt-oss-120b/` runs over Hugging Face's HTTPS endpoint; its PQ status is not documented by OpenAI [UNVERIFIED].
- Serving (vLLM, Ollama, TGI, `gpt_oss` reference server): your TLS terminator decides protocol and groups; keep the inference port private.
- Avoid passing `HF_TOKEN` on the command line (the card's Docker example does); use a secret store.
- The card's vLLM install pulls pre-release wheels and a PyTorch nightly index and `pip install gpt-oss` is unpinned: pin versions and hashes for production.

## Post-quantum status

- The weights have no PQC properties; self-hosted gpt-oss is PQ only if your terminator is (OpenSSL 3.5+ defaults include X25519MLKEM768; Go 1.24+ with go.mod `go 1.24`+).
- Managed gpt-oss inherits the host endpoint; take its PQ status from the `amazon-nova` (Bedrock) or `gemini` (googleapis.com) skill.
- SHA-256 digests resist quantum attack; publisher signatures (e.g. OpenSSF `model-signing` [UNVERIFIED]) are classical today.

## Actions

1. Put vLLM/Ollama/TGI behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator; never expose the model-server port.
2. Pin weights by revision and SHA-256 digest; verify before load.
3. Encrypt weight stores, caches and inference logs with KMS-backed keys.
4. Pin `gpt-oss`, vLLM and PyTorch package versions; keep tokens out of argv.
5. Test any managed or proxied endpoint: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).

## Verification gaps

- No OpenAI checksum manifest or signature for gpt-oss weights found as of 2026-12-05.
- github.com/openai/gpt-oss not fetched this round.

## Sources

- https://huggingface.co/openai/gpt-oss-120b (fetched 2026-12-05)
- https://openai.com/index/introducing-gpt-oss/ (cited in SKILL.md; not re-fetched)
- https://openai.com/index/gpt-oss-model-card/ (cited in SKILL.md; not re-fetched)
