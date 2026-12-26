# GPT-5.5

Prices checked (this file, unless noted) 2026-12-25: https://developers.openai.com/api/docs/pricing

**Canonical ID:** `gpt-5.5`  
**Family:** `gpt`  
**Provider:** OpenAI  
**Catalog snapshot:** 2026-11-13

## Identity and status

- Category: frontier.
- Status: current/API (listed under More models; no deprecation).
- Release date: 2026-04-23.
- Availability: Responses API; Chat Completions API; Codex.
- License: unknown.

This file records one distinct catalog identity. A product label, API endpoint, alias, regional endpoint, or serving profile does not become a second model unless the provider documents a separate underlying model identity.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Capabilities and context

- Catalog capabilities: text, image, reasoning, coding, research, tool use, computer use.
- Context/output limits: 1M tokens on launch page.

These fields reflect the catalog snapshot. Unknown or missing values should stay unknown until a current provider source supplies them. Do not infer a capability from a family name or from another tier in this family.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Price and availability conditions

$5 input / $0.50 cached / $30 output per MTok (Standard, prompts <=272K)

Read this alongside the provider's current pricing page and model availability before making a deployment decision. Promotional prices, cached-token rates, long-context pricing, service tiers, regional surcharges and project eligibility can change the effective cost. No rate should be carried over from a sibling model.

> Source: https://developers.openai.com/api/docs/pricing.md

## Verified details as of 2026-11-13

- Standard price per MTok (prompts up to 272K): $5 input, $0.50 cached, $30 output, matching the launch price.
- Listed under "More models" on the OpenAI models index; no deprecation row.

> Source: https://developers.openai.com/api/docs/pricing.md
> Source: https://developers.openai.com/api/docs/models/all
> Source: https://developers.openai.com/api/docs/deprecations

## Adoption evidence

**Signal:** Unknown. No model-specific comparable public usage signal was established in the catalog.

**Scope and caveat:** No comparable official usage/adoption telemetry found in inspected sources.

The signal is evidence about the stated platform or reporting window only. It does not establish global preference, quality, active users, spend, or use outside the covered channel. Unknown means unavailable in the inspected evidence, not zero adoption.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Selection notes

**Catalog strengths:** Agentic coding, research, data analysis, documents, tool use.

**Catalog limitations:** Price and snapshot can change; benchmark figures are task-specific.

Use this model when a representative workload demonstrates that its documented strengths matter enough to justify its price, availability constraints, and operating profile. Compare it with its nearest family alternative using the same prompts, context length, tools, latency target, and output budget. The family guide explains the selection branch; it does not replace workload testing.

> Source: https://openai.com/index/introducing-gpt-5-5/

## Changes since the 2026-11-13 snapshot (re-verified 2026-12-14)

- Model page unchanged: $5 / $0.50 / $30, over 272K 2x input and 1.5x output, 1,050,000 context, 128K max output, cutoff Dec 1, 2025; no deprecation notice and no replacement statement.
- Pricing page: Batch/Flex $2.50/$15, Fast $12.50/$75.
- gpt-5.5-cyber-preview (a separate specialist ID) shuts down 2027-02-01; gpt-5.5 itself has no deprecation row.

> Source: https://developers.openai.com/api/docs/models/gpt-5.5
> Source: https://developers.openai.com/api/docs/pricing.md
> Source: https://developers.openai.com/api/docs/deprecations

## Sources

- https://openai.com/index/introducing-gpt-5-5/
- https://developers.openai.com/api/docs/pricing.md
- https://developers.openai.com/api/docs/models/all
- https://developers.openai.com/api/docs/deprecations

Fetched: 2026-11-13 UTC.
Re-verified 2026-12-14: https://developers.openai.com/api/docs/models/gpt-5.5, https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/models
Re-verified 2026-12-25: https://developers.openai.com/api/docs/pricing.md, https://developers.openai.com/api/docs/deprecations, https://developers.openai.com/api/docs/models (price and lifecycle check; stored copies dated 2026-12-23/24).
