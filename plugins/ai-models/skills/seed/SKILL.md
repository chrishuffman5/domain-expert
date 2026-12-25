---
name: seed
description: "ByteDance Seed selection across hosted Seed2.1 Pro (doubao-seed-2-1-pro-260915 and older 260628), Seed2.1 Turbo regional endpoints and Seed-OSS-36B-Instruct weights. Use for Doubao Seed 2.1, doubao-seed-evolving, modality, 1024K vs 256K context, local versus hosted, market-specific IDs and terms. Do NOT use for AI API/SDK mechanics, harnesses, evaluation infrastructure, inference routing, or other families."
license: MIT
---

# Seed model selection

## Scope and decision boundary

This skill covers model identity, model-level capability, lifecycle, regional endpoints, licenses and task fit. It excludes API implementation, harnesses, evaluation and cross-family routing.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Model routing table

| Model | Choose it for | Key constraint | Reference |
|---|---|---|---|
| Seed2.1 Pro — `doubao-seed-2-1-pro-260915` | Default Pro: complex agent, code, office work with 1024K context | Volcano Engine (Mainland) ID; price not captured | [version](references/versions/doubao-seed-2-1-pro-260915.md) |
| Seed2.1 Pro — `doubao-seed-2-1-pro-260628` | Existing deployments pinned to the June snapshot | Superseded; 256K context | [version](references/versions/doubao-seed-2-1-pro-260628.md) |
| Seed2.1 Turbo — `dola-seed-2-1-turbo-260628` | Hosted Turbo service tier | BytePlus ID; service-specific rates | [version](references/versions/dola-seed-2-1-turbo-260628.md) |
| `ByteDance-Seed/Seed-OSS-36B-Instruct` | Local instruction, code, math and agent research | Older weights; confirm numeric limits | [version](references/versions/seed-oss-36b-instruct.md) |

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Hosted tiers

Volcano Engine's catalog (checked 2026-12-14) now recommends `doubao-seed-2-1-pro-260915` and `doubao-seed-2-1-lite-260915` (both 1024K context, 256K max output) plus a rolling `doubao-seed-evolving` (1024K, described as a rapid-iteration model, no date suffix; not catalogued here because release date and price are not stated). `doubao-seed-2-1-turbo-260628` (256K) remains recommended; `doubao-seed-2-1-pro-260628` is listed under More models; `doubao-seed-2-0-pro-260215` is marked going offline. Always pin dated IDs for reproducibility and avoid `doubao-seed-evolving` where behavior must stay fixed.

Pro is positioned for complex or high-value tasks. Turbo is a distinct endpoint tier; verify actual pricing and performance before assuming it is faster or cheaper. Keep these identities separate.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Regional identity

Volcano Engine’s Pro ID is `doubao-seed-2-1-pro-260915` (earlier `doubao-seed-2-1-pro-260628`); BytePlus ModelArk lists `dola-seed-2-1-turbo-260628`. Product names differ by market and plan. Use the exact ID documented by the service that will host the request.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Capability fit

Seed2.1 is positioned for agentic productivity, coding, reasoning, visual and video understanding. Benchmarks on the official page are provider-reported. Test Chinese/English language mix, file types, image/video and tool sequences relevant to the workload.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Context and price

Catalog evidence records 1024K context for Pro 260915 and 256K for Pro 260628 and Turbo, with Turbo’s ModelArk record also listing input/output ceilings. Rates depend on region and prompt length; coding plan and API charges can differ. Confirm whether reasoning tokens count toward output.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Open checkpoint

Seed-OSS-36B-Instruct is the instruction-tuned 36B option for local assistant-style work. The catalog records Apache-2.0 terms from official release and model card. No current hosted API endpoint is established.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Serving needs

A 36B checkpoint still requires meaningful GPU memory and compute. Confirm model-card context, runtime, precision and hardware before planning. Do not apply hosted Seed2.1 prices to local OSS inference.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Adoption evidence

Hugging Face likes/discussions are repository-engagement proxies. Product launch and model listings indicate distribution and availability, not quantified use.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Lifecycle hygiene

Keep Pro and Turbo distinct. Determine if endpoint is a fixed dated snapshot or rolling name. Recheck region and product-level status whenever changing model ID.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Selection workflow

Clarify hosted versus local, target service and region, task modality and price envelope. Verify exact endpoint, context and terms. For local use Instruct, then check weight license, model card, runtime and compute.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Migration and reliability

Keep a task-specific quality test set and rerun it when the underlying snapshot changes. Provider benchmark results do not predict every workload or language. Validate model behavior on real agent traces.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Freshness

Facts were captured on 2026-10-16 and re-verified on 2026-12-14 (Volcano Engine catalog only). On 2026-12-25 the BytePlus model list again showed `dola-seed-2-1-turbo-260628` (256K context and output) and the Seed site showed Seed2.1 as the newest general line; Volcano Engine, Hugging Face and all prices were not re-checked that day. Recheck ByteDance, Volcano Engine, BytePlus and Hugging Face sources before stating current price, ID, context, availability or license.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

