# Nemotron 3.5 Super VL 120B A12B NVFP4

**Canonical checkpoint ID:** `nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4`
**Status:** available; current Nemotron 3.5 Super tier
**Release:** 2026-10-15
**Weight license:** OpenMDW License Agreement, version 1.1

## Intended role and capability boundary

Nemotron 3.5 Super VL 120B A12B NVFP4 is cataloged as open-weight, multimodal, reasoning, agentic, MoE. The recorded task capabilities are reasoning, text, image and video input (mp4 up to 2 minutes; text output), agentic coding, computer-use style tasks. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4

## Context and deployment constraints

Up to 1M tokens per the model card.

quantization hurts some agentic evals (WebVoyager 66.31 vs 77.72 BF16); Blackwell and Hopper only listed; language backbone initialized from Nemotron 3 Super Base; card does not compare it to Nemotron 3 Super directly.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4, https://developer.nvidia.com/nemotron

## Availability, license and cost

Availability recorded for this identity: Hugging Face, NVIDIA NIM API (per developer.nvidia.com), vLLM, SGLang, TensorRT-LLM. The weight license is **OpenMDW License Agreement, version 1.1**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No hosted rate captured; NVIDIA lists a NIM API and an OpenRouter demo without prices on the page fetched.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4, https://developer.nvidia.com/nemotron

## Adoption evidence and interpretation

Hugging Face card showed 334 likes; the HF API listed 105,505 downloads for the repo (HF-defined window, not unique users) Scope: NVIDIA official Hugging Face quantized model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4

## Selection notes

**Strengths recorded:** 120B total / 12B active Mamba-2/Transformer hybrid MoE with C-RADIO vision encoder; card reports NVFP4 near BF16 on GPQA-Diamond (89.90 vs 89.52) and SWE-bench Verified (71.07 vs 71.10); deploys on 1x DGX Spark, RTX PRO 6000, H200, 2x H100 or GB200.

**Limitations recorded:** quantization hurts some agentic evals (WebVoyager 66.31 vs 77.72 BF16); Blackwell and Hopper only listed; language backbone initialized from Nemotron 3 Super Base; card does not compare it to Nemotron 3 Super directly.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4 ; https://developer.nvidia.com/nemotron

## Sources

- https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Super-VL-120B-A12B-NVFP4
- https://developer.nvidia.com/nemotron

Fetched: 2026-12-14
