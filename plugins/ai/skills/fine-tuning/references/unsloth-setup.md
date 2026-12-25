# Unsloth Setup, Hardware, and Model Coverage

Read when installing Unsloth, diagnosing an install/CUDA mismatch, sizing hardware for a run, or checking whether a model family or modality is supported. Current release as of 2026-12-25: `unsloth` 2026.12.16.

Unsloth's docs site 301-redirects `docs.unsloth.ai/*` → `unsloth.ai/docs/*`; content is identical and cited here under the canonical `docs.unsloth.ai` paths.

## System, OS, and Python requirements

> Source: https://docs.unsloth.ai/get-started/beginner-start-here/unsloth-requirements

- OS: Linux and WSL (Ubuntu 20.04+), Windows 10/11 (64-bit), macOS 12 Monterey or newer.
- Python: 3.11–3.13 per the docs. The package metadata accepts `>=3.9,<3.15`.
- Version caps in `unsloth` 2026.12.16 metadata: `torch>=2.4.0,<2.15.0`, `transformers<=5.18.0` (several releases excluded), `trl<=1.20.0`, `datasets<5.0.0`, `peft>=0.18.0`.
- CUDA Toolkit 12.4+; 12.8+ for Blackwell GPUs.
- Also required: Git, CMake, a C++ compiler, and a Python environment manager (uv, venv, or conda/mamba).
- Core dependencies: xformers, torch, bitsandbytes, triton.
- Explicitly named common OOM cause: batch size set too high.

## GPU hardware support

> Source: https://docs.unsloth.ai/get-started/beginner-start-here/unsloth-requirements

- NVIDIA: minimum CUDA Capability 7.0 — GPUs from 2018 onward, including Blackwell RTX 50. Confirmed working: V100, T4, Titan V, RTX 20 and 50 series, A100, H100, L40. GTX 1070/1080 work but are slow.
- AMD and Intel GPUs: supported through platform-specific install guides.
- Apple Silicon / MLX: as of 2026-12-14 the requirements page says Unsloth **Studio** supports training, MLX and GGUF inference on Apple Silicon, but the Core entry still says "Apple/Silicon/MLX is in the works" (self-contradictory). Confirm per product before promising it.
- Unsloth Studio training "works on NVIDIA, AMD, MLX, Intel devices"; Core runs on AMD and Intel via separate guides (Intel extras tag `intel-gpu-torch290`).

## VRAM requirements by model size

> Source: https://docs.unsloth.ai/get-started/beginner-start-here/unsloth-requirements

| Params | QLoRA (4-bit) | LoRA (16-bit) |
|---|---|---|
| 3B | 3.5 GB | 8 GB |
| 7B | 5 GB | 19 GB |
| 70B | 41 GB | 164 GB |
| 405B | 237 GB | 950 GB |

Docs' rule of thumb for full-precision reasoning/RL work: parameter count in billions ≈ VRAM in GB. A free 16 GB Colab GPU comfortably handles GRPO on models up to roughly 16B.

## Installation commands

> Source: https://docs.unsloth.ai/get-started/install-and-update

Recommended (uv, auto-detects the CUDA/torch backend):

```bash
uv pip install unsloth --torch-backend=auto
```

Plain pip:

```bash
pip install unsloth
```

With vLLM, for fast RL / inference-in-the-loop:

```bash
uv pip install unsloth vllm --torch-backend=auto
```

Latest main branch (bleeding edge, no version pin):

```bash
pip uninstall unsloth unsloth_zoo -y && \
pip install --no-deps git+https://github.com/unslothai/unsloth_zoo.git && \
pip install --no-deps git+https://github.com/unslothai/unsloth.git
```

Dedicated virtual environment:

```bash
uv venv unsloth_env --python 3.13
source unsloth_env/bin/activate
uv pip install unsloth --torch-backend=auto
```

Pin an exact CUDA/Torch combination when auto-detection misfires:

```bash
# Torch 2.10 + CUDA 12.8
pip install "unsloth[cu128-torch2100] @ git+https://github.com/unslothai/unsloth.git"
```

