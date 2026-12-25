# Exposure, Hardening and Model Provenance

## Ollama
> Source: https://github.com/ollama/ollama/blob/main/docs/api/authentication.mdx

- The local API needs no authentication. API keys apply only to ollama.com. Authentication must come from a proxy.
- The source defines `OLLAMA_AUTH`, but no user documentation covers it. Do not rely on it.

> Source: https://github.com/ollama/ollama/blob/main/server/routes.go

- The Host-header allowlist, which stops DNS rebinding from a browser, applies only to a loopback bind.

> Source: https://github.com/ollama/ollama/blob/main/docs/faq.mdx

- A proxy to a loopback Ollama must send `Host: localhost:11434`. That satisfies the allowlist for everyone, so the proxy has to check hostname and identity itself.
- Add single origins with `OLLAMA_ORIGINS`. Do not use `chrome-extension://*`, which trusts every extension.
- `OLLAMA_NO_CLOUD=1`, or `"disable_ollama_cloud": true` in `~/.ollama/server.json`, keeps everything local. The log then shows `Ollama cloud disabled: true`.

> Source: https://github.com/ollama/ollama/blob/main/SECURITY.md

- Update regularly and monitor hosted instances. The vendor's GitHub advisory page listed nothing when checked; that is not evidence of no vulnerabilities.

## vLLM
> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md

`--api-key` covers `/v1`, `/v2`, `/inference` and `/cohere`. Open even with a key:

- Inference: `/invocations`, `/pooling`, `/classify`, `/score`, `/rerank`, `/generative_scoring`
- Information: `/metrics`, `/tokenize`, `/detokenize`, `/health`, `/version`, `/load`
- `/adapters` when dynamic LoRA is on (main)

> Source: https://github.com/vllm-project/vllm/blob/v0.35.0/docs/usage/security.md

- Release 0.35.0 also leaves control endpoints open: `/pause`, `/resume`, `/is_paused`, `/abort_requests`, `/scale_elastic_ep`, `/update_weights`, `/init_weight_transfer_engine`, `/get_world_size`, `/checkpoint/*`. In 0.36.0, `/pause`, `/resume`, `/update_weights` and the other weight-transfer endpoints exist only with `VLLM_SERVER_DEV_MODE=1`; `/scale_elastic_ep`, `/checkpoint/*`, `/fault_tolerance/*` and, with `--tokens-only`, `/abort_requests` stay open without a key. See https://github.com/vllm-project/vllm/blob/v0.36.0/docs/usage/security.md.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md

- Allowlist paths at the proxy. A denylist misses endpoints added later.
- Never set `VLLM_SERVER_DEV_MODE=1` or enable profiler endpoints in production. Development mode exposes `/collective_rpc`, which runs arbitrary RPC.
- Inter-node traffic (torch.distributed, KV transfer, data parallel) is insecure and unencrypted, and may listen on all interfaces. Use an isolated network and open only the API port. `--grpc-port` has neither authentication nor encryption.
- Server-side request forgery through image or audio URLs: set `--allowed-media-domains` and `VLLM_MEDIA_URL_ALLOW_REDIRECTS=0`.
- Lower `VLLM_MAX_N_SEQUENCES` (default 16384) to about 64 to 128 for public use. Do not set media limits to 0, which disables them.
- There is no tenant isolation. Run one instance per tenant, or have the gateway set a random `cache_salt` per tenant against prefix-cache timing leaks (CVE-2025-46570).
- A Ray cluster is one trust domain, and environment variables, including `HF_TOKEN`, spread to its workers. List exceptions in `~/.config/vllm/ray_non_carry_over_env_vars.json`.
- `--tool-server`'s demo code interpreter has no network isolation. Do not use it as a sandbox.

## llama.cpp
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

- Use `--api-key-file` or `LLAMA_API_KEY` rather than `--api-key` on the command line. `/health` stays public.
- `--cors-origins` defaults to `*` with credentials allowed, so any website a user visits can call the server. Name the origins.
- `--tools` includes shell execution and file writes. `--agent`, `--mcp-servers-config`, `--ui-mcp-proxy` and `--allow-unauthenticated-tools` belong in the same class: trusted machine only.
- Use `--no-slots`, and leave `--props`, `--media-path` and `--media-allow-private-urls` off.
- A router bound to `0.0.0.0` lets remote clients list and load your other cached models. Its Unix socket, `~/.llama/service.sock`, gives full access with no key.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/rpc/README.md

