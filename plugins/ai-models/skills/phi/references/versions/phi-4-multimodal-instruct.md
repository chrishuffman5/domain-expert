# Phi-4 Multimodal Instruct

**Canonical checkpoint ID:** `microsoft/Phi-4-multimodal-instruct`
**Status:** available as downloadable weights; Microsoft Foundry hosted deployment retires 2027-01-17 (replacement: `microsoft--phi-4` on Foundry Managed Compute)
**Release:** 2025-02-26
**Weight license:** MIT

## Intended role and capability boundary

Phi-4 Multimodal Instruct is cataloged as open-weight, multimodal, small. The recorded task capabilities are text, image, audio, speech, multimodal reasoning. This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/microsoft/Phi-4-multimodal-instruct

## Context and deployment constraints

128K tokens per the model card.

Uses task-specific modality conventions; check model card and preprocessing; quality varies across audio and vision tasks; more integration complexity than text-only Phi-4.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/microsoft/Phi-4-multimodal-instruct, https://azure.microsoft.com/en-us/products/phi

## Availability, license and cost

Availability recorded for this identity: Hugging Face, Azure AI Foundry, local compatible runtimes. The weight license is **MIT**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No official hosted price captured.

> Source: https://huggingface.co/microsoft/Phi-4-multimodal-instruct, https://azure.microsoft.com/en-us/products/phi

## Adoption evidence and interpretation

Hugging Face card showed 77,729 downloads last month and 1.62k likes (HF-defined window, not unique users) Scope: Microsoft official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/microsoft/Phi-4-multimodal-instruct

## Selection notes

**Strengths recorded:** Combines language, vision and speech in a relatively compact family; MIT license; supports multimodal use cases without a hosted-only dependency.

**Limitations recorded:** Uses task-specific modality conventions; check model card and preprocessing; quality varies across audio and vision tasks; more integration complexity than text-only Phi-4.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/microsoft/Phi-4-multimodal-instruct ; https://azure.microsoft.com/en-us/products/phi

## Hosted lifecycle

Microsoft Foundry lists this model as GA with retirement date 2027-01-17 (stored copy of 2026-12-23). This applies to the Foundry hosted route, not to the MIT weights.

> Source: https://learn.microsoft.com/en-us/azure/foundry/openai/concepts/model-retirement-schedule

## Sources

- https://huggingface.co/microsoft/Phi-4-multimodal-instruct
- https://azure.microsoft.com/en-us/products/phi
- https://learn.microsoft.com/en-us/azure/foundry/openai/concepts/model-retirement-schedule

Fetched: 2026-10-16
Re-verified 2026-12-14: https://huggingface.co/microsoft/Phi-4-multimodal-instruct, https://azure.microsoft.com/en-us/products/phi
