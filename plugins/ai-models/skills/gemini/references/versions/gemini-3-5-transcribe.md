# Gemini 3.5 Transcribe

Prices checked (this file, unless noted) 2026-12-26: https://aistudio.google.com/docs/pricing

Canonical model ID: `gemini-3.5-transcribe`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: audio, speech-to-text.
- Status: stable.
- Release: unknown (GA 2026-08-26 per the changelog).
- License/serving model: proprietary hosted model.
- Availability: Gemini API, Google AI Studio.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.5-transcribe

## Canonical ID, version and aliases

- Canonical API/model identifier recorded by this catalog: `gemini-3.5-transcribe`.
- No alternate alias or pinned snapshot identifier is recorded in this catalog entry.
- If a deployment interface presents a different profile, regional route, or alias, verify it against that platform’s current model list before substituting it; aliases can have distinct lifecycle and billing.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.5-transcribe

## Context and capabilities

- Context/output: Audio transcription model; general context limits not listed in inspected excerpt.
- Documented capabilities:
- speech transcription
- 85+ languages
- language detection
- speaker diarization
- word timestamps
- custom vocabulary biasing

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.5-transcribe

## Price and billing conditions

- Catalog price: $2.00/1M audio input (about $0.003/min) and $12.00/1M text output; the live variant gemini-3.5-transcribe-live is $3.50/$21.00; free tier available; no Batch, Flex or Priority.
- Treat rates as provider- and tier-specific; modality, region, cache, batch, long-context, and contract modifiers may apply. Confirm current terms before budgeting.

> Source: https://ai.google.dev/gemini-api/docs/pricing.md

## Selection tradeoffs

### Strengths
- specialist transcription with speaker/timing annotations and domain vocabulary support

### Limitations and unknowns
- speech-to-text specialist; not a general text generation model
- verify live vs file-transcription endpoint requirements

- Adoption evidence: Unknown; no comparable public usage/adoption metric inspected.
- Scope/date: Gemini API / 2026-10-16.
- Do not infer zero use from unknown public telemetry or compare unlike proxies as a shared rank.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-3.5-transcribe

## Lifecycle and verification

- Recheck the provider’s current status before new deployment or a migration; catalog status is a research snapshot, not a service guarantee.
- Validate the exact model ID, access scope, context/output caps, pricing tier, and retirement schedule on the platform that will serve requests.
- This reference describes model identity and selection. Integration procedures belong to the `ai` plugin.

> Source: https://ai.google.dev/gemini-api/docs/pricing.md

## Changes since the 2026-11-13 snapshot (re-verified 2026-12-14)

- Superseded: gemini-transcribe-1 (2026-12-10) is a drop-in upgrade at $1.25 audio input / $7.50 text output (changelog 2026-12-10), and gemini-transcribe-live-1 upgrades the live variant. The deprecations page lists gemini-3.5-transcribe as not deprecated with replacement gemini-transcribe-1 and no shutdown date. Voice editing was added to 3.5 Transcribe on 2026-11-17.
- Limits from the model page: file processing up to 1 hour per request (30 minutes with diarization or word timestamps); live streaming 10 minutes per session; custom vocabulary up to 1,000 terms; diarization up to 8 speakers (3+ experimental); 85+ languages; word timestamps and diarization are incompatible with custom vocabulary. Latest update August 2026.
- gemini-transcribe-1 is not a catalog row (one-line audio successor of an existing row; see the SKILL routing note).

> Source: https://aistudio.google.com/docs/models/gemini-3.5-transcribe
> Source: https://aistudio.google.com/docs/models
> Source: https://aistudio.google.com/docs/pricing

## Successor

`gemini-transcribe-1` is served as Stable at $1.25 audio input / $7.50 text output; see [gemini-transcribe-1](gemini-transcribe-1.md). No shutdown date for 3.5 Transcribe was found.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-transcribe-1

## Sources

- https://ai.google.dev/gemini-api/docs/models/gemini-3.5-transcribe
- https://ai.google.dev/gemini-api/docs/models.md
- https://ai.google.dev/gemini-api/docs/pricing.md
- https://aistudio.google.com/docs/changelog
- https://aistudio.google.com/docs/deprecations

Fetched: 2026-10-16
Re-verified 2026-12-14: https://aistudio.google.com/docs/models/gemini-3.5-transcribe, https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/pricing, https://aistudio.google.com/docs/changelog, https://aistudio.google.com/docs/deprecations