- The RPC server is "fragile and insecure". Never run it on an open network.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/SECURITY.md

- The project advises against exposing the RPC backend and parts of llama-server to untrusted networks, and tells you to encrypt traffic and verify artifact hashes.

## Untrusted models
> Source: https://huggingface.co/docs/hub/en/security-pickle

- Loading a pickle checkpoint (`.bin`) can run arbitrary code. Hugging Face scans for suspicious imports but says this is not foolproof. Prefer safetensors. A signed commit proves origin, not safety.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/SECURITY.md

- GGUF is not automatically safe. Run models from unknown sources in an isolated environment and compare hashes with a known-good value.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/models/supported_models.md

- `--trust-remote-code` runs code from the model repository. Review it, then pin `--revision` and `--code-revision` together.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md

- LoRA adapters and `~/.cache/vllm` are trusted input with no integrity check. Keep them writable only by the service account.

> Source: https://github.com/ollama/ollama/blob/main/server/images.go

- Ollama checks each pulled blob against its digest. That catches corruption, not a malicious publisher.

> Source: https://github.com/ollama/ollama/blob/main/docs/modelfile.mdx

- System prompt, template and messages travel with an Ollama model. Read `ollama show --modelfile NAME` before trusting a community model.

## Advisories worth a version check
> Source: https://github.com/vllm-project/vllm/security/advisories/GHSA-3c86-2m5g-59q7

- vLLM before 0.28.0: a malicious model could run code even with `trust_remote_code=False` (CVE-2026-90553).

> Source: https://github.com/vllm-project/vllm/releases/tag/v0.35.0

- vLLM 0.35.0 fixes an authentication bypass with `--root-path` and an integer overflow that could disclose data between users. Treat 0.35.0 as the minimum for shared servers.

> Source: https://github.com/ggml-org/llama.cpp/security/advisories/GHSA-j8rj-fmpv-wcxw

- llama.cpp RPC: unauthenticated remote code execution, CVSS 9.8 (CVE-2026-34159), through build b7991. The advisory lists no patched version.

> Source: https://github.com/ggml-org/llama.cpp/security/advisories

- Several High advisories concern memory corruption from crafted GGUF files. Keep builds current.

## Before you open it

1. Run `scripts/check_local_inference.py` on the server.
2. From another machine and without a key, request `/v1/models`, plus `/invocations` for vLLM and `/slots` for llama-server. Each must be refused or unreachable.
3. Confirm no other listener belongs to the server process.
4. Confirm logs do not hold prompts you may not store.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md

## Sources

- https://github.com/ollama/ollama/blob/main/docs/api/authentication.mdx
- https://github.com/ollama/ollama/blob/main/docs/faq.mdx
- https://github.com/ollama/ollama/blob/main/docs/modelfile.mdx
- https://github.com/ollama/ollama/blob/main/server/routes.go
- https://github.com/ollama/ollama/blob/main/server/images.go
- https://github.com/ollama/ollama/blob/main/envconfig/config.go
- https://github.com/ollama/ollama/blob/main/SECURITY.md
- https://github.com/ollama/ollama/security/advisories
- https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md
- https://github.com/vllm-project/vllm/blob/v0.35.0/docs/usage/security.md
- https://github.com/vllm-project/vllm/blob/main/docs/models/supported_models.md
- https://github.com/vllm-project/vllm/releases/tag/v0.35.0
- https://github.com/vllm-project/vllm/security/advisories/GHSA-3c86-2m5g-59q7
- https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/tools/rpc/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/SECURITY.md
- https://github.com/ggml-org/llama.cpp/security/advisories
- https://github.com/ggml-org/llama.cpp/security/advisories/GHSA-j8rj-fmpv-wcxw
- https://huggingface.co/docs/hub/en/security-pickle

Fetched: 2026-12-24
