# llama.cpp: llama-server and GGUF

Checked against `master` on 2026-12-24. Releases now use semantic tags (v1.2.0 is the newest seen) beside build tags such as b13700.

## Install
> Source: https://github.com/ggml-org/llama.cpp/blob/master/docs/install.md

Use winget, brew, conda-forge, Docker or a release build. Confirm the build has your GPU backend with `llama-server --list-devices`.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/docs/docker.md

- Images: `ghcr.io/ggml-org/llama.cpp:server`, `:server-cuda`, `:server-cuda13`, `:server-rocm`, `:server-vulkan`, `:server-intel`. CI only builds the GPU images, so test before you upgrade.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/docs/build.md

- Build with CUDA: `cmake -B build -DGGML_CUDA=ON`. The CUDA toolkit must be installed.

## Load a model
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

| Option | Meaning |
|---|---|
| `-m FILE` | Local GGUF |
| `-hf user/model[:quant]` | Hugging Face. Picks Q4_K_M by default, else the first file; name the quant |
| `--hf-file`, `-mu` | Exact file, or a URL |
| `--models-dir`, `--models-preset` | Several models through the router |
| `--offline` | No network access |

`LLAMA_CACHE` moves the download directory. `HF_TOKEN` gives access to gated models. Most flags have a `LLAMA_ARG_*` variable, and the CLI wins.

## Flags and defaults
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

| Flag | Default | Notes |
|---|---|---|
| `-c` | 0, from the model | Set it. Native contexts can be huge |
| `-np` | auto | Parallel slots; use 1 for one user |
| `-n` | -1, no limit | Cap for unattended use |
| `-b` / `-ub` | 2048 / 512 | Logical and physical batch |
| `-ngl` | `auto` | Number, `auto` or `all` |
| `-fit` / `-fitt` / `-fitc` | on / 1024 MiB / 4096 | Adjusts only unset arguments; margin; smallest context it will choose |
| `-fa` | auto | Flash attention |
| `-ctk` / `-ctv` | f16 | `q8_0` or `q4_0` to save memory |
| `-ncmoe N` / `-cmoe` | off | MoE experts of N layers, or all, on CPU |
| `-cram` | 8192 MiB | Prompt cache in system RAM; lower it on small machines |
| `--sleep-idle-seconds` | -1, off | Unloads the model and KV when idle |
| `--jinja` | on | Tool calling also needs a tools-capable template |
| `-to` | 3600 | Timeout in seconds |

- Health, props, models and metrics requests do not wake a sleeping server, so monitoring is safe with `--sleep-idle-seconds`.
- `--json-schema` and `--grammar` constrain output for every request.

## Endpoints
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

- OpenAI: `/v1/chat/completions`, `/v1/completions`, `/v1/responses`, `/v1/embeddings`, `/v1/models`.
- Anthropic: `/v1/messages` and `/v1/messages/count_tokens`, which Ollama lacks.
- Native: `/completion`, `/health`, `/props` (read-only unless `--props`), `/slots` (on by default), `/metrics` (needs `--metrics`), `/lora-adapters`.

## The router
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

- `llama serve -hf user/model` starts or reuses a background service that keeps up to 4 models (`--models-max`). Manage it with `llama service start|status|restart|stop`.
- If VRAM stays in use after you close a terminal, check `llama service status`.

## Several GPUs
> Source: https://github.com/ggml-org/llama.cpp/blob/master/docs/multi-gpu.md

- `-sm layer` is the default and tolerates slow links. `-sm row` is deprecated.
- `-sm tensor` is experimental and does not work with `--fit`, so set the context yourself.
- `-ts 3,1` sets proportions. `-dev` picks devices, for example to skip an integrated GPU.

## Convert and quantize
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md

```bash
python convert_hf_to_gguf.py --outfile m-bf16.gguf --outtype bf16 --remote org/model
llama-quantize --dry-run m-bf16.gguf m-Q4_K_M.gguf Q4_K_M
llama-quantize m-bf16.gguf m-Q4_K_M.gguf Q4_K_M
```

- Pass `--imatrix FILE` for low-bit types. `--target-size` or `--target-bpw` aims for a budget instead of a named type.
- Multimodal models need a separate `mmproj` file. Keep it at bf16 or q8.
- Loading needs as much disk and memory as the file size.

> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/quantize.cpp

- `Q4_K` means `Q4_K_M`; the same goes for `Q3_K` and `Q5_K`.

Sizes and quality cost per type are in `vram-sizing.md`.

## Metrics and debugging
> Source: https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md

- Prometheus names: `llamacpp:prompt_tokens_seconds`, `predicted_tokens_seconds`, `requests_processing`, `requests_deferred`, `n_busy_slots_per_decode`. In router mode add `?model=`.
- `-v` gives verbose logs.
- Out of memory: lower `-c`, then `-np`, then use `q8_0` KV, then a smaller quant, then offload less.

## Sources

- https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md
- https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/quantize.cpp
- https://github.com/ggml-org/llama.cpp/blob/master/docs/install.md
- https://github.com/ggml-org/llama.cpp/blob/master/docs/docker.md
- https://github.com/ggml-org/llama.cpp/blob/master/docs/build.md
- https://github.com/ggml-org/llama.cpp/blob/master/docs/multi-gpu.md

Fetched: 2026-12-24
