# Phi-4 Reasoning Vision 15B

**Canonical checkpoint ID:** `microsoft/Phi-4-reasoning-vision-15B`
**Status:** available; newest Phi-branded general checkpoint found (no Phi-5 on official sources)
**Release:** 2026-03-04
**Weight license:** MIT

## Intended role and capability boundary

Phi-4 Reasoning Vision 15B is cataloged as open-weight, multimodal, reasoning, computer-use. The recorded task capabilities are text and image input (text output), scientific and math reasoning over visual inputs, GUI grounding / computer-use agent tasks. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/microsoft/Phi-4-reasoning-vision-15B

## Context and deployment constraints

16,384 tokens per the model card.

16K context only; text output only; card makes no statement about successors or support commitments.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/microsoft/Phi-4-reasoning-vision-15B, https://huggingface.co/microsoft

## Availability, license and cost

Availability recorded for this identity: Hugging Face. The weight license is **MIT**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No official hosted price captured for the downloadable model.

> Source: https://huggingface.co/microsoft/Phi-4-reasoning-vision-15B, https://huggingface.co/microsoft, https://azure.microsoft.com/en-us/products/phi

## Adoption evidence and interpretation

Hugging Face card showed 11,419 downloads last month and 182 likes (HF-defined window, not unique users) Scope: Microsoft official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/microsoft/Phi-4-reasoning-vision-15B

## Selection notes

**Strengths recorded:** 15B vision-language reasoning model built on Phi-4-Reasoning; MIT license; strengths per card: scientific/math visual reasoning and GUI grounding.

**Limitations recorded:** 16K context only; text output only; card makes no statement about successors or support commitments.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/microsoft/Phi-4-reasoning-vision-15B ; https://huggingface.co/microsoft ; https://azure.microsoft.com/en-us/products/phi

## Sources

- https://huggingface.co/microsoft/Phi-4-reasoning-vision-15B
- https://huggingface.co/microsoft
- https://azure.microsoft.com/en-us/products/phi

Fetched: 2026-12-14
