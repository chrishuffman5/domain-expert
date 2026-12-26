---
name: qwen
description: "Qwen model selection across Alibaba hosted tiers (Qwen4-Max, qwen3.8-flash, retired preview and superseded qwen3.8-max) and open checkpoints (Qwen4-35B-A3B, Qwen3.8-27B). Use for Qwen4, qwen4-max, qwen4-35b-a3b, deployment form, tier, context, thinking effort, price, license and regional fit. Do NOT use for AI API/SDK mechanics, harnesses, evaluation infrastructure, inference routing or other families."
license: MIT
---

# Qwen model selection

## Scope and decision boundary

This skill covers Qwen identities, capabilities, service tiers, licensing and model selection. It does not cover API/SDK calls, routing operations, harnesses or evaluations.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| `qwen4-max` | Default hosted Qwen flagship: complex reasoning, coding, agents, image/video input | Hosted only; CNY list price 10 in / 30 out per 1M | [version](references/versions/qwen4-max.md) |
| `Qwen/Qwen4-35B-A3B` | Self-hosted or cheap hosted (`qwen4-35b-a3b`) multimodal MoE, 3B active, 1M native context | Apache-2.0; full 35B weights must be loaded | [version](references/versions/qwen4-35b-a3b.md) |
| `qwen3.8-flash` | Lowest-cost hosted tier ('Prioritize cost' on Model Studio) | Previous generation; no Qwen4 Flash was found | [version](references/versions/qwen3-8-flash.md) |
| `qwen3.8-max` | Existing Qwen3.8-Max workloads only | Superseded by `qwen4-max`; listed under Older models | [version](references/versions/qwen3-8-max.md) |
| `Qwen/Qwen3.8-27B` | Dense 27B vision-language checkpoint | Previous-generation open weights; 262K native, 1M via YaRN | [version](references/versions/qwen3-8-27b.md) |

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Qwen4 generation

Qwen4 was confirmed on Alibaba's own pages: Model Studio lists `qwen4-max-preview` (2026-11-11, retired 2026-11-25 and now routed to `qwen4-max`), `qwen4-max` (2026-11-16) and `qwen4-35b-a3b` (2026-12-04). The Qwen Hugging Face org published Qwen/Qwen4-35B-A3B and an FP8 variant on 2026-12-03. No qwen4-flash, qwen4-plus or larger open Qwen4 checkpoint was found on the pages inspected; do not invent them. Model Studio's own recommendation table pairs `qwen4-max` (quality), `qwen3.7-plus` (balanced) and `qwen3.8-flash` (cost).

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Hosted tier distinction

Qwen4-Max is the flagship with deep thinking on by default and low/high/xhigh effort. Flash remains the Qwen3.8 identity for cost-first work. Hosted Max has no downloadable weights; the open Qwen4 checkpoint is a separate, smaller model, not the same capability tier.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Thinking modes

Qwen4-Max: thinking on by default, effort low/high/xhigh (default high), default thinking budget 131,072 tokens. Qwen4-35B-A3B card: reasoning_effort xhigh/high (default)/low/off, with enable_thinking=False equal to off. Use the thinking-mode sampling defaults from the model page rather than generic ones.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Open checkpoints

Qwen4-35B-A3B: 35B total, 3B activated, hybrid Gated DeltaNet and Qwen Sparse Attention MoE, text/image/video input, 1,048,576 native context, Apache-2.0 per the card. Qwen3.8-27B is the previous-generation dense checkpoint, Apache-2.0, 262K native context with YaRN to 1M. Keep native and extended context distinct.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Other open checkpoints

The Qwen org also publishes Qwen/Qwen3.8-2.4T-A95B (repository created 2026-08-08, the large Qwen3.8 MoE) and Qwen/Qwen3.8-Flash-Next (2026-08-24, a multimodal MoE described as an early preview of the Qwen4 architecture), each with an FP8 repo. Both are tagged license `other`, not Apache-2.0: read the license file before use. They are not in this catalog; consider the 2.4T checkpoint only when the task needs a very large downloadable Qwen and the hardware exists.

> Source: https://github.com/QwenLM/Qwen3.8

> Source: https://github.com/QwenLM/Qwen4

> Source: https://huggingface.co/api/models?author=Qwen&sort=createdAt&direction=-1&limit=20

## Modality fit

Qwen4-Max and Qwen4-35B-A3B accept text, image and video and output text only. Qwen3.8-Flash is documented for multimodal input, reasoning and coding. No Qwen4 model here generates images; vision input does not imply image generation.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Price and region

