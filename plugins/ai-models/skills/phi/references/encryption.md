# Phi Encryption and Post-Quantum Status

> Baseline from Microsoft documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Phi is open-weight (MIT): you own storage and transport unless you use a Microsoft Foundry endpoint.

## Storage encryption

- Checkpoints (`huggingface.co/microsoft`) carry no encryption of their own. Encrypt the weight store (volume encryption, or object storage with KMS keys) and serving caches.
- Foundry serverless API (standard) deployments from the model catalog: "Models are stateless, and they don't store any prompts or outputs"; prompts and outputs are not used for training and not shared with the model provider; processed within the deployment geography.
- Foundry managed compute: weights are deployed to dedicated VMs that you manage; Azure data, privacy and security commitments apply.
- Fine-tuned serverless models: Microsoft AES-256 at rest by default, optional customer-managed key (double encryption); fine-tuned models cannot be downloaded.
- For "Foundry Models sold by Azure", stored data (files, stored completions, batch, Responses) is AES-256 at rest with optional CMK; abuse-monitoring data is stored in the resource's geography. Whether a given Phi SKU is "sold by Azure" was not confirmed on the catalog page [UNVERIFIED].

## Transport encryption

- Self-hosted serving (Ollama, vLLM, ONNX Runtime): your TLS terminator decides protocol and groups; keep the inference port private.
- Foundry endpoints: HTTPS; the Foundry data-privacy pages do not state TLS versions. Azure-wide TLS policy belongs to the `azure` skill (cloud-platforms).
- Windows clients use SChannel: hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` exist on Windows 11 24H2 / Server 2025 and later but are off by default. Details: os plugin Windows skills.

## Post-quantum status

- Phi weights have no PQC; PQ lives in the serving TLS stack and in artifact integrity.
- No Foundry data-plane PQ statement found for Phi endpoints [UNVERIFIED]; test the endpoint.
- CNG ML-KEM/ML-DSA APIs are GA on Windows (KB5068861, 2025-11-11); SChannel hybrid TLS still needs to be enabled.
- Weight signatures (e.g. OpenSSF `model-signing` [UNVERIFIED]) are classical today; SHA-256 digests resist quantum attack.

## Actions

1. Prefer serverless (standard) or managed-compute Foundry deployments for regulated data only after confirming the deployment type's data terms; add a CMK for fine-tuned models.
2. Put self-hosted Phi behind an OpenSSL 3.5+ or Go 1.24+ (go.mod `go 1.24`+) TLS terminator, or a PQ-capable Azure load balancer.
3. Pin weights by Hugging Face revision and SHA-256 digest; verify before load; encrypt weight stores.
4. Test any endpoint: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
5. On Windows clients that must negotiate PQ, enable the SChannel hybrid groups explicitly.

## Verification gaps

- TLS versions and PQ groups for Foundry inference endpoints not stated on the data-privacy pages (2026-12-05).
- Phi not visible in the "Foundry Models sold by Azure" list read on 2026-12-05 (page partly truncated).
- No Microsoft-published checksum or signature manifest for Phi weights beyond Hugging Face file hashes.

## Sources

- https://learn.microsoft.com/en-us/azure/foundry-classic/how-to/concept-data-privacy (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/foundry/responsible-ai/openai/data-privacy (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure (fetched 2026-12-05; Phi not found in text read)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified in an earlier round 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified in an earlier round 2026-12-05)
- https://huggingface.co/microsoft/phi-4 (cited in SKILL.md; not re-fetched)
