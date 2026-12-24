# Nemotron Encryption and Post-Quantum Status

> Baseline from NVIDIA documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the NIM release and serving stack in use.

## Storage encryption

- Open weights (`huggingface.co/nvidia`) and NIM's model cache hold no customer data by themselves; storage encryption is your volume/object-store encryption.
- NIM model cache: `NIM_CACHE_PATH` (default `/opt/nim/.cache`). The NIM docs do not mention cache encryption: put it on an encrypted volume, especially when shared over NFS/CIFS.
- Hosted endpoints on build.nvidia.com: data retention and encryption at rest not reviewed in this baseline.

## Transport encryption

- NIM inbound API TLS is **off by default**: `NIM_SSL_MODE` = `DISABLED` (default) | `TLS` | `MTLS`. `TLS` needs `NIM_SSL_KEY_PATH` and `NIM_SSL_CERTS_PATH`; `MTLS` also needs `NIM_SSL_CA_CERTS_PATH`. TLS versions and ciphers are not stated.
- NIM outbound (model downloads): trust store from `SSL_CERT_FILE` (default `/etc/ssl/certs/ca-certificates.crt`) and `REQUESTS_CA_BUNDLE`; setting either replaces the default store, so use a combined bundle behind a corporate proxy.
- vLLM/TensorRT-LLM serving outside NIM: your TLS terminator decides.

## Post-quantum status

- NVIDIA's NIM pages make no PQC statement [UNVERIFIED]; PQC is decided by the TLS stack you enable or the proxy in front.
- Integrity: NIM verifies download checksums automatically, and NVIDIA signs NGC-published models with OpenSSF Model Signing (Sigstore-format `result.sigstore`, verified manually with `model_signing verify certificate` against NVIDIA's public certificate). Those signatures are classical today [UNVERIFIED PQ roadmap]; checksums resist quantum attack.

## Actions

1. Never run NIM with the default `NIM_SSL_MODE=DISABLED` on a reachable network; set `TLS`/`MTLS` or terminate TLS in a proxy.
2. For PQ, terminate at an OpenSSL 3.5+ or Go 1.24+ proxy, or a cloud load balancer whose documented policy offers hybrid ML-KEM (see the cloud-platforms skills); test with `openssl s_client -connect <your-endpoint>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group`.
3. Verify NGC model signatures with `model_signing` before promotion; pin the Hugging Face revision or NIM image digest.
4. Put `NIM_CACHE_PATH` on an encrypted volume.

## Verification gaps

- NIM TLS versions/ciphers, cache encryption, build.nvidia.com retention and container-image signing not stated on the pages read as of 2026-12-05.

## Sources

- https://docs.nvidia.com/nim/large-language-models/latest/reference/environment-variables.html (fetched 2026-12-05)
- https://docs.nvidia.com/nim/large-language-models/reference/model-signature-verification (fetched 2026-12-05)
- https://huggingface.co/nvidia/NVIDIA-Nemotron-3-Nano-30B-A3B-NVFP4 (cited in SKILL.md; not re-fetched)
