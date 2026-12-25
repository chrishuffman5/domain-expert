# Nemotron 3.5 Lightning 30B A3B NVFP4

**Canonical checkpoint ID:** `nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4`
**Status:** available; current Nemotron 3.5 Lightning tier
**Release:** 2026-08-11
**Weight license:** OpenMDW License Agreement, version 1.1

## Intended role and capability boundary

Nemotron 3.5 Lightning 30B A3B NVFP4 is cataloged as open-weight, reasoning, agentic, small-MoE. The recorded task capabilities are reasoning, long-running autonomous agents, chat and RAG, coding, text generation. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4

## Context and deployment constraints

Up to 1M tokens per the model card.

text-only input and output; native FP4 execution only on Blackwell; Ampere uses W4A16; card does not state its relation to the Nano tier or Bolt/Super/Ultra.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4, https://developer.nvidia.com/nemotron

## Availability, license and cost

Availability recorded for this identity: Hugging Face, NVIDIA NIM API (per developer.nvidia.com), single H100 or DGX Spark (GB10) deployment. The weight license is **OpenMDW License Agreement, version 1.1**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No hosted rate captured; NVIDIA lists a NIM API and an OpenRouter demo without prices on the page fetched; self-host cost depends on accelerator.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4, https://developer.nvidia.com/nemotron

## Adoption evidence and interpretation

Hugging Face card showed 495 likes; the HF API listed 696,204 downloads for the repo (HF-defined window, not unique users) Scope: NVIDIA official Hugging Face quantized model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4

## Selection notes

**Strengths recorded:** 30B total / 3B active Mamba-2 + MoE + attention hybrid with up to 1M context; single-GPU deployment (1x H100 or DGX Spark); card positions it for sub-agent workhorse and efficient local inference.

**Limitations recorded:** text-only input and output; native FP4 execution only on Blackwell; Ampere uses W4A16; card does not state its relation to the Nano tier or Bolt/Super/Ultra.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4 ; https://developer.nvidia.com/nemotron

## Sources

- https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Lightning-30B-A3B-NVFP4
- https://developer.nvidia.com/nemotron

Fetched: 2026-12-14
