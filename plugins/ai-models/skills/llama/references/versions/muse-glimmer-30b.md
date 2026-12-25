# Muse Glimmer 30B

**Canonical checkpoint ID:** `meta-models/Muse-Glimmer-30B`
**Status:** available; superseded by [Muse Glimmer 1.5](muse-glimmer-1-5-30b.md), 1.0 remains available (Meta model list, 2026-12-25); self-hosted only
**Release:** 2026-08
**Weight license:** Apache 2.0

## Intended role and capability boundary

Muse Glimmer 30B is cataloged as open-weight, multimodal, small-model, on-device, agentic. The recorded task capabilities are text generation, image input (video as frames), local agents. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/meta-models/Muse-Glimmer-30B

## Context and deployment constraints

128K tokens by default per Meta docs (card: 131,072 or more).

no audio input; video handled as individual frames; card gives release as "August 2026" only; arXiv paper dated October 17; distilled from Muse Spark; capability below the 816B model is not quantified here.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/meta-models/Muse-Glimmer-30B, https://dev.meta.ai/docs/muse-glimmer

## Availability, license and cost

Availability recorded for this identity: Hugging Face (meta-models org), vLLM, SGLang, llama.cpp, Ollama, LM Studio, GGUF and ExecuTorch builds. The weight license is **Apache 2.0**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No hosted API rate; Meta lists it as self-hosted only (no Model API ID).

> Source: https://huggingface.co/meta-models/Muse-Glimmer-30B, https://dev.meta.ai/docs/muse-glimmer, https://dev.meta.ai/docs/models.md

## Adoption evidence and interpretation

Hugging Face card showed 158,178 downloads last month and 2.16k likes (GGUF sibling 153,360); HF-defined window, not unique users Scope: Meta official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/meta-models/Muse-Glimmer-30B

## Selection notes

**Strengths recorded:** dense 30B text+image model small enough for one 24-32GB device at 4-bit (card: language model under 20GB); Apache 2.0, no gating notice on the card; wide launch ecosystem (llama.cpp, Ollama, vLLM, Unsloth and others).

**Limitations recorded:** no audio input; video handled as individual frames; card gives release as "August 2026" only; arXiv paper dated October 17; distilled from Muse Spark; capability below the 816B model is not quantified here.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/meta-models/Muse-Glimmer-30B ; https://dev.meta.ai/docs/muse-glimmer ; https://dev.meta.ai/docs/models.md

## Sources

- https://huggingface.co/meta-models/Muse-Glimmer-30B
- https://dev.meta.ai/docs/muse-glimmer
- https://dev.meta.ai/docs/models.md

Fetched: 2026-12-14
Re-verified 2026-12-25: https://dev.meta.ai/docs/models.md
