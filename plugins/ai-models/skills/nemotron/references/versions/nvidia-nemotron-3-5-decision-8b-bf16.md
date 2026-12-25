# Nemotron 3.5 Decision 8B BF16

**Canonical checkpoint ID:** `nvidia/NVIDIA-Nemotron-3.5-Decision-8B-BF16`
**Status:** available (v1.0); NVIDIA's Nemotron 3.5 decision model
**Release:** 2026-12-15 (Hugging Face and NVIDIA API Catalog, per the card)
**Weight license:** OpenMDW License Agreement, version 1.1

## Intended role and capability boundary

A decision model, not a chat model. A request carries `state` and `questions` as text or JSON. Question types are `choice`, `noul` (yes/no probability) and `score` (ordered levels). The output is JSON with the selected option, probabilities, an expected level index and a confidence value. The card says confidence is not a calibrated probability of correctness.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Decision-8B-BF16

## Context and deployment constraints

8.49B parameters, about 17 GB of BF16 weights, Ministral 3 dense architecture with bidirectional attention, based on `nvidia/Nemotron-Labs-Diffusion-8B`. Up to 131,072 tokens per model read; longer inputs are rejected, not truncated. Serving examples set lower limits (32,768 tokens), and Transformers HTTP serving caps a request at 26 options per question and 64 questions.

Needs an NVIDIA GPU of compute capability 8.0 or later on Linux. Listed runtimes: Transformers 5.23.0+, PyTorch, vLLM, SGLang. The card suggests BF16 on Hopper and the separate NVFP4 checkpoint on Blackwell.

The default attention layout (`state_sees_own_question`) favors accuracy. The throughput layout (`state_sees_no_questions`) can change predictions and lower accuracy, so validate thresholds in the layout you deploy.

> Source: https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Decision-8B-BF16

## Availability, license and cost

Hugging Face and NVIDIA API Catalog. No hosted price was captured. The card says the model is ready for commercial and non-commercial use under OpenMDW 1.1; review the license text before redistribution.

## Vendor-reported evaluation

The card reports a Decision Index v2.1 score of 66 (throughput mode) for the NVFP4 variant, not this BF16 checkpoint. Treat it as vendor-reported. It does not replace dedicated safety or guardrail models.

## Adoption evidence

297 likes and 7,108 downloads last month on the card (stored copy of 2026-12-21). HF-defined window, not unique users or production use.

## Sources

- https://huggingface.co/nvidia/NVIDIA-Nemotron-3.5-Decision-8B-BF16

Fetched: 2026-12-25 (page served from a stored copy of 2026-12-21)
