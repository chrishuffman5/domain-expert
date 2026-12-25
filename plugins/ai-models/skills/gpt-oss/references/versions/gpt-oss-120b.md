# gpt-oss-120b

**Canonical ID:** `gpt-oss-120b`  
**Family:** `gpt-oss`  
**Provider:** OpenAI  
**Catalog snapshot:** 2026-11-13

## Identity and status

- Category: open-weight.
- Status: released; weights available.
- Release date: 2025-08-05.
- Availability: Weights via official Hugging Face (`openai/gpt-oss-120b`); self-hosted deployment; OpenAI API model page lists Responses and Batch endpoints; no price listed; Amazon Bedrock `openai.gpt-oss-120b`; Microsoft Foundry (Preview; requires a Foundry project, managed compute).
- License: Apache-2.0 (subject to OpenAI usage policy).

This file records one distinct catalog identity. A product label, API endpoint, alias, regional endpoint, or serving profile does not become a second model unless the provider documents a separate underlying model identity.

> Source: https://openai.com/index/introducing-gpt-oss/

## Capabilities and context

- Catalog capabilities: text, reasoning, coding, tool use, local inference.
- Context/output limits: 131,072 tokens context and max output (OpenAI model page; 128K in release post); knowledge cutoff 2024-06-01.

These fields reflect the catalog snapshot. Unknown or missing values should stay unknown until a current provider source supplies them. Do not infer a capability from a family name or from another tier in this family.

> Source: https://openai.com/index/introducing-gpt-oss/

## Price and availability conditions

No OpenAI hosted API price; self-host compute costs vary

Read this alongside the provider's current pricing page and model availability before making a deployment decision. Promotional prices, cached-token rates, long-context pricing, service tiers, regional surcharges and project eligibility can change the effective cost. No rate should be carried over from a sibling model.

> Source: https://openai.com/index/introducing-gpt-oss/

## Verified details as of 2026-11-13

- No newer gpt-oss model was found; gpt-oss-120b is unchanged. Listed under "Open-weight models" on the OpenAI models index with no deprecation row.
- OpenAI model page: Apache 2.0; 117B total / 5.1B active parameters; 131,072-token context and max output; knowledge cutoff 2024-06-01; text only; reasoning effort low/medium/high; Responses and Batch are the only OpenAI API endpoints listed; no price listed. Hugging Face repo `openai/gpt-oss-120b`.
- Amazon Bedrock: `openai.gpt-oss-120b`.
- Microsoft Foundry: Preview; 120b needs a Foundry project; managed compute.
- Google Cloud Vertex AI partner-model page does not mention gpt-oss.

> Source: https://developers.openai.com/api/docs/models/gpt-oss-120b
> Source: https://developers.openai.com/api/docs/models/all
> Source: https://developers.openai.com/api/docs/deprecations
> Source: https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure
> Source: https://docs.cloud.google.com/vertex-ai/generative-ai/docs/partner-models/openai

## Adoption evidence

**Signal:** Unknown. No model-specific comparable public usage signal was established in the catalog.

**Scope and caveat:** No comparable official usage/adoption telemetry found in inspected sources.

The signal is evidence about the stated platform or reporting window only. It does not establish global preference, quality, active users, spend, or use outside the covered channel. Unknown means unavailable in the inspected evidence, not zero adoption.

> Source: https://openai.com/index/introducing-gpt-oss/

## Selection notes

**Catalog strengths:** 117B total / 5.1B active parameters; near-parity with o4-mini on core reasoning benchmarks.

**Catalog limitations:** Requires substantial local infrastructure; English-focused, text-only training; output behavior can differ from hosted APIs.

Use this model when a representative workload demonstrates that its documented strengths matter enough to justify its price, availability constraints, and operating profile. Compare it with its nearest family alternative using the same prompts, context length, tools, latency target, and output budget. The family guide explains the selection branch; it does not replace workload testing.

> Source: https://openai.com/index/introducing-gpt-oss/

## Changes since the 2026-11-13 snapshot (re-verified 2026-12-14)

- No newer gpt-oss release found: the Hugging Face `openai` organization lists only gpt-oss-120b and gpt-oss-20b (last updated Aug 26, 2025) plus the gpt-oss-safeguard-120b / gpt-oss-safeguard-20b safety-reasoning derivatives (Oct 29, 2025 and Jan 14); the OpenAI changelog has no gpt-oss entry after 2025-10-29; the OpenAI models index and deprecations page do not mention gpt-oss.
- Hugging Face model page: license apache-2.0; 117B total / 5.1B active; fits a single 80GB GPU (H100 / MI300X); fine-tunable on a single H100 node; 1,820,930 downloads last month; 5.51k likes; no deprecation or new-version notice. Requires the harmony format; reasoning effort low/medium/high.
- OpenAI model page: 131,072 context and max output, cutoff June 1, 2024, Responses and Batch endpoints only (no Chat Completions), no price listed, Apache 2.0, no deprecation notice; rate limits for the Build, Launch and Grow tiers are listed as 0 (the weights are meant to be self-hosted or used through a cloud provider).
- Adoption: reclassified from unknown to `proxy` using the Hugging Face download counter (a distribution request count, not unique users).

> Source: https://huggingface.co/openai/gpt-oss-120b
> Source: https://developers.openai.com/api/docs/models/gpt-oss-120b
> Source: https://huggingface.co/openai

## Sources

- https://openai.com/index/introducing-gpt-oss/
- https://developers.openai.com/api/docs/models/gpt-oss-120b
- https://learn.microsoft.com/en-us/azure/foundry/foundry-models/concepts/models-sold-directly-by-azure
- https://developers.openai.com/api/docs/models/all
- https://developers.openai.com/api/docs/deprecations
- https://docs.cloud.google.com/vertex-ai/generative-ai/docs/partner-models/openai

Fetched: 2026-11-13 UTC.
Re-verified 2026-12-14: https://huggingface.co/openai/gpt-oss-120b, https://developers.openai.com/api/docs/models/gpt-oss-120b, https://huggingface.co/openai, https://developers.openai.com/api/docs/changelog, https://developers.openai.com/api/docs/models, https://developers.openai.com/api/docs/deprecations
