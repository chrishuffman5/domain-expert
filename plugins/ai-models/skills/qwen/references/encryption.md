# Qwen Encryption and Post-Quantum Status

> Baseline from Alibaba Cloud documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: regions and endpoints differ, verify the one you use.

## Storage encryption

- Hosted Model Studio (`qwen3.8-max`, `qwen3.8-flash`): the privacy notice says Model Studio "stores data generated from model and application calls" in line with applicable law, with no retention period stated (see the Service Agreement), and that Alibaba Cloud "will never use your data for model training". Model Studio states a SOC 2 audit.
- At-rest algorithm, key hierarchy and customer-managed keys for Model Studio are not stated on the pages read.
- Open checkpoint `Qwen/Qwen3.8-27B` (Apache-2.0): no encryption of its own; encrypt the weight store and serving caches yourself.

## Transport encryption

- The privacy notice says data transmitted "during application building and model training is encrypted with AES-256"; it does not name TLS versions.
- Optional encrypted inference (DashScope endpoints only, e.g. `dashscope.aliyuncs.com`): the SDK (`enable_encryption=True` in Python, `.enableEncrypt(true)` in Java) wraps the request `input` and response `output` in AES-GCM (128/192/256-bit key, 12-byte IV) with the AES key RSA-encrypted (PKCS#1 v1.5 in the example) and sent in `X-DashScope-EncryptionKey`. OpenAI-compatible endpoints (Chat Completions, Responses) do not support it. Data is decrypted for inference.
- Self-hosted 27B (vLLM, SGLang, Ollama): your TLS terminator decides protocol and groups.

## Post-quantum status

- No PQC or TLS-group statement for Model Studio endpoints as of 2026-12-05; test each regional endpoint.
- The encrypted-inference layer is RSA + AES-GCM: AES-256 resists quantum attack, but the RSA key wrap does not, so it adds no PQ protection beyond TLS.
- Self-hosted Qwen is PQ only if your terminator is (OpenSSL 3.5+ default includes X25519MLKEM768; Go 1.24+ with go.mod `go 1.24`+).

## Actions

1. Test each regional endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. For sensitive prompts on hosted Qwen, use a DashScope endpoint with encrypted inference and confirm retention terms in the Service Agreement for your region.
3. For regulated data, self-host the 27B checkpoint behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator and keep the inference port private.
4. Pin `Qwen/Qwen3.8-27B` by Hugging Face revision and SHA-256 digest; encrypt the weight store.

## Verification gaps

- Model Studio retention period, at-rest algorithm, CMK/BYOK support, TLS versions and per-region differences not stated on the pages read (2026-12-05).
- No Qwen weight signature or checksum manifest found beyond Hugging Face file hashes.

## Sources

- https://help.aliyun.com/en/model-studio/privacy-notice (fetched 2026-12-05)
- https://help.aliyun.com/en/model-studio/encrypted-access-to-model-inference (fetched 2026-12-05)
- https://www.alibabacloud.com/help/en/model-studio/faq-about-alibaba-cloud-model-studio (located via search 2026-12-05, not fetched)
- https://huggingface.co/Qwen/Qwen3.8-27B (cited in SKILL.md; not re-fetched)
