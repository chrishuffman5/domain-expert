# vLLM Changes up to 0.36

## 0.36.0
> Source: https://github.com/vllm-project/vllm/blob/v0.36.0/docs/usage/security.md

Tagged `v0.36.0`; PyPI latest is still 0.35.0 (2026-12-25). RL control endpoints (`/pause` to `/get_world_size`, including `/update_weights`) register only with `VLLM_SERVER_DEV_MODE=1`, so RL trainers that drive a vLLM server must set it and keep the port private. The other 0.36.0 changes were not reviewed; read the release notes before upgrading.

## 0.35.0
> Source: https://github.com/vllm-project/vllm/releases/tag/v0.35.0

Security fixes: `--root-path` authentication bypass, and an int32 overflow that could disclose data between users. Upgrade shared servers.

| Change | What to do |
|---|---|
| `lm-format-enforcer` backend removed | Use xgrammar or guidance |
| `--mamba-cache-mode`, `--log-config-file`, `--disable-cascade-attn` removed | Delete them from start scripts |
| DBRX, TeleChat2, TeleChat3 and other models removed | Check your model before upgrading |
| LoRA on embeddings or `lm_head` needs `--lora-enable-vocab-modules` | Add the flag for such adapters |
| Docker image moves from Python 3.12 to 3.14 | Rebuild custom extensions |
| Old `api_server`, `grpc_server` and `run_batch` entry points deprecated, removal in 0.37.0 | Use `vllm serve` and `vllm run_batch` |
| TorchAO deprecated, removal in 0.37.0 | Move to another quantization method |

## 0.31 to 0.33
> Source: https://github.com/vllm-project/vllm/releases

- 0.33.0: CUDA 12.9 wheels dropped; requests to a paused server get 503.
- 0.32.0: CORS origins restricted by default; Python 3.10 dropped; `max_tokens` no longer reserved from the context window; three security advisories fixed.
- 0.31.0: per-request multimodal arguments need `--trust-request-mm-kwargs`; `quantization="fp8"` became `fp8_per_tensor`; `tokenizer_mode="slow"` removed.

## Older breaks still found in examples
> Source: https://github.com/vllm-project/vllm/blob/main/docs/features/structured_outputs.md

- 0.12.0 removed `guided_json`, `guided_regex`, `guided_choice`, `guided_grammar` and `guided_decoding_backend`. Use `structured_outputs`.

> Source: https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md

- Since 0.8.0, sampling defaults come from the model's `generation_config.json`. `--generation-config vllm` restores the old behaviour.

## Sources

- https://github.com/vllm-project/vllm/releases
- https://github.com/vllm-project/vllm/releases/tag/v0.35.0
- https://github.com/vllm-project/vllm/blob/main/docs/features/structured_outputs.md
- https://github.com/vllm-project/vllm/blob/main/docs/usage/troubleshooting.md

Fetched: 2026-12-24
