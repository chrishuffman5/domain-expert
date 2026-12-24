---
name: local-inference
description: "Running LLMs on your own hardware with Ollama, vLLM or llama.cpp: choosing a server, VRAM sizing (including 24 GB laptop GPUs), context length, KV cache, keep_alive, concurrency, GPU offload, GGUF quantization, OpenAI and Anthropic compatible endpoints, Windows and PowerShell use, safe exposure, metrics, OOM and CPU fallback. WHEN: \"ollama serve\", \"ollama ps\", \"Modelfile\", \"OLLAMA_HOST\", \"num_ctx\", \"vllm serve\", \"--gpu-memory-utilization\", \"--tool-call-parser\", \"llama-server\", \"-ngl\", \"GGUF\", \"will this model fit in VRAM\", \"self-host an LLM\", \"model running on CPU\". Do NOT use for hosted model APIs (inference-providers), choosing a model (model-selection), facts about one model (ai-models plugin), training or adapter export (fine-tuning), isolating agents (sandboxing), general Docker or Kubernetes work (containers plugin), or prompt-injection threat modeling (ai-security)."
license: MIT
---

# Local Inference (Ollama, vLLM, llama.cpp)

This skill owns running an inference server you control: serving, configuration, sizing, exposure and troubleshooting. Versions seen on 2026-12-24: Ollama 0.40.25, vLLM 0.35.0, llama.cpp v1.2.0 (builds near b13700). All three change defaults often, so check the installed version before quoting one.

Statements marked **(estimate)** are arithmetic or judgment, not vendor figures.

## Routing

| Request | Load |
|---|---|
| "Will it fit?", 24 GB budgets, quant choice, KV cache cost | `references/vram-sizing.md` |
| Ollama Modelfile, API, env vars, Windows, Docker, GPU selection | `references/ollama.md` |
| vLLM args, tool calling, structured output, LoRA, multi-GPU, metrics | `references/vllm.md` |
| llama-server flags, endpoints, offload, GGUF conversion | `references/llama-cpp.md` |
| Opening a server to a LAN or the internet, untrusted models, advisories | `references/exposure-hardening.md` |
| Data on disk, TLS, post-quantum status | `references/encryption.md` |
| Something broke after an upgrade | `references/versions/ollama-0.40.md`, `references/versions/vllm-0.35.md` |

## Choose the server

No vendor publishes a head-to-head rule. This table is a judgment drawn from what each one documents **(estimate)**.

| Situation | Use | Deciding fact |
|---|---|---|
| Windows or Mac desktop, one user, several models | Ollama | Native app and background service; loads and unloads models on demand |
| Model slightly too big for VRAM, or you need exact placement | llama.cpp | Per-layer and MoE-expert CPU offload, per-cache KV types |
| Many concurrent users on Linux GPUs | vLLM | Tensor, pipeline and data parallelism, high default concurrency |
| Native Windows, no WSL | Ollama or llama.cpp | vLLM supports Linux only; on Windows it needs WSL |
| Weights are GGUF | Ollama or llama.cpp | vLLM calls its GGUF support "highly experimental and under-optimized" |
| Weights are safetensors with AWQ, GPTQ or FP8 | vLLM | Loads these formats directly |

Ollama runs llama.cpp underneath, so switching between them for the same GGUF is mainly a trade of convenience for control.

## Defaults that catch people out

| | Ollama | vLLM | llama-server |
|---|---|---|---|
| Listens on | `127.0.0.1:11434` | **all interfaces**, port 8000 | `127.0.0.1:9931` |
| Authentication | none, and no documented local key | none until `--api-key` | none until `--api-key` |
| Context | tiered by VRAM: 4k, 32k, 256k | from the model | from the model |
| Requests in parallel | 1 by default | batched, `--max-num-seqs` | `-np` auto |
| Idle behaviour | unloads after 5 minutes | stays loaded | stays loaded |
| Metrics | per-response fields, `ollama ps` | `/metrics` on | `/metrics` only with `--metrics` |

- llama-server's port is 9931, not 8080. Official Docker examples pass `--port 8080` explicitly. Set the port yourself in anything scripted.
- Always pass `--host 127.0.0.1` to vLLM unless a proxy on another machine must reach it.

## Size it before you download

Work the budget in this order:

