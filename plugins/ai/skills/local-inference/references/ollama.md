# Ollama Operation

Checked against documentation on `main` and release 0.40.25; the newest tag is 0.40.26.

## Modelfile and CLI
> Source: https://github.com/ollama/ollama/blob/main/docs/modelfile.mdx

- Commands: `ollama create NAME -f Modelfile`, `run`, `show --modelfile NAME`, `ps`, `stop NAME`, `cp`, `push`.
- Instructions: `FROM` (required: a model tag, safetensors directory, GGUF path, or split GGUF such as `./model-*.gguf`), `PARAMETER`, `TEMPLATE`, `SYSTEM`, `LICENSE`, `MESSAGE`, `REQUIRES` (minimum Ollama version), `CAPABILITY`.
- Parameter defaults: `temperature` 0.8, `top_k` 40, `top_p` 0.9, `min_p` 0.0, `repeat_penalty` 1.0, `repeat_last_n` 64, `seed` 0, `num_predict` -1 (no limit). Set `num_predict` for unattended jobs.

> Source: https://github.com/ollama/ollama/blob/main/docs/import.mdx

- Ollama does not quantize a GGUF on import. Run `llama-quantize` first.

## Setting context
> Source: https://github.com/ollama/ollama/blob/main/docs/faq.mdx

| Scope | How |
|---|---|
| Server | `OLLAMA_CONTEXT_LENGTH`, or the slider in the app |
| Session | `/set parameter num_ctx 32768` in `ollama run` |
| Native API request | `"options": {"num_ctx": 32768}` |
| OpenAI API clients | Only through a model built with `PARAMETER num_ctx` |

## API
> Source: https://github.com/ollama/ollama/blob/main/docs/api/introduction.mdx

- Native: `http://localhost:11434/api` with `/generate` and `/chat`. OpenAI: `/v1`. Anthropic clients use the bare host and append `/v1/messages`. The API is not strictly versioned.

> Source: https://github.com/ollama/ollama/blob/main/docs/api/openai-compatibility.mdx

- Endpoints: `/v1/chat/completions`, `/v1/completions`, `/v1/models`, `/v1/embeddings`, `/v1/responses`, and `/v1/audio/{speech,transcriptions,translations}`.
- Supported in chat: streaming, JSON mode, base64 images, tools, `reasoning_effort`. Not supported: `tool_choice`, `logit_bias`, `user`, `n`, `logprobs`.
- For tools with hard-coded model names, alias one: `ollama cp llama3.2 gpt-3.5-turbo`.

> Source: https://github.com/ollama/ollama/blob/main/docs/api/anthropic-compatibility.mdx

- `/v1/messages` supports streaming, system prompts, base64 images, tools and thinking. Not supported: `count_tokens`, `tool_choice`, `metadata`, `cache_control`, batches, citations, PDF.

> Source: https://github.com/ollama/ollama/blob/main/docs/api/errors.mdx

- 404 model not found, 413 request too large, 499 canceled before generation, 503 queue full.

> Source: https://github.com/ollama/ollama/blob/main/docs/api/usage.mdx

- Durations are nanoseconds. A high `load_duration` means a cold load, not slow generation.

## Loading, unloading, concurrency
> Source: https://github.com/ollama/ollama/blob/main/docs/faq.mdx

- `keep_alive` takes a duration string, seconds, a negative number (forever) or `0` (unload now). The request value beats `OLLAMA_KEEP_ALIVE`.
- Preload with an empty request: `{"model": "llama3.2"}`, or `ollama run llama3.2 ""`.
- Up to 3 models per GPU load together by default, but on a GPU each one must fit entirely in VRAM. Otherwise the request queues until an idle model unloads.
- Raising `OLLAMA_NUM_PARALLEL` multiplies KV cache memory. Do it only after checking the budget.
- With several GPUs, a model goes on one if it fits and otherwise spreads across all. `OLLAMA_SCHED_SPREAD` always spreads.

## Environment variables
> Source: https://github.com/ollama/ollama/blob/main/envconfig/config.go

| Variable | Default | Use |
|---|---|---|
| `OLLAMA_HOST` | `127.0.0.1:11434` | Bind address; also the address the CLI connects to |
| `OLLAMA_MODELS` | `~/.ollama/models` | Move models to another disk |
| `OLLAMA_KEEP_ALIVE` | `5m` | Idle unload |
| `OLLAMA_CONTEXT_LENGTH` | by VRAM tier | Default context |
| `OLLAMA_NUM_PARALLEL` | 1 in effect | Parallel requests per model |
| `OLLAMA_MAX_LOADED_MODELS` | 3 per GPU | Set to 1 on a single small GPU |
| `OLLAMA_MAX_QUEUE` | 512 | Then 503 |
| `OLLAMA_LOAD_TIMEOUT` | `5m` stall | Slow disks |
| `OLLAMA_FLASH_ATTENTION` | automatic where supported | Set `1` only to force it. A quantized KV cache needs it on, so never set `0` with one |
| `OLLAMA_KV_CACHE_TYPE` | `f16` | `q8_0` or `q4_0`; applies to every model |
| `OLLAMA_GPU_OVERHEAD` | - | Bytes to leave free per GPU |
| `OLLAMA_ORIGINS` | localhost and app origins | Extra browser origins |
| `OLLAMA_NO_CLOUD` | off | Disable cloud models |
| `OLLAMA_DEBUG` | off | 1 debug, 2 trace |
| `OLLAMA_DEBUG_LOG_REQUESTS` | off | Writes request bodies to a temp directory; prompts end up on disk |