Model Studio prices are CNY per 1M tokens and vary by region and deployment scope: qwen4-max 10/30 (Beijing and Global scopes) and 10.938/32.813 (Singapore International, US Virginia scope); qwen4-35b-a3b 0.4/2.4 (0.438/2.625 Singapore International); qwen3.8-flash 0.8/2.7 (1.094/3.427 regional); qwen3.8-max 12/36. Never present one region's rates as universal.

Prices checked 2026-12-25 (qwen4-max, qwen3.8-max and qwen3.8-flash in Beijing; other rates last read 2026-12-14): https://help.aliyun.com/en/model-studio/model-pricing

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## License boundary

Apache-2.0 applies to Qwen4-35B-A3B and Qwen3.8-27B as identified by their Hugging Face cards; other open Qwen repos can carry a different license. Hosted Max and Flash endpoints carry service terms only. The Model Studio page for qwen4-35b-a3b calls it open-source but names no license; the card is the authority.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Local deployment

Qwen4-35B-A3B needs the full weights in memory (57B parameters in BF16 per Safetensors metadata, including n-gram embeddings and MTP). An FP8 repo exists. The card lists SGLang, vLLM, TokenSpeed, llama.cpp, Ollama, Unsloth, mlx-vlm and LiteRT-LM. Benchmark any quantization separately.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Adoption evidence

Hugging Face likes and downloads (Qwen4-35B-A3B 9.39k likes, 290,818 downloads last month; Qwen3.8-27B 21.5k likes, 4.04M downloads last month) are engagement and distribution proxies only. Hosted endpoints have availability evidence but no comparable usage metric.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Lifecycle and older lines

Model Studio lists qwen3.8-max, qwen3.7 and earlier under Older models, 'no longer the first recommendation', without marking them retired. qwen4-max-preview is retired. Map existing qwen3.8-max usage to qwen4-max after retesting; the price drops from 12/36 to 10/30 in Beijing.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Selection workflow

Choose hosted or local first. For hosted quality, use qwen4-max; for cost, compare qwen3.8-flash and qwen4-35b-a3b on the same task set. For local, evaluate Qwen4-35B-A3B at native context before relying on long inputs.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Long input caveat

Large context does not guarantee accuracy throughout a long prompt. Test retrieval, conflicting references, output caps (input and output cannot both reach maximums) and billing on representative inputs.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Freshness

Snapshot is 2026-12-14; on 2026-12-25 the release list, the Qwen4-Max, Qwen3.8-Max and Qwen3.8-Flash (Beijing) prices, and the newest Hugging Face repos were rechecked, with no newer Qwen text model found. Reopen the exact Model Studio pages, pricing, release list and cards before stating current prices, IDs, lifecycle or license.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Official Vendor Sources
Cite and fetch only these domains for Qwen; anything else needs owner vetting.
- Vendor: Alibaba Cloud / Qwen team
- Domains: `help.aliyun.com`, `www.alibabacloud.com/help`, `qwen.ai`, `huggingface.co/Qwen`, `github.com/QwenLM`, `github.com/AlibabaCloud-Official`
- Key pages: https://help.aliyun.com/en/model-studio/privacy-notice, https://help.aliyun.com/en/model-studio/encrypted-access-to-model-inference, https://huggingface.co/Qwen/Qwen3.8-27B, https://github.com/QwenLM/Qwen3.8

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Alibaba Cloud Model Studio documents no PQC or TLS-version statement for its Qwen endpoints (privacy notice and encrypted-inference pages checked); its optional payload encryption is RSA + AES-GCM, classical. The downloadable 27B checkpoint inherits your serving stack.

- Always test the regional Model Studio endpoint you will use: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client); regions can differ.
- Always put the self-hosted 27B checkpoint behind a PQ-capable TLS terminator (OpenSSL 3.5+ proxy, Go 1.24+ proxy, or a cloud load balancer whose documented TLS policy offers hybrid ML-KEM; see the cloud-platforms skills) and keep the inference port off public networks; the model server's own TLS stack decides nothing once a proxy terminates.
- Always pin weights by revision and SHA-256 digest and verify before load; hashes survive quantum attack, but publisher signatures (including Sigstore-based OpenSSF `model-signing` [UNVERIFIED]) are classical today, so keep the digests to re-sign with ML-DSA when tooling ships [UNVERIFIED roadmap].

