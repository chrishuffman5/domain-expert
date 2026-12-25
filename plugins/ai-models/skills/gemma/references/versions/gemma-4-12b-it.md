# Gemma 4 12B Unified IT

**Canonical checkpoint ID:** `google/gemma-4-12B-it`
**Status:** available; Gemma 4 mid-size unified (encoder-free) checkpoint
**Release:** 2026-06-03
**Weight license:** Apache 2.0

## Intended role and capability boundary

Gemma 4 12B Unified IT is cataloged as open-weight, multimodal, reasoning, audio. The recorded task capabilities are text, image input, audio input, video as frames, reasoning, function calling. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/google/gemma-4-12B-it

## Context and deployment constraints

256K tokens per the model card.

31B scores higher on most card benchmarks; no VRAM requirement given on the card; HF metadata says apache-2.0 while the card links Google Gemma 4 terms; review the terms.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/google/gemma-4-12B-it, https://ai.google.dev/gemma/docs/core/model_card_4

## Availability, license and cost

Availability recorded for this identity: Hugging Face (not gated), Kaggle, Transformers, vLLM, SGLang. The weight license is **Apache 2.0**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No official hosted API price captured for the downloadable checkpoint.

> Source: https://huggingface.co/google/gemma-4-12B-it, https://ai.google.dev/gemma/docs/core/model_card_4, https://ai.google.dev/gemma/docs/releases

## Adoption evidence and interpretation

Hugging Face card showed 1,378,473 downloads last month and 1.79k likes (HF-defined window, not unique users) Scope: Google official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/google/gemma-4-12B-it

## Selection notes

**Strengths recorded:** dense ~11.95B, encoder-free: images and audio go straight into the LLM; 256K context with audio input (26B A4B and 31B have none); card reports MMLU Pro 77.2%, AIME 2026 77.5%, LiveCodeBench v6 72.0% (vendor-reported).

**Limitations recorded:** 31B scores higher on most card benchmarks; no VRAM requirement given on the card; HF metadata says apache-2.0 while the card links Google Gemma 4 terms; review the terms.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/google/gemma-4-12B-it ; https://ai.google.dev/gemma/docs/core/model_card_4 ; https://ai.google.dev/gemma/docs/releases

## Sources

- https://huggingface.co/google/gemma-4-12B-it
- https://ai.google.dev/gemma/docs/core/model_card_4
- https://ai.google.dev/gemma/docs/releases

Fetched: 2026-12-14