1. **Weights** in GB are about `parameters in billions x bits per weight / 8`.
2. **KV cache** grows linearly with `context x parallel requests`. Ollama's example: 2K context with 4 parallel requests allocates 8K.
3. **Margin**: keep at least 1 GiB free (llama.cpp's own `--fit` default) and more when the GPU also drives a display.

Weights only, in GiB **(estimate from llama.cpp's measured bits per weight)**:

| Parameters | Q4_K_M | Q5_K_M | Q6_K | Q8_0 | 16-bit |
|---|---|---|---|---|---|
| 8B | 4.6 | 5.3 | 6.1 | 7.9 | 14.9 |
| 14B | 8.0 | 9.3 | 10.7 | 13.9 | 26.1 |
| 24B | 13.7 | 15.9 | 18.3 | 23.7 | 44.7 |
| 32B | 18.2 | 21.2 | 24.4 | 31.7 | 59.6 |
| 70B | 39.8 | 46.4 | 53.5 | 69.3 | 130.4 |

For a 24 GB GPU **(estimate)**:

- 8B to 14B: use Q6_K or Q8_0 and spend the rest on long context.
- 24B: Q4_K_M or Q5_K_M with a moderate context.
- 32B: Q4_K_M only, one request at a time, quantized KV cache, and test 32k context before relying on it.
- 70B: does not fit at Q4_K_M. Expect heavy CPU offload.
- vLLM with 16-bit weights: about 8B is comfortable and 14B does not fit. Use a pre-quantized checkpoint.

Check the actual part. On NVIDIA's comparison page, the RTX 5090 Laptop GPU is the only RTX 40 or 50 laptop GPU with 24 GB; the RTX 4090 **Laptop** has 16 GB, unlike the desktop card.

Then measure. `ollama ps`, the llama-server startup log and vLLM's `GPU KV cache size` line are the truth; the table is only a filter. KV cost per token differs by model, so `references/vram-sizing.md` shows how to measure it.

## Ollama on Windows with PowerShell 7

Requires Windows 10 22H2 or later, and NVIDIA driver 551.61 or later. Get the installer from Ollama's Windows documentation.

The tray app reads **user environment variables at start**. Setting `$env:` in a terminal does not change an app that is already running.

```powershell
# Conservative profile for one user on a 24 GB GPU
$settings = @{
    OLLAMA_HOST              = '127.0.0.1:11434'
    OLLAMA_CONTEXT_LENGTH    = '32768'
    OLLAMA_NUM_PARALLEL      = '1'
    OLLAMA_MAX_LOADED_MODELS = '1'
    OLLAMA_FLASH_ATTENTION   = '1'      # usually automatic; a quantized KV cache needs it on
    OLLAMA_KV_CACHE_TYPE     = 'q8_0'   # about half the memory of f16
    OLLAMA_NO_CLOUD          = '1'      # local models only
}
foreach ($name in $settings.Keys) {
    [Environment]::SetEnvironmentVariable($name, $settings[$name], 'User')
}
# Now quit Ollama from the tray and start it again from the Start menu.
```

Confirm the model is really on the GPU, and measure speed:

```powershell
$body = @{
    model   = 'llama3.2'
    prompt  = 'Explain KV cache in two sentences.'
    stream  = $false
    options = @{ num_ctx = 32768 }
} | ConvertTo-Json -Depth 5

$r = Invoke-RestMethod -Method Post -Uri 'http://localhost:11434/api/generate' `
    -ContentType 'application/json' -Body $body
'{0:N1} tokens/s' -f ($r.eval_count / $r.eval_duration * 1e9)   # durations are nanoseconds

ollama ps      # PROCESSOR should read 100% GPU; CONTEXT shows the real allocation
nvidia-smi

Get-Content "$env:LOCALAPPDATA\Ollama\server.log" -Tail 50 -Wait
```

Free VRAM before starting a game, another server or a second model: `ollama stop llama3.2`.

## Context length in Ollama

- Below 24 GiB of VRAM the default is 4k, from 24 to 48 GiB it is 32k, above that 256k. The code uses 23 and 47 GiB as cutoffs, so a 24 GB card gets 32k.
- That tier follows the **card, not the model**. A large model that loads fine at 4k can spill to CPU at the 32k default. Set the context explicitly.
- Coding agents need at least 64000 tokens according to Ollama. On 24 GB, choose a smaller model rather than accept a spill.
- The OpenAI-compatible API **cannot set context**. Bake it into a model:

```powershell
@'
FROM llama3.2
PARAMETER num_ctx 65536
'@ | Set-Content -Path .\Modelfile -Encoding utf8
ollama create llama3.2-64k -f Modelfile
```

- The Modelfile page says `num_ctx` defaults to 2048 and the FAQ says 4096. Both conflict with the server code; trust `ollama ps`.

## Connect clients

| Client type | Ollama | vLLM | llama-server |
|---|---|---|---|
| OpenAI SDK base URL | `http://localhost:11434/v1` | `http://localhost:8000/v1` | `http://localhost:9931/v1` |
| Anthropic SDK base URL | `http://localhost:11434` | not covered here | `http://localhost:9931` |

- OpenAI SDKs insist on a key. Any placeholder works with Ollama, which ignores it.
- For Claude Code on Ollama, set `ANTHROPIC_BASE_URL=http://localhost:11434` and `ANTHROPIC_AUTH_TOKEN=ollama`.
- Ollama ignores or lacks some fields callers assume exist: `tool_choice`, `logit_bias`, `n` and `logprobs` on the OpenAI side; `tool_choice`, `cache_control`, batches, citations, PDF input and `count_tokens` on the Anthropic side. `budget_tokens` is accepted but not enforced.
- Ollama takes images as base64 only, never as a URL. Its `/v1/responses` is stateless, so `previous_response_id` does not work.
- If you need forced tool choice, use vLLM.

## Run llama-server

Install through winget, brew, conda-forge, a container image or a release build, following the project's `docs/install.md`.

```powershell
$env:LLAMA_API_KEY = Read-Host 'API key' -MaskInput   # keeps the key out of process arguments
llama-server -m C:\models\model-Q4_K_M.gguf `
    -c 32768 -np 1 -ctk q8_0 -ctv q8_0 `
    --host 127.0.0.1 --port 9931 `
    --no-slots --metrics --cors-origins http://localhost:3000
```

- Leave `-ngl` at `auto`. `--fit` is on by default and adjusts only arguments you did **not** set, so with `-c` fixed it can still reduce offload. If you fix both, it cannot save you from OOM.
- For a mixture-of-experts model that is too large, try `-ncmoe N` (experts of N layers on CPU) before lowering `-ngl`.
- `llama-server --list-devices` proves whether the build has a GPU backend at all.
- `llama serve` is a different path: it talks to a background router (`llama service status`), which `llama-server` never uses.
- Quantize from the original 16-bit weights. Avoid `--allow-requantize`; the tool warns of severe quality loss.

## Run vLLM

Linux with Python 3.11 to 3.14, or WSL on Windows.

```bash
read -rs VLLM_API_KEY && export VLLM_API_KEY
vllm serve Qwen/Qwen3-0.6B \
  --host 127.0.0.1 --port 8000 \
  --max-model-len 32768 --max-num-seqs 16
```

- On CUDA and ROCm, current docs give `--gpu-memory-utilization` a default of 1.0 and say no tuning is needed. "Default 0.9" is old advice. Set it below 1.0 only to leave room, for example on a GPU that also drives a display. Confirm on your version with `vllm serve --help`.
- `--max-model-len` is the first lever for startup OOM. A long native context can demand more KV cache than the whole card.
- Tool calling needs **both** `--enable-auto-tool-choice` and `--tool-call-parser <parser>`; the parser must match the model family.
- Structured output uses `structured_outputs` or `response_format`. The `guided_json` family was removed in 0.12.0.
- Sampling defaults come from the model's `generation_config.json`. Use `--generation-config vllm` for vLLM's own defaults.
- Usage statistics are sent by default. Set `VLLM_NO_USAGE_STATS=1` to opt out.
- In production, pin the container tag and the model `--revision`.

## Expose it safely

Treat every one of these as an unauthenticated service. Anyone who can reach the port can use your GPU and may read other users' data.

1. Keep the server on loopback or a private container network.
2. Put a reverse proxy in front with TLS, authentication, rate limits and a **path allowlist**, for example only `/v1/chat/completions` and `/v1/models`.
3. Firewall every other port. vLLM's inter-node channels are unencrypted and insecure by default.
4. Test from another machine without credentials before announcing it.

The traps:

- **vLLM's `--api-key` is not full protection.** It guards only `/v1`, `/v2`, `/inference` and `/cohere`. `/invocations` runs the same inference with no key, as do `/pooling`, `/classify`, `/score`, `/rerank` and others. In 0.35.0, `/pause`, `/abort_requests` and `/update_weights` are open too.
- **Ollama's Host-header check protects only loopback binds.** `OLLAMA_HOST=0.0.0.0:11434` turns it off. A tunnel with no login of its own publishes an open API.
- **llama-server allows any browser origin by default**, with credentials. Set `--cors-origins`. `/health` stays public, and `/slots` is on unless you pass `--no-slots`.
- Never enable llama-server's `--tools`, `--agent` or MCP options, the llama.cpp RPC backend, or `VLLM_SERVER_DEV_MODE=1` on a network you do not fully trust.
- With Docker, publish to loopback: `-p 127.0.0.1:11434:11434`. A bare `-p 11434:11434` normally opens every host interface.

Models are untrusted input as well. Prefer safetensors over pickle, pin revisions, leave `--trust-remote-code` off, and keep servers patched: both llama.cpp and vLLM have had memory-corruption or code-execution flaws triggered by malicious model files. Details in `references/exposure-hardening.md`.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Ollama is slow; `ollama ps` shows `48%/52% CPU/GPU` | Weights plus KV cache exceed free VRAM | Lower `num_ctx`, set `OLLAMA_NUM_PARALLEL=1`, use `q8_0` KV or a smaller quant, `ollama stop` other models |
| `100% CPU` with a working GPU | Driver, GPU discovery or `CUDA_VISIBLE_DEVICES=-1` | Check `nvidia-smi` and driver version, then restart with `OLLAMA_DEBUG=1` and read `server.log` |
| Changed `OLLAMA_*` on Windows, nothing happened | The tray app still has the old environment | Set user variables, quit from the tray, start again |
| Agent forgets instructions or tools | Context too small, and the OpenAI API cannot raise it | Create a model with `PARAMETER num_ctx`; check `CONTEXT` in `ollama ps` |
| First request after a pause is slow | Model unloaded after 5 minutes | Send `keep_alive` (`"1h"`, or `-1` to keep it) or set `OLLAMA_KEEP_ALIVE` |
| Setting `OLLAMA_KEEP_ALIVE` has no effect | The client sends its own `keep_alive`, which wins | Change the client |
| Ollama returns 503 | Queue passed `OLLAMA_MAX_QUEUE` (512) | Back off, or move to vLLM for real concurrency |
| `OLLAMA_KV_CACHE_TYPE` ignored | Flash attention is off or unsupported on this backend | Remove `OLLAMA_FLASH_ATTENTION=0`, or set it to `1` to force it |
| vLLM: KV cache needed "is larger than the available KV cache memory" | Native context too long for the card | Lower `--max-model-len`, or set it to `auto` (main docs) |
| vLLM: "No available memory for the cache blocks" | Weights fill the budget | Quantized checkpoint, more GPUs, or raise `--gpu-memory-utilization` if below 1.0 |
| vLLM logs `PreemptionMode.RECOMPUTE` | KV cache pressure under load | Lower `--max-num-seqs` or `--max-num-batched-tokens`, or add memory |
| vLLM returns 400 on a named or required tool | Parser flags missing | Add both tool-calling flags |
| Client gets connection refused on 8080 | llama-server listens on 9931 | Set `--port` explicitly |
| llama-server is slow and lists no GPU | CPU-only build | Install a CUDA, Vulkan, ROCm or Metal build |
| llama-server OOM although `--fit` is on | `-c` and `-ngl` were both set | Unset `-ngl`, or lower `-c` |
| Container uses the GPU, then falls back to CPU later | cgroup driver interaction | Set `"exec-opts": ["native.cgroupdriver=cgroupfs"]` in Docker's `daemon.json` |

## Watch it in production

- **Ollama**: no Prometheus endpoint is documented. Record `eval_count`, `eval_duration`, `load_duration` and `prompt_eval_duration` per response.
- **vLLM**: alert on `vllm:num_requests_waiting`, `vllm:kv_cache_usage_perc`, `vllm:num_preemptions` and `vllm:time_to_first_token_seconds`. `/health` shows only that processes are alive.
- **llama-server**: watch `llamacpp:requests_deferred` and `llamacpp:predicted_tokens_seconds`. `/slots?fail_on_no_slot=1` returns 503 when every slot is busy, if slots are enabled.
- `/metrics` has no authentication on vLLM. Keep it on the private side.

## Official Vendor Sources

Cite and fetch only these domains for local inference; anything else needs owner vetting.
- Vendor: Ollama; vLLM project; ggml-org (llama.cpp)
- Domains: `github.com/ollama`, `github.com/vllm-project`, `github.com/ggml-org`
- For their own products only: `www.nvidia.com`, `huggingface.co/docs`, `go.dev`, `openssl-library.org`
- Key pages: https://github.com/ollama/ollama/blob/main/docs/faq.mdx, https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md, https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

## Post-Quantum Cryptography (PQC)

As of 2026-12, none of the three projects makes a post-quantum statement.

- Ollama's server speaks plain HTTP only, so inbound protection is whatever your reverse proxy negotiates.
- vLLM and llama-server use the OpenSSL they are linked with. OpenSSL 3.5 and later prefers hybrid ML-KEM key exchange by default; older versions do not have it.
- Never claim a deployment is post-quantum protected without checking the negotiated group on the live endpoint.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/vram-sizing.md` -- weight and KV cache arithmetic, 24 GB scenarios, measuring cost per token. Read before recommending a model size or quant.
- `references/ollama.md` -- Modelfile, API limits, environment variables, Windows, GPU selection, Docker. Read for any Ollama configuration.
- `references/vllm.md` -- engine arguments, memory tuning, quantization, tools, LoRA, parallelism, containers. Read before writing a `vllm serve` command.
- `references/llama-cpp.md` -- flags with defaults, endpoints, offload, quant types, conversion. Read for llama-server or GGUF work.
- `references/exposure-hardening.md` -- endpoint exposure, hardening per server, model provenance, advisories. Read before any non-loopback bind.
- `references/encryption.md` -- plaintext data on disk, TLS options, post-quantum status.
- `references/versions/ollama-0.40.md`, `references/versions/vllm-0.35.md` -- behaviour changes by release. Read when an upgrade breaks something.

## Scripts

- `scripts/check_local_inference.py` -- read-only check of the local machine: which known ports answer, which endpoints respond without a key, whether each port is also reachable on a non-loopback address, what `ollama ps` reports, and GPU memory. Runs no inference and changes nothing. Windows: `python scripts\check_local_inference.py`. Add `--json` for machines. Exit 1 means it found warnings.

## Sources

- https://github.com/ollama/ollama/blob/main/docs/faq.mdx
- https://github.com/ollama/ollama/blob/main/docs/context-length.mdx
- https://github.com/ollama/ollama/blob/main/docs/modelfile.mdx
- https://github.com/ollama/ollama/blob/main/docs/windows.mdx
- https://github.com/ollama/ollama/blob/main/docs/docker.mdx
- https://github.com/ollama/ollama/blob/main/docs/troubleshooting.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/openai-compatibility.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/anthropic-compatibility.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/usage.mdx
- https://github.com/ollama/ollama/blob/main/server/routes.go
- https://github.com/ollama/ollama/blob/main/envconfig/config.go
- https://github.com/vllm-project/vllm/blob/main/docs/getting_started/installation/gpu.md
- https://github.com/vllm-project/vllm/blob/main/docs/configuration/optimization.md
- https://github.com/vllm-project/vllm/blob/main/docs/usage/security.md
- https://github.com/vllm-project/vllm/blob/v0.35.0/docs/usage/security.md
- https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/tool_calling.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/structured_outputs.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/gguf.md
- https://github.com/vllm-project/vllm/blob/main/vllm/v1/metrics/loggers.py
- https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/docs/install.md
- https://github.com/ggml-org/llama.cpp/blob/master/SECURITY.md
- https://www.nvidia.com/en-us/geforce/laptops/compare/
- https://openssl-library.org/news/openssl-3.5-notes/

Fetched: 2026-12-24