Sources: https://help.aliyun.com/en/model-studio/privacy-notice (fetched 2026-12-05); https://help.aliyun.com/en/model-studio/encrypted-access-to-model-inference (fetched 2026-12-05). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.


## Sources

- https://help.aliyun.com/en/model-studio/qwen4-max
- https://help.aliyun.com/en/model-studio/qwen4-35b-a3b
- https://help.aliyun.com/en/model-studio/text-generation-model/
- https://help.aliyun.com/en/model-studio/model-pricing
- https://help.aliyun.com/en/model-studio/newly-released-models
- https://qwen.ai/blog?id=qwen4-max
- https://huggingface.co/Qwen/Qwen4-35B-A3B
- https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B
- https://github.com/QwenLM/Qwen4
- https://github.com/QwenLM/Qwen3.8
- https://help.aliyun.com/en/model-studio/qwen3-8-max
- https://help.aliyun.com/en/model-studio/qwen3-8-flash
- https://help.aliyun.com/en/model-studio/list-models
- https://github.com/AlibabaCloud-Official/Qwen3.8-27B
- https://huggingface.co/Qwen/Qwen3.8-27B
- https://huggingface.co/api/models?author=Qwen&sort=createdAt&direction=-1&limit=20

Fetched: 2026-10-16
Re-verified 2026-12-14: https://help.aliyun.com/en/model-studio/qwen4-max, https://help.aliyun.com/en/model-studio/qwen4-35b-a3b, https://help.aliyun.com/en/model-studio/text-generation-model/, https://help.aliyun.com/en/model-studio/model-pricing, https://help.aliyun.com/en/model-studio/newly-released-models, https://qwen.ai/blog?id=qwen4-max, https://huggingface.co/Qwen/Qwen4-35B-A3B, https://huggingface.co/api/models/Qwen/Qwen4-35B-A3B, https://github.com/QwenLM/Qwen4, https://help.aliyun.com/en/model-studio/qwen3-8-max, https://help.aliyun.com/en/model-studio/qwen3-8-flash, https://huggingface.co/Qwen/Qwen3.8-27B
Re-verified 2026-12-25: https://help.aliyun.com/en/model-studio/model-pricing, https://help.aliyun.com/en/model-studio/newly-released-models (stored copy of 2026-12-24), https://huggingface.co/api/models?author=Qwen&sort=createdAt&direction=-1&limit=20 (stored copy of 2026-12-24), https://github.com/QwenLM/Qwen3.8, https://github.com/QwenLM/Qwen4

## Decision checks before selecting a Qwen tier

- Choose hosted service or downloadable weights before comparing tier names.
- For quality-first hosted work, default to qwen4-max and compare against qwen3.8-flash only when cost dominates.
- For local visual understanding, evaluate Qwen4-35B-A3B; do not assume Max or Flash weights are downloadable.
- Keep native context (Qwen4-35B 1,048,576; 27B 262K) distinct from YaRN extension.
- Check region-specific Model Studio prices and deployment scope; Beijing, Global and Singapore International differ.
- Pick the thinking effort deliberately; Qwen4-Max defaults to thinking on at high effort.
- Verify Apache-2.0 terms for a checkpoint from its model card.
- Do not imply hosted API terms apply to local inference.
- Benchmark full precision and quantized checkpoints separately.
- Replace qwen3.8-max with qwen4-max only after regression testing.
- Use provider claims as hypotheses for evaluation rather than general performance facts.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Claims to keep bounded

- Flash speed or price positioning is provider-described and needs workload verification.
- An HF engagement count is not production usage.
- Model Studio prices in one region do not apply to another.
- The qwen.ai Qwen4-Max blog page fetched returned only a headline; benchmark claims for it are unverified here.
- A newly-released-models entry marked Chinese mainland only conflicts with the multi-region model page; check the target region.
- An Apache-licensed checkpoint does not grant rights to closed hosted endpoints.
- Unknown adoption should not be reframed as low usage.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing

## Review checklist for a recommendation

- State hosted or local choice and exact model ID.
- Include chosen region and price conditions for hosted tiers.
- Keep native and extended context values separate.
- Check modality and runtime support on the selected endpoint.
- Use the first-party model card for license wording.
- Attach the source date to all changing facts.

> Source: https://help.aliyun.com/en/model-studio/qwen4-max

> Source: https://help.aliyun.com/en/model-studio/text-generation-model/

> Source: https://help.aliyun.com/en/model-studio/model-pricing