Extras are named `cuXXX-torchYYY`. The repository's `pyproject.toml` defines CUDA tags `cu118`, `cu121`, `cu124`, `cu126`, `cu128`, `cu130`, `cu132`, `cu134` and `cu135`, each with specific torch versions; read it before choosing a pair. For Ampere and newer (A100, H100, RTX 3090+), insert `-ampere` (`unsloth[cu128-ampere-torch2100]`). Do not use these extras with Conda. The `torch<2.15.0` cap applies to the released package, so check it before picking a newer torch extra.

Install platforms covered: macOS, Linux, Windows (PowerShell), WSL. Separate guides exist for Docker, AMD GPUs, Intel GPUs, and Windows-specific setup.

## Supported model families

> Source: https://docs.unsloth.ai/get-started/unsloth-model-catalog

Families with dedicated Unsloth support (2026-12-14 catalog; the "New & recommended" table leads with Qwen4 35B-A3B, Inkling 2 Mini, DeepSeek-V4.1 Flash-1017, Qwen3.8, MiniMax H3, GLM-5.3, Nemotron 3.5 Bolt): Qwen (through Qwen3.8 and Qwen4 35B-A3B), Llama (through Llama 4 Scout/Maverick), Gemma (2, 3, 3n, 4: E2B/E4B/12B/26B-A4B/31B), DeepSeek (V3, V3.1, R1 distills, V4.1 Flash), Mistral (Ministral 3 up to Mistral Large 4 1T-A52B; Magistral, Devstral, Pixtral, Mixtral), GLM (4 through 5.3), Phi (3, 3.5, 4 — carried over from 2026-08-05; not in the readable part of the 2026-12-14 page), Kimi (K3 / K3.1 Pro), Nemotron (3.5), MiniMax (H3), gpt-oss (carried over, same caveat), TinyLlama, SmolLM, and others. The catalog page was truncated at 100k chars.

Size range: 270M/1B at the small end; the 2026-12-14 catalog lists MoEs up to 2.4T-A95B (Qwen3.8) and 1T-A52B (Mistral Large 4) (2026-08-05: 675B Mistral Large 3, 397B-A17B Qwen3.5). The most common working range is 3B–70B.

Distribution formats per model: GGUF (llama.cpp / Unsloth Studio), 4-bit safetensors (inference or QLoRA fine-tuning), and 16-bit instruct/base weights.

## Modality coverage beyond text

> Source: https://docs.unsloth.ai/get-started/unsloth-notebooks

- Vision/multimodal fine-tuning: Gemma 4, Qwen3.5, Qwen3-VL, Mistral Ministral 3, DeepSeek-OCR, Llama 3.2 Vision.
- Text-to-speech: Sesame-CSM, Orpheus-TTS, Llasa-TTS, Spark-TTS. Speech-to-text: Whisper Large V3.
- Embeddings: EmbeddingGemma (300M), Qwen3-Embedding 4B, BGE M3, ModernBERT-large.
- Reasoning/RL: dedicated GRPO notebooks.
- Free-tier hardware: Colab free GPU tier is 15 GB VRAM, which caps usable model size; Colab's paid 80 GB GPUs unlock larger models. Some notebooks (e.g. Gemma-4-31B) are marked runnable free on Kaggle.

## Sources

- https://docs.unsloth.ai/get-started/beginner-start-here/unsloth-requirements
- https://docs.unsloth.ai/get-started/install-and-update
- https://docs.unsloth.ai/get-started/unsloth-model-catalog
- https://docs.unsloth.ai/get-started/unsloth-notebooks
- https://unsloth.ai/docs/get-started/install/pip-install.md

Fetched: 2026-08-05
Re-verified 2026-12-25: https://unsloth.ai/docs/get-started/fine-tuning-for-beginners/unsloth-requirements, https://unsloth.ai/docs/get-started/install/pip-install, https://github.com/unslothai/unsloth/blob/main/pyproject.toml

Re-verified 2026-12-14: https://unsloth.ai/docs/get-started/fine-tuning-for-beginners/unsloth-requirements, https://unsloth.ai/docs/get-started/install/pip-install.md, https://unsloth.ai/docs/get-started/unsloth-model-catalog, https://unsloth.ai/docs/get-started/unsloth-notebooks
