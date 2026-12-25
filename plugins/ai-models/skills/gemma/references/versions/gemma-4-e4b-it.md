# Gemma 4 E4B IT

**Canonical checkpoint ID:** `google/gemma-4-E4B-it`
**Status:** available; Gemma 4 small on-device checkpoint (4.5B effective)
**Release:** 2026-03-31
**Weight license:** Apache 2.0

## Intended role and capability boundary

Gemma 4 E4B IT is cataloged as open-weight, multimodal, on-device, audio. The recorded task capabilities are text, image input, audio input (30 seconds max), video as frames, on-device. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/google/gemma-4-E4B-it

## Context and deployment constraints

128K tokens per the model card.

128K context vs 256K on larger sizes; audio capped at 30 seconds; no Inference Provider deploys it per the card.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/google/gemma-4-E4B-it, https://ai.google.dev/gemma/docs/core/model_card_4

## Availability, license and cost

Availability recorded for this identity: Hugging Face (not gated), Kaggle, Transformers, vLLM, SGLang. The weight license is **Apache 2.0**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No official hosted API price captured for the downloadable checkpoint.

> Source: https://huggingface.co/google/gemma-4-E4B-it, https://ai.google.dev/gemma/docs/core/model_card_4, https://ai.google.dev/gemma/docs/releases

## Adoption evidence and interpretation

Hugging Face card showed 3,544,841 downloads last month and 2.09k likes (HF-defined window, not unique users) Scope: Google official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/google/gemma-4-E4B-it

## Selection notes

**Strengths recorded:** 4.5B effective (8B with embeddings) multimodal model with audio; designed for laptops and mobile devices; Apache 2.0, 128K context.

**Limitations recorded:** 128K context vs 256K on larger sizes; audio capped at 30 seconds; no Inference Provider deploys it per the card.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/google/gemma-4-E4B-it ; https://ai.google.dev/gemma/docs/core/model_card_4 ; https://ai.google.dev/gemma/docs/releases

## Sources

- https://huggingface.co/google/gemma-4-E4B-it
- https://ai.google.dev/gemma/docs/core/model_card_4
- https://ai.google.dev/gemma/docs/releases

Fetched: 2026-12-14
