# Mistral Large 4 1T A52B

**Canonical checkpoint ID:** `mistralai/Mistral-Large-4-1T-A52B`
**Status:** available; current Mistral flagship (GA on Mistral API as mistral-large-4, v26.10); open weights under Mistral Ecosystem Open-Weight License
**Release:** 2026-10-06
**Weight license:** Mistral Ecosystem Open-Weight License (modified MIT; commercial and non-commercial use allowed, but running a Model-as-a-Service business requires a separate commercial license)

## Intended role and capability boundary

Mistral Large 4 1T A52B is cataloged as open-weight, general, reasoning, code, multimodal, agentic, flagship. The recorded task capabilities are general instruction following, reasoning (low/medium/high effort), coding and agentic coding, image input, function calling, structured JSON output, multilingual (160+ languages). This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://docs.mistral.ai/models/mistral-large-4-0

## Context and deployment constraints

1M tokens per Mistral docs and the Hugging Face card; max output not stated; confirm memory and sequence limits on the selected engine.

1T-parameter weights need multi-GPU nodes (card examples use 8-way tensor parallelism); NVFP4 targets Blackwell only; custom license restricts Model-as-a-Service offerings, unlike the Apache 2.0 Large 3; vendor benchmark claims (Artificial Analysis, Terminal-Bench, Vals) are not independently verified here.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://docs.mistral.ai/models/mistral-large-4-0, https://huggingface.co/mistralai/Mistral-Large-4-1T-A52B

## Availability, license and cost

Availability recorded for this identity: Hugging Face, Mistral API and Studio (mistral-large-4), vLLM and SGLang (8-GPU tensor-parallel examples), NVFP4 variant for Blackwell GPUs. The weight license is **Mistral Ecosystem Open-Weight License (modified MIT; commercial and non-commercial use allowed, but running a Model-as-a-Service business requires a separate commercial license)**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: Mistral API: $0.7/M input, $0.07/M cached input, $2.1/M output (USD; provider-hosted, subject to change); self-host cost varies (card examples use 8-GPU tensor parallelism).

Prices checked 2026-12-26: https://docs.mistral.ai/inference/pricing

> Source: https://docs.mistral.ai/models/mistral-large-4-0, https://huggingface.co/mistralai/Mistral-Large-4-1T-A52B, https://mistral.ai/news/mistral-large-4, https://docs.mistral.ai/inference/pricing, https://docs.mistral.ai/getting-started/models/models_overview/

## Adoption evidence and interpretation

Hugging Face card showed 331,422 downloads last month and 1.69k likes; HF-defined window, not unique users Scope: Mistral official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/mistralai/Mistral-Large-4-1T-A52B

## Selection notes

**Strengths recorded:** about 1T total / 52B active granular MoE (128 routed experts, 4 active, 1 shared) with 1M context; text and image input, reasoning effort control, function calling and strict JSON schema; Mistral positions it as state-of-the-art among open weights on cybersecurity, finance and manufacturing (vendor claim).

**Limitations recorded:** 1T-parameter weights need multi-GPU nodes (card examples use 8-way tensor parallelism); NVFP4 targets Blackwell only; custom license restricts Model-as-a-Service offerings, unlike the Apache 2.0 Large 3; vendor benchmark claims (Artificial Analysis, Terminal-Bench, Vals) are not independently verified here.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://docs.mistral.ai/models/mistral-large-4-0 ; https://huggingface.co/mistralai/Mistral-Large-4-1T-A52B ; https://mistral.ai/news/mistral-large-4 ; https://docs.mistral.ai/inference/pricing ; https://docs.mistral.ai/getting-started/models/models_overview/

## Sources

- https://docs.mistral.ai/models/mistral-large-4-0
- https://huggingface.co/mistralai/Mistral-Large-4-1T-A52B
- https://mistral.ai/news/mistral-large-4
- https://docs.mistral.ai/inference/pricing
- https://docs.mistral.ai/getting-started/models/models_overview/

Fetched: 2026-12-14
Re-verified 2026-12-25: https://docs.mistral.ai/getting-started/models/models_overview/ ; https://docs.mistral.ai/inference/pricing
