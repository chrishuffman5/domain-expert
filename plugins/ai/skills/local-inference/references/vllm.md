# vLLM Serving

Latest release seen is 0.35.0. The documentation on `main` runs ahead of it; items marked (main) may be missing from an installed release. `vllm serve --help` on your version is the full, authoritative list.

## Start a server
> Source: https://github.com/vllm-project/vllm/blob/main/vllm/entrypoints/common/cli_args.py

- Port 8000 by default. `--api-key` accepts several keys; `VLLM_API_KEY` is the environment equivalent and the CLI wins. Prefer the variable, since arguments show in process lists.
- `--allowed-origins` is empty by default, so cross-origin browser calls are off.
- `--disable-fastapi-docs` hides the API docs. `--uds` serves on a Unix socket.

> Source: https://github.com/vllm-project/vllm/blob/main/vllm/entrypoints/launchers/launcher.py

- Without `--host`, the server binds every interface.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/configuration/serve_args.md

- `vllm serve --config config.yaml` reads long argument names. The CLI overrides the file.

## Engine arguments that matter
> Source: https://github.com/vllm-project/vllm/blob/main/vllm/config/model.py

`--served-model-name`, `--max-model-len`, `--dtype auto`, `--quantization`, `--revision`, `--code-revision`, `--tokenizer-revision`, `--trust-remote-code` (off), `--allowed-media-domains`, `--allowed-local-media-path` (empty).

> Source: https://github.com/vllm-project/vllm/blob/main/vllm/config/scheduler.py

- Class defaults are `--max-num-seqs` 128 and `--max-num-batched-tokens` 2048, but vLLM may compute other values for your platform. Read the startup log.

> Source: https://github.com/vllm-project/vllm/blob/main/vllm/config/cache.py

- `--enable-prefix-caching` is on. `--kv-cache-memory` sets the KV budget directly.

## Memory tuning
> Source: https://github.com/vllm-project/vllm/blob/main/docs/configuration/optimization.md

- On CUDA and ROCm the KV cache is extensible and `--gpu-memory-utilization` defaults to 1.0. On other platforms it is 0.92.
- For lower inter-token latency use a small `--max-num-batched-tokens` such as 2048. For throughput go above 8192.
- `-O0` to `-O3` trade startup time for speed; the default is `-O2`. `--enforce-eager` starts fastest and runs slower.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/configuration/conserving_memory.md

Out of memory, in order: lower `--max-model-len`, lower `--max-num-seqs`, use a quantized checkpoint, add `--enforce-eager`, limit multimodal inputs with `limit_mm_per_prompt`, then add GPUs with `--tensor-parallel-size`. Pick GPUs with `CUDA_VISIBLE_DEVICES`. (The order is a judgment.)

> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/quantized_kvcache.md

- `--kv-cache-dtype fp8` (or `fp8_e4m3`, `fp8_e5m2`) shrinks the KV cache. CUDA needs 11.8 or later.

## Quantized weights
> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/README.md

- Supported: AWQ, GPTQ, BitsAndBytes, LLM Compressor (FP8, INT8, INT4), NVIDIA Model Optimizer, AMD Quark, Intel Neural Compressor. TorchAO is deprecated.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/gguf.md

- GGUF needs `uv pip install vllm-gguf-plugin` and the base model's tokenizer: `vllm serve repo_id:Q4_K_M --tokenizer <base repo>`. If GGUF is all you have, use llama.cpp.

## Tool calling
> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/tool_calling.md

```bash
vllm serve meta-llama/Llama-3.1-8B-Instruct --host 127.0.0.1 \
  --enable-auto-tool-choice --tool-call-parser llama3_json \
  --chat-template examples/tool_chat_template_llama3.1_json.jinja
```

| Model family | Parser |
|---|---|
| Llama 3.1 / Llama 4 | `llama3_json` / `llama4_pythonic` |
| Qwen / Qwen3-Coder | `hermes` / `qwen3_xml` |
| Mistral | `mistral` |
| gpt-oss | `openai` |
| DeepSeek | `deepseek_v3`, `_v31`, `_v32`, `_v4` |
| GLM / Kimi K2 / Granite 4 | `glm45`, `glm47` / `kimi_k2` / `granite4` |

- `tool_choice` supports `auto`, `required`, `none` and a named function.
- Arguments follow the schema only with `strict: true` on the tool, or `--tool-strict-level parameter`. Validate arguments regardless.

## Structured output
> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/structured_outputs.md

