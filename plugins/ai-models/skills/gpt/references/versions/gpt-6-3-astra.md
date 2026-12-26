# GPT-6.3 Astra

**Canonical ID:** `gpt-6.3-astra`  
**Family:** `gpt`  
**Provider:** OpenAI  
**Catalog snapshot:** 2026-12-14

## Identity and status

- Category: frontier.
- Status: current (flagship; "Latest" on the OpenAI models index).
- Release date: 2026-12-11.
- Availability: OpenAI API (Responses and Chat Completions; Batch; Responses accepts audio input); Google Cloud (model page lists `gpt-6.3-astra`); Amazon Bedrock and Microsoft Foundry: not established (no 6.3 entry found as of 2026-12-14).
- License: unknown.

This file records one distinct catalog identity. A product label, API endpoint, alias, regional endpoint, or serving profile does not become a second model unless the provider documents a separate underlying model identity.

> Source: https://developers.openai.com/api/docs/models/gpt-6.3-astra

## Capabilities and context

- Catalog capabilities: text, image, audio input, reasoning, coding, tools, vision, video understanding (video_read tool).
- Context/output limits: 1.05M tokens (922K max input); 128K max output; knowledge cutoff 2026-05-18.

These fields reflect the catalog snapshot. Unknown or missing values should stay unknown until a current provider source supplies them. Do not infer a capability from a family name or from another tier in this family.

> Source: https://developers.openai.com/api/docs/models/gpt-6.3-astra

## Price and availability conditions

$8 input / $0.40 cached / $10 cache write (30 min) or $20 (12 h) / $40 output per MTok (prompts <=272K); >272K: $16 / $0.80 / $20-$40 write / $60 output; Batch 50% ($4/$20); Fast 2x ($16/$80); Ultrafast not supported; Flex not supported (pricing page: Batch-only, no Flex)

Read this alongside the provider's current pricing page and model availability before making a deployment decision. Promotional prices, cached-token rates, long-context pricing, service tiers, regional surcharges and project eligibility can change the effective cost. No rate should be carried over from a sibling model.

> Source: https://developers.openai.com/api/docs/models/gpt-6.3-astra
> Source: https://developers.openai.com/api/docs/pricing.md

## Verified details

- Released 2026-12-11 per the OpenAI changelog (Responses and Chat Completions; Responses accepts audio directly). The model page states no release date.
- Self-description: "Our flagship model for your hardest projects"; a reasoning model for complex coding, visual design and research.
- Context 1,050,000; max input 922,000; max output 128,000; knowledge cutoff May 18, 2026; input text, image, audio; output text.
- Reasoning effort low, medium, high, xhigh, max; default not stated. Reasoning effort is omitted when persistent reasoning is used (beta, up to 24 hours per turn, Responses API only).
- Endpoints: Chat Completions, Responses, Batch. Not Realtime, Assistants, fine-tuning, image generation, Videos, speech or transcription. Fast mode supported; Ultrafast not supported.
- Tools in Responses: web search, `video_read`, file search, image generation, code interpreter, hosted shell, apply patch, skills, computer use, MCP, tool search.
- Standard $8 input / $0.40 cached / $40 output; cache writes $10 (30 min) and $20 (12 h); over 272K input the whole request bills $16 / $0.80 / $60. Batch half price; Fast 2x. Rate limits Build 5,000 RPM / 1M TPM, Launch 10,000 / 4M, Grow 15,000 / 40M.
- Conflict recorded: the pricing page says GPT-6.3 Astra, GPT-6.2 Astra and GPT-6.2 Sol rates apply only to the Batch API and that they do not support Flex, while the model page lists Chat Completions and Responses as supported endpoints. Flex support is not stated on the model page.
- Healthcare configuration `gpt-6.3-astra-healthcare` exists for eligible customers (changelog 2026-12-11); it is a configuration, not a separate catalog model.
- Not stated: data residency, snapshot IDs, deprecation notices, whether it replaces gpt-6.2-astra or gpt-6-astra.

Prices checked 2026-12-25: https://developers.openai.com/api/docs/pricing

> Source: https://developers.openai.com/api/docs/models/gpt-6.3-astra
> Source: https://developers.openai.com/api/docs/changelog
> Source: https://developers.openai.com/api/docs/pricing.md

## Cloud availability

- Google Cloud: the model page lists `gpt-6.3-astra` under cloud providers.
- Microsoft Foundry: no gpt-6.3-astra entry on the Azure models page as of its 2026-11-24 update (the page predates the release); status unknown.
- Amazon Bedrock: no ID found for gpt-6.3-astra; OpenAI's Bedrock guide does not mention it.

> Source: https://docs.cloud.google.com/vertex-ai/generative-ai/docs/partner-models/openai
> Source: https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure

## Adoption evidence

**Signal:** Unknown. No model-specific comparable public usage signal was established in the catalog.

**Scope and caveat:** No comparable official usage/adoption telemetry found in inspected sources.

The signal is evidence about the stated platform or reporting window only. It does not establish global preference, quality, active users, spend, or use outside the covered channel. Unknown means unavailable in the inspected evidence, not zero adoption.

> Source: https://developers.openai.com/api/docs/models

## Selection notes

**Catalog strengths:** OpenAI flagship for complex coding, visual design and research; cheaper than gpt-6-astra ($8/$40 vs $10/$50); Responses-only extras: audio input, `video_read` tool, persistent reasoning beta (up to 24 h per turn).

**Catalog limitations:** Release date is not on the model page (date from the OpenAI changelog); Reasoning effort low-max; default effort not stated; omit effort when using persistent reasoning; Pricing page calls it Batch-only/no Flex while the model page lists Chat Completions and Responses endpoints; text output only; no Ultrafast; no Realtime, fine-tuning or image generation.

Use this model when a representative workload demonstrates that its documented strengths matter enough to justify its price, availability constraints, and operating profile. Compare it with its nearest family alternative using the same prompts, context length, tools, latency target, and output budget. The family guide explains the selection branch; it does not replace workload testing.

> Source: https://developers.openai.com/api/docs/models/gpt-6.3-astra

## Sources

- https://developers.openai.com/api/docs/models/gpt-6.3-astra
- https://developers.openai.com/api/docs/changelog
- https://developers.openai.com/api/docs/pricing.md
- https://developers.openai.com/api/docs/models

Fetched: 2026-12-14 UTC.
Re-verified 2026-12-25: https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/models, https://developers.openai.com/api/docs/models/gpt-6.3-astra, https://developers.openai.com/api/docs/changelog (price and lifecycle check; stored copies dated 2026-12-23/24).
