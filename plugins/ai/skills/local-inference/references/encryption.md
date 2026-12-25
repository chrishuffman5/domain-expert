# Local Inference Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

None of the three documents encryption at rest. Use operating system disk encryption on every volume below.

> Source: https://github.com/ollama/ollama/blob/main/docs/faq.mdx

- **Ollama** keeps models in `~/.ollama/models` (Windows: `C:\Users\<user>\.ollama\models`; Linux service: `/usr/share/ollama/.ollama/models`), the private key `id_ed25519` in `~/.ollama`, and logs.
- The MLX backend also writes conversation KV cache to disk: up to 10% of the disk, kept 24 hours. `OLLAMA_KV_CACHE_DISK_SIZE=0` turns it off.

> Source: https://github.com/ollama/ollama/blob/main/envconfig/config.go

- `OLLAMA_DEBUG_LOG_REQUESTS` writes request bodies, including prompts, to a temp directory.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

- **llama.cpp** `--cache-disk`, `--slot-save-path`, `--log-prompts-dir` and `--log-file` can store prompts. The documentation says anyone who can read the cache directory can read the prompts.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md

- **vLLM** caches in `~/.cache/vllm` have no integrity check and depend on file permissions. Optional KV offload to disk writes conversation state. Models sit in the Hugging Face cache.

## Transport encryption

| Channel | Default | Option |
|---|---|---|
| Ollama API | Plain HTTP | None found in the server source; terminate TLS in a proxy |
| Ollama model pulls | HTTPS | - |
| vLLM API | Plain HTTP | `--ssl-keyfile` with `--ssl-certfile` |
| vLLM inter-node, gRPC | Unencrypted | IPsec or an mTLS sidecar |
| llama-server API | Plain HTTP | `--ssl-key-file` with `--ssl-cert-file` |
| llama.cpp RPC | Plain TCP | None; do not expose |

> Source: https://github.com/ollama/ollama/blob/main/server/routes.go

- The Ollama row is a finding from the source, not a vendor statement. The client side accepts `https://` in `OLLAMA_HOST`, so the CLI can reach a TLS proxy.

> Source: https://github.com/vllm-project/vllm/blob/main/vllm/entrypoints/common/cli_args.py

- vLLM does not ask for client certificates by default (`--ssl-cert-reqs` is `CERT_NONE`). `--ssl-ca-certs` alone does not enable mTLS. `--ssl-ciphers` affects TLS 1.2 and earlier only. `--enable-ssl-refresh` reloads renewed certificates.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/CMakeLists.txt

- llama.cpp builds with OpenSSL by default (`LLAMA_OPENSSL=ON`), but a packaged build may differ. Look for "running with SSL" at startup. No client-certificate option is listed.

## Post-quantum status

No PQC statement was found from any of the three projects. What follows is inference from their TLS libraries.

> Source: https://openssl-library.org/news/openssl-3.5-notes/

- OpenSSL 3.5.0 added ML-KEM, ML-DSA and SLH-DSA, and prefers hybrid key exchange by default (X25519MLKEM768). vLLM, through Python, and llama-server get this only when linked with 3.5 or later.

> Source: https://go.dev/doc/go1.24

- Go enables X25519MLKEM768 by default since 1.24.

> Source: https://github.com/ollama/ollama/blob/main/go.mod

- Ollama is built with Go 1.26, so its **outbound** connections should offer hybrid key exchange. Its server has no TLS, so inbound depends on the proxy.
- Certificates stay classical unless you issue post-quantum ones. Hybrid key exchange protects confidentiality, not authentication.

## Actions

1. Bind to loopback and terminate TLS and authentication in a reverse proxy.
2. Encrypt the disks that hold models, caches and logs, and restrict them to the service account.
3. Keep prompt logging and disk caches off unless needed.
4. Put multi-node vLLM on an isolated network with IPsec or mTLS.
5. Build the proxy with OpenSSL 3.5 or later, or Go 1.24 or later, then verify the negotiated group on the live endpoint.

## Verification gaps

- Minimum and default TLS versions for vLLM and llama-server: not stated.
- OpenSSL version inside the official vLLM and llama.cpp images: not stated.
- Encryption at rest: no statement from any of the three.

## Sources

- https://github.com/ollama/ollama/blob/main/docs/faq.mdx
- https://github.com/ollama/ollama/blob/main/envconfig/config.go
- https://github.com/ollama/ollama/blob/main/server/routes.go
- https://github.com/ollama/ollama/blob/main/go.mod
- https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md
- https://github.com/vllm-project/vllm/blob/main/vllm/entrypoints/common/cli_args.py
- https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/tools/rpc/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/CMakeLists.txt
- https://go.dev/doc/go1.24
- https://openssl-library.org/news/openssl-3.5-notes/

Fetched: 2026-12-24
