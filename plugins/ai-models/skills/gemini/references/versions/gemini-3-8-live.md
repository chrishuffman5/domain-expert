# Gemini 3.8 Live

Prices checked (this file, unless noted) 2026-12-26: https://aistudio.google.com/docs/pricing

Canonical model ID: `gemini-3.8-live`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: audio, real-time, voice-agent.
- Status: stable.
- Release: 2026-09-15.
- License/serving model: proprietary hosted model.
- Availability: Gemini API Live API, Google AI Studio.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live

## Canonical ID, version and aliases

- Canonical API/model identifier recorded by this catalog: `gemini-3.8-live`.
- No alternate alias or pinned snapshot identifier is recorded in this catalog entry.
- If a deployment interface presents a different profile, regional route, or alias, verify it against that platform’s current model list before substituting it; aliases can have distinct lifecycle and billing.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live

## Context and capabilities

- Context/output: 131,072 input tokens; 65,536 output tokens.
- Documented capabilities:
- streaming audio/video input
- text and audio output
- asynchronous function calling
- interleaved reasoning

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live

## Price and billing conditions

- Catalog price: paid $0.75/1M text input, $3.00 audio input ($0.005/min), $1.00 image/video input; output $4.50 text, $12.00 audio ($0.018/min) incl. thinking; free tier available; no Batch, Flex or Priority.
- Treat rates as provider- and tier-specific; modality, region, cache, batch, long-context, and contract modifiers may apply. Confirm current terms before budgeting.

> Source: https://ai.google.dev/gemini-api/docs/pricing.md

## Selection tradeoffs

### Strengths
- provider's default for most low-latency voice agents without reasoning-induced delays

### Limitations and unknowns
- specialized real-time interface and modality; do not treat as general text endpoint
- reasoning-heavy live tasks may benefit from extended-thinking companion model

- Adoption evidence: Unknown; no comparable public usage/adoption metric inspected.
- Scope/date: Gemini API / 2026-10-16.
- Do not infer zero use from unknown public telemetry or compare unlike proxies as a shared rank.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live

## Lifecycle and verification

- Recheck the provider’s current status before new deployment or a migration; catalog status is a research snapshot, not a service guarantee.
- Validate the exact model ID, access scope, context/output caps, pricing tier, and retirement schedule on the platform that will serve requests.
- This reference describes model identity and selection. Integration procedures belong to the `ai` plugin.

> Source: https://ai.google.dev/gemini-api/docs/deprecations

## Changes since the 2026-11-13 snapshot (re-verified 2026-12-14)

- Pricing verified on the model page: text $0.75 in / $4.50 out; audio $3.00 in ($0.005/min) / $12.00 out ($0.018/min); image/video $1.00 in; Search grounding 5,000 free requests per month then $14 per 1,000.
- Superseded: gemini-4-live (2026-12-02) replaces gemini-3.8-live and gemini-3.8-live-extended-thinking with unchanged token pricing and over 3x faster time to first audio; the model page carries a callout pointing to it and the deprecations page lists replacement gemini-4-live with no shutdown date. gemini-3.8-live is not marked deprecated.
- Limits unchanged: 131,072 input / 65,536 output; latest update September 2026; cutoff not stated.

> Source: https://aistudio.google.com/docs/models/gemini-3.8-live
> Source: https://aistudio.google.com/docs/models/gemini-4-live
> Source: https://aistudio.google.com/docs/deprecations

## Sources

- https://ai.google.dev/gemini-api/docs/models/gemini-3.8-live
- https://ai.google.dev/gemini-api/docs/models.md
- https://ai.google.dev/gemini-api/docs/deprecations
- https://aistudio.google.com/docs/pricing

Fetched: 2026-10-16
Re-verified 2026-12-14: https://aistudio.google.com/docs/models/gemini-3.8-live, https://aistudio.google.com/docs/models/gemini-4-live, https://aistudio.google.com/docs/deprecations, https://aistudio.google.com/docs/pricing