- Send OpenAI `response_format` with a JSON schema, or `structured_outputs` in the extra body with `choice`, `regex`, `json`, `grammar` or `structural_tag`.
- Backends are xgrammar and guidance, chosen automatically or with `--structured-outputs-config.backend`.

## LoRA adapters
> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/lora.md

- `vllm serve BASE --enable-lora --lora-modules sql-lora=/path/to/adapter`, then request `"model": "sql-lora"`.
- Defaults are `--max-loras 1` and `--max-lora-rank 16`. An adapter of higher rank needs the second one raised.
- `VLLM_ALLOW_RUNTIME_LORA_UPDATING=True` lets clients load adapters at run time. The project says not to use it in production unless the environment is fully trusted.

## More than one GPU
> Source: https://github.com/vllm-project/vllm/blob/main/docs/serving/parallelism_scaling.md

- If the model fits one GPU, use one GPU. Add `--data-parallel-size` for more replicas.
- If not, set `--tensor-parallel-size` to the GPU count. Attention heads must divide evenly; if they do not, use `--pipeline-parallel-size`.
- Multi-node uses Ray (`--distributed-executor-backend ray`) or `--nnodes`, `--node-rank`, `--master-addr`, with `--headless` where needed. Set `VLLM_HOST_IP` to a private address.

## Containers
> Source: https://github.com/vllm-project/vllm/blob/main/docs/getting_started/installation/gpu.cuda.inc.md

```bash
# HF_TOKEN and VLLM_API_KEY are read from the current environment, not typed here
docker run --runtime nvidia --gpus all --ipc=host \
  -v ~/.cache/huggingface:/root/.cache/huggingface \
  --env HF_TOKEN --env VLLM_API_KEY \
  -p 127.0.0.1:8000:8000 \
  vllm/vllm-openai:v0.35.0 --model Qwen/Qwen3-0.6B
```

- `--ipc=host` or a larger `--shm-size` is needed for shared memory.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/deployment/docker.md

- The image runs as root. It is prepared for `--user 2000:0` if the mounted volumes are writable.
- Persist `/root/.cache/vllm` to keep the compile cache between starts.

## Health, metrics, debugging
> Source: https://github.com/vllm-project/vllm/blob/main/docs/serving/online_serving/README.md

- `/health` means the processes are alive. `/health_generate` (main) checks that ranks can run the model.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/metrics.md

- A deprecated metric is hidden one minor release later and removed the release after. `--show-hidden-metrics-for-version` brings hidden ones back while you fix dashboards.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md

- Download hangs: fetch with the `hf` CLI first and pass the local path. Slow load: use a local disk and watch system RAM.
- `--load-format dummy` tells you whether weights or the engine is at fault.
- `VLLM_LOGGING_LEVEL=DEBUG` first. `VLLM_TRACE_FUNCTION=1` is more than 100 times slower.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/usage_stats.md

- Opt out of usage statistics with `VLLM_NO_USAGE_STATS=1`, `DO_NOT_TRACK=1`, or the file `~/.config/vllm/do_not_track`.

## Sources

- https://github.com/vllm-project/vllm/blob/main/docs/getting_started/installation/gpu.cuda.inc.md
- https://github.com/vllm-project/vllm/blob/main/docs/deployment/docker.md
- https://github.com/vllm-project/vllm/blob/main/docs/configuration/serve_args.md
- https://github.com/vllm-project/vllm/blob/main/docs/configuration/optimization.md
- https://github.com/vllm-project/vllm/blob/main/docs/configuration/conserving_memory.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/README.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/gguf.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/quantization/quantized_kvcache.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/tool_calling.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/structured_outputs.md
- https://github.com/vllm-project/vllm/blob/main/docs/features/lora.md
- https://github.com/vllm-project/vllm/blob/main/docs/serving/parallelism_scaling.md
- https://github.com/vllm-project/vllm/blob/main/docs/serving/online_serving/README.md
- https://github.com/vllm-project/vllm/blob/main/docs/usage/metrics.md
- https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md
- https://github.com/vllm-project/vllm/blob/main/docs/usage/usage_stats.md
- https://github.com/vllm-project/vllm/blob/main/vllm/entrypoints/common/cli_args.py
- https://github.com/vllm-project/vllm/blob/main/vllm/entrypoints/launchers/launcher.py
- https://github.com/vllm-project/vllm/blob/main/vllm/config/model.py
- https://github.com/vllm-project/vllm/blob/main/vllm/config/cache.py
- https://github.com/vllm-project/vllm/blob/main/vllm/config/scheduler.py

Fetched: 2026-12-24