Set them where the **server** runs:

> Source: https://github.com/ollama/ollama/blob/main/docs/faq.mdx

- Windows: user environment variables, then quit from the tray and restart.
- Linux: `systemctl edit ollama.service`, add `Environment="OLLAMA_HOST=127.0.0.1:11434"` under `[Service]`, then `systemctl daemon-reload && systemctl restart ollama`.
- macOS app: `launchctl setenv NAME value`, then restart the app.
- Behind a corporate proxy set `HTTPS_PROXY`, not `HTTP_PROXY`, and install the proxy CA certificate.

## Windows
> Source: https://github.com/ollama/ollama/blob/main/docs/windows.mdx

- Windows 10 22H2 or later. NVIDIA driver 551.61 or later; AMD uses ROCm v7 or Vulkan. No administrator rights needed.
- Install to another drive: `OllamaSetup.exe /DIR="D:\Ollama"`. This does not move models; use `OLLAMA_MODELS`.
- Logs are in `%LOCALAPPDATA%\Ollama`: `server.log`, `app.log`, `upgrade.log`. Models are in `%HOMEPATH%\.ollama`.
- Windows and macOS apps update themselves. For a fixed version or a real service, use the standalone zip with a service wrapper.
- Debug run: quit the tray app, then in its install folder:

```powershell
$env:OLLAMA_DEBUG = '1'
& '.\ollama app.exe'
```

Check what is listening. Anything other than `127.0.0.1` or `::1` means other machines may reach it:

```powershell
Get-NetTCPConnection -LocalPort 11434 -State Listen | Select-Object LocalAddress, OwningProcess
```

## GPU selection
> Source: https://github.com/ollama/ollama/blob/main/docs/gpu.mdx

- NVIDIA needs compute capability 5.0 or later.
- `CUDA_VISIBLE_DEVICES` accepts UUIDs from `nvidia-smi -L`, which are steadier than indexes. `-1` forces CPU.
- Vulkan is on by default on Windows and Linux; `OLLAMA_VULKAN=0` turns it off. On a laptop with integrated and discrete GPUs under Vulkan, set `GGML_VK_VISIBLE_DEVICES` to the discrete one.
- AMD: `ROCR_VISIBLE_DEVICES`, and `HSA_OVERRIDE_GFX_VERSION` for unlisted chips.
- On Linux, an NVIDIA GPU can vanish after suspend. Reload the module: `sudo rmmod nvidia_uvm && sudo modprobe nvidia_uvm`.

> Source: https://github.com/ollama/ollama/blob/main/docs/troubleshooting.mdx

- GPU init codes 3, 46, 100 or 999: update the driver, reload `nvidia_uvm`, reboot, and check `docker run --gpus all ubuntu nvidia-smi` for containers.
- AMD "failed to finish discovery before timeout" means a ROCm driver older than 7. In containers pass numeric `--group-add` IDs for the video and render groups.
- If `/tmp` is mounted `noexec`, set `OLLAMA_TMPDIR`.
- Linux logs: `journalctl -u ollama --no-pager --follow --pager-end`.

## Docker
> Source: https://github.com/ollama/ollama/blob/main/docs/docker.mdx

```bash
# NVIDIA; needs the NVIDIA Container Toolkit. Pin a version tag in production.
docker run -d --gpus=all -v ollama:/root/.ollama \
  -p 127.0.0.1:11434:11434 --name ollama ollama/ollama
```

- The vendor example publishes `11434:11434`. The loopback prefix here is deliberate.
- AMD: `--device /dev/kfd --device /dev/dri` with the `ollama/ollama:rocm` image.
- On SELinux hosts: `sudo setsebool container_use_devices=1`.

## Sources

- https://github.com/ollama/ollama/blob/main/docs/modelfile.mdx
- https://github.com/ollama/ollama/blob/main/docs/import.mdx
- https://github.com/ollama/ollama/blob/main/docs/faq.mdx
- https://github.com/ollama/ollama/blob/main/docs/windows.mdx
- https://github.com/ollama/ollama/blob/main/docs/gpu.mdx
- https://github.com/ollama/ollama/blob/main/docs/docker.mdx
- https://github.com/ollama/ollama/blob/main/docs/troubleshooting.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/introduction.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/usage.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/errors.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/openai-compatibility.mdx
- https://github.com/ollama/ollama/blob/main/docs/api/anthropic-compatibility.mdx
- https://github.com/ollama/ollama/blob/main/envconfig/config.go

Fetched: 2026-12-24
