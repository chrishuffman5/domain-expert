# Gemini 3.5 Flash-Lite

Prices checked (this file, unless noted) 2026-12-26: https://aistudio.google.com/docs/pricing

Canonical model ID: `gemini-3.5-flash-lite`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: low-cost, high-volume, agentic.
- Status: stable.
- Release: unknown (not stated on the model page; Vertex lists GA Jul 21 2026 per the 2026-12-14 corpus).
- License/serving model: proprietary hosted model.
- Availability: Gemini API, Google AI Studio.

> Source: https://ai.google.dev/gemini-api/docs/models.md

## Canonical ID, version and aliases

- Canonical API/model identifier recorded by this catalog: `gemini-3.5-flash-lite`.
- No alternate alias or pinned snapshot identifier is recorded in this catalog entry.
- If a deployment interface presents a different profile, regional route, or alias, verify it against that platform’s current model list before substituting it; aliases can have distinct lifecycle and billing.

> Source: https://ai.google.dev/gemini-api/docs/models.md

## Context and capabilities

- Context/output: unknown in inspected model detail.
- Documented capabilities:
- high-volume agentic tasks
- translation
- simple data processing
- multimodal input

> Source: https://ai.google.dev/gemini-api/docs/models.md

## Price and billing conditions

- Catalog price: $0.30/1M input, $2.50/1M output, caching $0.03 (Gemini API paid tier as displayed; modality/tiers vary).
- Treat rates as provider- and tier-specific; modality, region, cache, batch, long-context, and contract modifiers may apply. Confirm current terms before budgeting.

> Source: https://ai.google.dev/gemini-api/docs/pricing.md

## Selection tradeoffs

### Strengths
- cost efficient high-volume processing; suitable when latency/cost outweigh maximum reasoning quality

### Limitations and unknowns
- not intended as default for hard reasoning; validate quality on task-specific evals

- Adoption evidence: Unknown; no comparable public usage/adoption metric inspected.
- Scope/date: Gemini API / 2026-10-16.
- Do not infer zero use from unknown public telemetry or compare unlike proxies as a shared rank.

> Source: https://ai.google.dev/gemini-api/docs/models.md

## Lifecycle and verification

- Recheck the provider’s current status before new deployment or a migration; catalog status is a research snapshot, not a service guarantee.
- Validate the exact model ID, access scope, context/output caps, pricing tier, and retirement schedule on the platform that will serve requests.
- This reference describes model identity and selection. Integration procedures belong to the `ai` plugin.

> Source: https://ai.google.dev/gemini-api/docs/pricing.md

## Changes since the 2026-11-13 snapshot (re-verified 2026-12-14)

- Model page: 1,048,576 input / 65,536 output, text/image/video/audio/PDF input, thinking supported, latest update July 2026, no deprecation notice; knowledge cutoff not stated.
- Pricing confirmed: Standard $0.30/$2.50 (cache $0.03 + $1.00 per 1M tokens/hour storage), Batch $0.15/$1.25, Flex $0.15/$1.25, Priority $0.54/$4.50; free tier on Standard, Batch and Priority.
- gemini-2.5-flash requests route to gemini-3.5-flash-lite from 2026-12-01 (changelog).

> Source: https://aistudio.google.com/docs/models/gemini-3.5-flash-lite
> Source: https://aistudio.google.com/docs/models
> Source: https://aistudio.google.com/docs/pricing

## Sources

- https://ai.google.dev/gemini-api/docs/models.md
- https://ai.google.dev/gemini-api/docs/pricing.md
- https://aistudio.google.com/docs/changelog
- https://aistudio.google.com/docs/deprecations

Fetched: 2026-10-16
Re-verified 2026-12-14: https://aistudio.google.com/docs/models/gemini-3.5-flash-lite, https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/pricing, https://aistudio.google.com/docs/changelog, https://aistudio.google.com/docs/deprecations
