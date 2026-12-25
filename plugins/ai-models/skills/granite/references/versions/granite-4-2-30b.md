# Granite 4.2 30B

**Canonical checkpoint ID:** `ibm-granite/granite-4.2-30b`
**Status:** available; current Granite language model generation (instruct/reasoning checkpoint)
**Release:** 2026-08-25
**Weight license:** Apache 2.0

## Intended role and capability boundary

Granite 4.2 30B is cataloged as open-weight, reasoning, tool-use, enterprise, dense. The recorded task capabilities are reasoning with <think> blocks (full, non-thinking, low-effort modes), tool calling, code generation, agentic workflows, multilingual dialog (12 tested languages). This ID denotes the checkpoint listed in the catalog; don't silently substitute an API alias, a community merge, a base checkpoint, or a quantized derivative.

> Source: https://huggingface.co/ibm-granite/granite-4.2-30b

## Context and deployment constraints

128K tokens natively (long-context extension to 512K per the card).

dense architecture, unlike the hybrid Mamba/MoE Granite 4.0 h-series; 12 languages tested; others not fully tested; IBM docs site banner says it is no longer updated; Hugging Face and GitHub are the live sources.

Treat the parameter label, quantization, or vendor context headline as insufficient evidence for a specific deployment's memory, throughput, or quality. Confirm the exact revision, tokenizer, chat template, serving-engine support, accelerator requirements, and modality preprocessing against the chosen runtime before rollout. No hardware or throughput guarantee is recorded here unless it appears in the official source above.

> Source: https://huggingface.co/ibm-granite/granite-4.2-30b, https://www.ibm.com/granite/docs/models/granite4-2

## Availability, license and cost

Availability recorded for this identity: Hugging Face (ibm-granite), vLLM (0.20+ per IBM docs) and SGLang, quantized variants (FP8, MXFP4, NVFP4, MLX). The weight license is **Apache 2.0**. Weight terms do not automatically cover serving code, datasets, tokenizer assets, training data, or separate API services. Review the license text and any gated-download terms before redistribution, commercial use, or derivative training.

Pricing: No official hosted price captured (IBM docs list none); self-host cost varies.

> Source: https://huggingface.co/ibm-granite/granite-4.2-30b, https://www.ibm.com/granite/docs/models/granite4-2, https://github.com/ibm-granite/granite-4.2-language-models

## Adoption evidence and interpretation

Hugging Face card showed 27,866 downloads last month and 158 likes (HF-defined window, not unique users) Scope: IBM official Hugging Face model card. Snapshot date: 2026-12-14. Treat this as the specifically named platform or provider signal; it is not a measure of unique users, production request volume, or model quality unless the source explicitly defines it that way.

> Source: https://huggingface.co/ibm-granite/granite-4.2-30b

## Selection notes

**Strengths recorded:** dense decoder-only 30B model (card: SWE-Bench Verified 57, AIME25 89.17, GPQA 66.41, MMLU-Pro 77.60, vendor-reported); Apache 2.0 with cryptographically signed releases per IBM; post-trained from Granite-4.1 base with SFT and RL.

**Limitations recorded:** dense architecture, unlike the hybrid Mamba/MoE Granite 4.0 h-series; 12 languages tested; others not fully tested; IBM docs site banner says it is no longer updated; Hugging Face and GitHub are the live sources.

Start with a workload-specific evaluation. Pin the exact checkpoint revision and use representative prompt lengths, modalities, output formats and concurrency. Compare the selected weight artifact with alternatives under the same runtime and quality criteria. A hosted API price, where one is listed, is a provider service price and does not estimate self-hosted total cost.

> Source: https://huggingface.co/ibm-granite/granite-4.2-30b ; https://www.ibm.com/granite/docs/models/granite4-2 ; https://github.com/ibm-granite/granite-4.2-language-models

## Sources

- https://huggingface.co/ibm-granite/granite-4.2-30b
- https://www.ibm.com/granite/docs/models/granite4-2
- https://github.com/ibm-granite/granite-4.2-language-models

Fetched: 2026-12-14
