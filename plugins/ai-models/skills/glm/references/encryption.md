# GLM Encryption and Post-Quantum Status

> Baseline from Z.ai documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the route and account in use. Marketplace routes (Alibaba Cloud Model Studio, OpenRouter and others) follow that host's controls, not Z.ai's.

## Storage encryption

- Z.ai API (DPA §4(b) in the privacy policy): inputs and outputs are "processed in real-time" and "not saved on our servers". Other customer data may be stored temporarily to provide the API or meet legal duties and is deleted after the terms end.
- Consumer (chat) accounts keep personal data, including input, for as long as the account exists; deleted conversations are removed from the back end.
- Location: services are generally provided, and customer data generally processed, in Singapore; transfers abroad use unspecified "legally recognized transfer mechanisms".
- At-rest algorithm, key hierarchy, CMEK/BYOK and a formal zero-data-retention program: not stated. The policy says only "commercially reasonable technical, administrative, and physical security measures".
- Open weights (GLM-5.3-Flash on `huggingface.co/zai-org`): MIT license, safetensors, BF16/F8_E4M3 tensors, about 320B total parameters. Checkpoints carry no encryption; encrypt the weight store and model caches yourself (volume or KMS-backed object storage).
- Integrity: the model card publishes no checksum, signature or verification step. Pin the revision and record SHA-256 digests at download.

## Transport encryption

- Z.ai API: HTTPS endpoint; TLS versions, cipher policy and key-exchange groups are not stated in the docs read.
- Self-hosted GLM: your serving stack (vLLM, SGLang, a proxy) decides TLS; keep the inference port private and terminate TLS at a hardened proxy.
- Client TLS comes from the SDK runtime: Python's linked OpenSSL, Node's bundled OpenSSL, Go's crypto/tls.

## Post-quantum status

- No Z.ai statement on hybrid ML-KEM for its API [UNVERIFIED]; test the host you call.
- Self-hosted GLM is PQ only if your terminator is (OpenSSL 3.5+ defaults include X25519MLKEM768; Go 1.24+ with go.mod `go 1.24`+). For cloud load balancer PQ policies see the cloud-platforms `aws`, `azure` and `gcp` skills.
- SHA-256 digests resist quantum attack; any future publisher signature should be checked for algorithm.

## Actions

1. Test the endpoint in use: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Put self-hosted GLM behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator, never an exposed model-server port.
3. Pin weights by Hugging Face revision and SHA-256 digest; verify before every load.
4. Encrypt weight stores and caches with KMS-backed keys.
5. For regulated data, get the retention and storage terms in writing from Z.ai (or the marketplace host) before sending prompts.

## Verification gaps

- Z.ai docs state no TLS version, at-rest algorithm, CMEK or PQ position as of 2026-12-05.
- bigmodel.cn (mainland platform) terms not fetched; they may differ from Z.ai's Singapore terms.

## Sources

- https://docs.z.ai/legal-agreement/privacy-policy (fetched 2026-12-05)
- https://huggingface.co/zai-org/GLM-5.3-Flash (fetched 2026-12-05)
- https://docs.z.ai/guides/develop/http/introduction (located via search 2026-12-05, not fetched)
- https://docs.z.ai/legal-agreement/terms-of-use (located via search 2026-12-05, not fetched)
