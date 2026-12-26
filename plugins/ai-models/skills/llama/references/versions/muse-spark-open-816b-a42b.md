# Muse Spark Open 816B A42B

**Canonical checkpoint ID:** `meta-models/Muse-Spark-Open-816B-A42B`
**Status:** available; gated download; Meta current open-weight flagship (Muse family, not branded Llama)
**Release:** 2026-10-15
**Weight license:** Muse Model License with Usage Policy (requires "Built with Muse Spark Open" attribution; separate written agreement needed to offer as Model-as-a-Service above $20M aggregate affiliate gross revenue; custom terms, not OSI-approved)

## Intended role and capability boundary

Muse Spark Open 816B A42B is cataloged as open-weight, general, multimodal, reasoning, agentic. The recorded task capabilities are general instruction following, reasoning, agentic tool use, text, image, video and audio input (text output). This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/meta-models/Muse-Spark-Open-816B-A42B

## Context and deployment constraints

1M tokens at inference per the official card; confirm memory and limits on the selected engine.

card says it requires at least 700GB VRAM for NVFP4 and 2TB for BF16; gated, custom license with attribution and MaaS restrictions; vendor benchmark table shows GLM 5.3 and Kimi K3 ahead on several tests (Artificial Analysis Index 39 vs 45 and 44); card does not state a Llama lineage.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/meta-models/Muse-Spark-Open-816B-A42B, https://dev.meta.ai/docs/models.md

## Availability, license and cost

Availability recorded for this identity: Hugging Face (gated, meta-models org), self-host via SGLang, vLLM, TensorRT-LLM, Transformers, llama.cpp, Unsloth, MLX, third-party hosted providers (per Meta model list). The weight license is **Muse Model License with Usage Policy (requires "Built with Muse Spark Open" attribution; separate written agreement needed to offer as Model-as-a-Service above $20M aggregate affiliate gross revenue; custom terms, not OSI-approved)**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Prices checked 2026-12-26: https://dev.meta.ai/docs/pricing-rate-limits

Pricing: No hosted rate stated in the sources fetched; Meta lists it as having no Model API ID (self-host or hosted provider).

> Source: https://huggingface.co/meta-models/Muse-Spark-Open-816B-A42B, https://dev.meta.ai/docs/models.md, https://dev.meta.ai/

## Adoption evidence and interpretation

Hugging Face card showed 9,425 downloads last month and 766 likes (the NVFP4 sibling repo listed 218,850 downloads via the HF API); HF-defined windows, not unique users Scope: Meta official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/meta-models/Muse-Spark-Open-816B-A42B

## Selection notes

**Strengths recorded:** 816B total / 42B active MoE with 1M context and a Perception Encoder; accepts text, image, video and audio; vendor-reported top scores on JobBench, MCP-Atlas and HLE-Diamond among the compared open models.

**Limitations recorded:** card says it requires at least 700GB VRAM for NVFP4 and 2TB for BF16; gated, custom license with attribution and MaaS restrictions; vendor benchmark table shows GLM 5.3 and Kimi K3 ahead on several tests (Artificial Analysis Index 39 vs 45 and 44); card does not state a Llama lineage.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/meta-models/Muse-Spark-Open-816B-A42B ; https://dev.meta.ai/docs/models.md ; https://dev.meta.ai/

## Sources

- https://huggingface.co/meta-models/Muse-Spark-Open-816B-A42B
- https://dev.meta.ai/docs/models.md
- https://dev.meta.ai/

Fetched: 2026-12-14
