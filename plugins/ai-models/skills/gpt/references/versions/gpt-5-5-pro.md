# GPT-5.5 Pro

Prices checked (this file, unless noted) 2026-12-25: https://developers.openai.com/api/docs/pricing

**Canonical ID:** `gpt-5.5-pro`  
**Family:** `gpt`  
**Provider:** OpenAI  
**Catalog snapshot:** 2026-11-13

## Identity and status

- Category: reasoning.
- Status: current/API (listed under More models; no deprecation).
- Release date: 2026-04-23.
- Availability: Responses API; Chat Completions API.
- License: unknown.

This file records one distinct catalog identity. A product label, API endpoint, alias, regional endpoint, or serving profile does not become a second model unless the provider documents a separate underlying model identity.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Capabilities and context

- Catalog capabilities: text, image, extended reasoning, complex work.
- Context/output limits: unknown.

These fields reflect the catalog snapshot. Unknown or missing values should stay unknown until a current provider source supplies them. Do not infer a capability from a family name or from another tier in this family.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Price and availability conditions

$30 input / $180 output per MTok (Standard, prompts <=272K; no cached rate listed)

Read this alongside the provider's current pricing page and model availability before making a deployment decision. Promotional prices, cached-token rates, long-context pricing, service tiers, regional surcharges and project eligibility can change the effective cost. No rate should be carried over from a sibling model.

> Source: https://developers.openai.com/api/docs/pricing.md

## Verified details as of 2026-11-13

- Standard price per MTok (prompts up to 272K): $30 input, $180 output; no cached rate listed.
- Listed under "More models" on the OpenAI models index; no deprecation row. Context was not established in the inspected sources.

> Source: https://developers.openai.com/api/docs/pricing.md
> Source: https://developers.openai.com/api/docs/models/all
> Source: https://developers.openai.com/api/docs/deprecations

## Adoption evidence

**Signal:** Unknown. No model-specific comparable public usage signal was established in the catalog.

**Scope and caveat:** No comparable official usage/adoption telemetry found in inspected sources.

The signal is evidence about the stated platform or reporting window only. It does not establish global preference, quality, active users, spend, or use outside the covered channel. Unknown means unavailable in the inspected evidence, not zero adoption.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Selection notes

**Catalog strengths:** Higher-accuracy work on harder problems.

**Catalog limitations:** Much higher token price; launch page gives no separate context figure.

Use this model when a representative workload demonstrates that its documented strengths matter enough to justify its price, availability constraints, and operating profile. Compare it with its nearest family alternative using the same prompts, context length, tools, latency target, and output budget. The family guide explains the selection branch; it does not replace workload testing.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Changes since the 2026-11-13 snapshot (re-verified 2026-12-14)

- Pricing page (2026-12-14) unchanged: $30 input / $180 output, over 272K $60 / $270, Batch/Flex $15/$90, no cached rate and no Fast rate listed. The model page was not re-fetched.
- No deprecation row.

> Source: https://developers.openai.com/api/docs/pricing.md
> Source: https://developers.openai.com/api/docs/deprecations
> Source: https://developers.openai.com/api/docs/models

## Sources

- https://openai.com/index/introducing-gpt-5-5/
- https://developers.openai.com/api/docs/pricing.md
- https://developers.openai.com/api/docs/models/all
- https://developers.openai.com/api/docs/deprecations

Fetched: 2026-11-13 UTC.
Re-verified 2026-12-14: https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/models
Re-verified 2026-12-25: https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/models (price and lifecycle check; stored copies dated 2026-12-23/24).