## Official Vendor Sources
Cite and fetch only these domains for Seed; anything else needs owner vetting.
- Vendor: ByteDance (Seed team; Volcano Engine in China, BytePlus internationally)
- Domains: `seed.bytedance.com`, `www.volcengine.com`, `docs.volcengine.com`, `ai.byteplus.com`, `research.doubao.com`, `huggingface.co/ByteDance-Seed`
- Key pages: https://seed.bytedance.com/en/models, https://www.volcengine.com/docs/6360/1381349, https://huggingface.co/ByteDance-Seed/Seed-OSS-36B-Instruct, https://ai.byteplus.com/ark/region:ap-southeast-1/docs/model-list

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Volcano Engine's Ark security write-up names HTTPS, mTLS and per-instance session encryption but no PQC; BytePlus ModelArk was not checked and has no known PQC statement [UNVERIFIED]. Seed-OSS-36B-Instruct weights inherit your serving stack.

- Always test each market endpoint separately (Volcano Engine and BytePlus are distinct hosts): `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
- Always put self-hosted Seed-OSS-36B behind a PQ-capable TLS terminator (OpenSSL 3.5+ proxy, Go 1.24+ proxy, or a cloud load balancer whose documented TLS policy offers hybrid ML-KEM; see the cloud-platforms skills) and keep the inference port off public networks; the model server's own TLS stack decides nothing once a proxy terminates.
- Always verify Seed-OSS shards against the pinned Hugging Face revision digests; no PQ signing exists for them [UNVERIFIED].

Sources: https://www.volcengine.com/docs/6360/1381349 (redirects to docs.volcengine.com; fetched 2026-12-05). Last verified: 2026-12-05.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.


## Sources

- https://seed.bytedance.com/en/seed2_1
- https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity
- https://seed.bytedance.com/en/blog/seed-2-0-official-launch
- https://seed.bytedance.com/en/models
- https://seed.bytedance.com/en/seed_model_portfolio
- https://www.volcengine.com/article/2608790
- https://ai.byteplus.com/ark/region:ap-southeast-1/docs/model-list
- https://ai.byteplus.com/ark/region:ap-southeast-1/docs/model-pricing
- https://ai.byteplus.com/ark/region:ap-southeast-1/docs/quick-start
- https://seed.bytedance.com/en/blog/seed-oss-open-source-models-release
- https://huggingface.co/ByteDance-Seed/Seed-OSS-36B-Instruct
- https://research.doubao.com/en/models
- https://docs.volcengine.com/docs/82379/1330310
- https://docs.volcengine.com/docs/82379/1544106
- https://docs.volcengine.com/docs/82379/1159177

Fetched: 2026-10-16
Re-verified 2026-12-14: https://docs.volcengine.com/docs/82379/1330310, https://docs.volcengine.com/docs/82379/1544106 (pricing figures not rendered), https://docs.volcengine.com/docs/82379/1159177, https://huggingface.co/ByteDance-Seed (no newer open-weight release; Seed-OSS unchanged)
## Decision checks before selecting a Seed model

- Ask which product and region will serve the hosted model.
- Use the exact endpoint ID listed by the target provider.
- Keep Pro and Turbo separate rather than assuming a naming alias.
- Prefer `doubao-seed-2-1-pro-260915` over 260628 for new Mainland work; confirm CNY tiered price on the live pricing page.
- Confirm which tariff applies to the user’s product or coding plan.
- Check whether context includes reasoning tokens in the selected service.
- Use Pro for complex tasks only where its quality merits the tariff.
- Validate a presumed Turbo efficiency advantage with current evidence.
- For local assistant work, start with OSS-36B-Instruct rather than the base checkpoint.
- Check the card for numeric context and runtime details before sizing a deployment.
- Keep hosted service prices separate from local compute costs.
- Review the exact Apache-2.0 source before redistribution.
- Retest whenever the dated snapshot or regional ID changes.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

> Source: https://seed.bytedance.com/en/models

## Claims to keep bounded

- Provider-published benchmarks are not independent confirmation.
- Launch on a consumer product demonstrates distribution, not measured use.
- Hugging Face likes are engagement signals, not active deployments.
- Pro and Turbo names alone do not establish comparative latency.
- One market’s ID cannot be assumed to work in another market.
- Hosted context limits do not establish the OSS checkpoint context.
- Apache-2.0 for OSS does not apply to hosted Seed2.1 service terms.
- Instruction tuning makes Instruct more assistant-oriented than Base; it does not prove quality for every task.
- Video understanding should be validated on the selected service and content type.
- Unknown current API support for OSS must stay unknown.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

> Source: https://seed.bytedance.com/en/models

## Review checklist for a recommendation

- Record provider product, deployment region, and exact model ID.
- Compare Pro and Turbo on the workload and the current regional tariff.
- State whether the model is hosted or downloadable.
- Confirm language, modality, context, and output conditions.
- Use Instruct for assistant tasks unless there is a specific fine-tuning need.
- Check weight license and hosting rights independently.
- Test migration against realistic agent traces.
- Attribute adoption and benchmark statements to their sources.

> Source: https://seed.bytedance.com/en/seed2_1

> Source: https://seed.bytedance.com/en/blog/seed2-1-officially-released-advancing-ai-productivity

> Source: https://seed.bytedance.com/en/blog/seed-2-0-official-launch

> Source: https://seed.bytedance.com/en/models
Re-verified 2026-12-25: https://ai.byteplus.com/ark/region:ap-southeast-1/docs/model-list ; https://seed.bytedance.com/en/models
