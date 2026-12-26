# GPT-6.2 Sol

Prices checked (this file, unless noted) 2026-12-25: https://developers.openai.com/api/docs/pricing

**Canonical ID:** `gpt-6.2-sol`  
**Family:** `gpt`  
**Provider:** OpenAI  
**Catalog snapshot:** 2026-12-14

## Identity and status

- Category: frontier.
- Status: current ("go-to for everyday work" on the OpenAI models index; model-selection guide names it the default starting point as of 2026-12-14).
- Release date: 2026-11-17.
- Availability: OpenAI API (Chat Completions, Responses, Batch; tool calling requires Responses); Microsoft Foundry (`gpt-6.2-sol`, version 2026-11-17, per the Azure models page); Google Cloud (model page lists `gpt-6.2-sol`); Amazon Bedrock: no ID found.
- License: unknown.

This file records one distinct catalog identity. A product label, API endpoint, alias, regional endpoint, or serving profile does not become a second model unless the provider documents a separate underlying model identity.

> Source: https://developers.openai.com/api/docs/models/gpt-6.2-sol

## Capabilities and context

- Catalog capabilities: text, image, reasoning, coding, tools, multilingual, vision.
- Context/output limits: 1.05M tokens (922K max input); 128K max output; knowledge cutoff 2026-06-01 (OpenAI; Azure lists July 2026).

These fields reflect the catalog snapshot. Unknown or missing values should stay unknown until a current provider source supplies them. Do not infer a capability from a family name or from another tier in this family.

> Source: https://developers.openai.com/api/docs/models/gpt-6.2-sol

## Price and availability conditions

$2 input / $0.10 cached / $2.50 cache write (30 min) or $5 (12 h) / $10 output per MTok (prompts <=272K); >272K: $4 / $0.20 / $15 output; Batch 50% ($1/$5); Fast 2x ($4/$20); Ultrafast 3x Standard ($6/$30) through 2027-02-28 then 6x from 2027-03-01 (Pacific); Flex not supported; background 2-hour/8-hour windows 30%/40% below Standard (beta)

Read this alongside the provider's current pricing page and model availability before making a deployment decision. Promotional prices, cached-token rates, long-context pricing, service tiers, regional surcharges and project eligibility can change the effective cost. No rate should be carried over from a sibling model.

> Source: https://developers.openai.com/api/docs/models/gpt-6.2-sol
> Source: https://developers.openai.com/api/docs/pricing.md

## Verified details

- Released 2026-11-17 together with gpt-6.2-astra (OpenAI changelog). The model page states no release date.
- Self-description: "Our go-to model for everyday work, from coding to powering agents at scale." Tool calling requires the Responses API; the release changed reasoning preservation when editing a conversation prefix and how `instructions` is handled.
- Context 1,050,000; max input 922,000; max output 128,000; knowledge cutoff Jun 01, 2026 (OpenAI model page) vs July 2026 (Azure models page): conflict recorded. Input text and image, output text.
- The API rejects effort `none`; the model page does not list the other levels or the default.
- Endpoints: Chat Completions, Responses, Batch. Responses features include web search, computer use and the Multi-agent beta (delegating work to subagents).
- Standard $2 / $0.10 / $10; cache writes $2.50 (30 min) and $5 (12 h); over 272K input rates double and output is 1.5x. Batch 50%; Fast 2x; Ultrafast 3x Standard through Feb 28, 2027 and 6x from Mar 1, 2027 (Pacific time).
- Conflict recorded: the pricing page says its rates apply only to the Batch API and that Flex is unsupported; the model page lists Chat Completions and Responses endpoints.
- The deprecations page names gpt-6.2-sol as the replacement for gpt-5, gpt-5-2025-08-07, gpt-5-pro, o3 and o3-pro (shutdown 2026-12-11; the page lists them under Past deprecations on 2026-12-24), and for gpt-5.3-codex and gpt-5.1 (shutdown 2027-04-01). Healthcare configuration `gpt-6.2-sol-healthcare` exists (changelog 2026-11-24).

> Source: https://developers.openai.com/api/docs/models/gpt-6.2-sol
> Source: https://developers.openai.com/api/docs/changelog
> Source: https://developers.openai.com/api/docs/pricing.md

## Cloud availability

- Microsoft Foundry: `gpt-6.2-sol` version 2026-11-17 on the Azure models page (page updated 2026-11-24; read via the 2026-12-14 corpus, not re-fetched in this pass).
- Google Cloud: the model page lists `gpt-6.2-sol`.
- Amazon Bedrock: no ID found; OpenAI's Bedrock guide does not mention 6.2.

> Source: https://docs.cloud.google.com/vertex-ai/generative-ai/docs/partner-models/openai
> Source: https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure

## Adoption evidence

**Signal:** Unknown. No model-specific comparable public usage signal was established in the catalog.

**Scope and caveat:** No comparable official usage/adoption telemetry found in inspected sources.

The signal is evidence about the stated platform or reporting window only. It does not establish global preference, quality, active users, spend, or use outside the covered channel. Unknown means unavailable in the inspected evidence, not zero adoption.

> Source: https://developers.openai.com/api/docs/models

## Selection notes

**Catalog strengths:** Go-to model for everyday coding and agents at scale at $2/$10; OpenAI recommends the GPT-6.2 family for production (changelog 2026-11-24); Named replacement for gpt-5, gpt-5-pro, o3 and o3-pro (shutdown 2026-12-11; pro variants via `reasoning.mode: pro`).

**Catalog limitations:** API rejects reasoning effort `none`; other effort levels and the default are not stated on the model page; Pricing page marks it Batch-only/no Flex while the model page lists Chat/Responses/Batch; Cutoff conflict: OpenAI Jun 1, 2026 vs Azure July 2026; text and image input only.

Use this model when a representative workload demonstrates that its documented strengths matter enough to justify its price, availability constraints, and operating profile. Compare it with its nearest family alternative using the same prompts, context length, tools, latency target, and output budget. The family guide explains the selection branch; it does not replace workload testing.

> Source: https://developers.openai.com/api/docs/models/gpt-6.2-sol

## Sources

- https://developers.openai.com/api/docs/models/gpt-6.2-sol
- https://developers.openai.com/api/docs/changelog
- https://developers.openai.com/api/docs/pricing.md
- https://developers.openai.com/api/docs/deprecations
- https://developers.openai.com/api/docs/models
- https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure

Fetched: 2026-12-14 UTC.
Re-verified 2026-12-25: https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/models (price and lifecycle check; stored copies dated 2026-12-23/24).
