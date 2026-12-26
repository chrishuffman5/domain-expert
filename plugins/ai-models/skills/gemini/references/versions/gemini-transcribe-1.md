# Gemini Transcribe 1

Canonical model ID: `gemini-transcribe-1`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: audio, speech-to-text.
- Status: stable; successor of gemini-3.5-transcribe.
- Release: 2026-12-10 (recorded by the 2026-12-14 refresh; the model page shows latest update December 2026).
- License/serving model: proprietary hosted model.
- Availability: Gemini API and Google AI Studio; free and paid tiers.

> Source: https://ai.google.dev/gemini-api/docs/models/gemini-transcribe-1
> Source: https://docs.cloud.google.com/gemini/platform/models/gemini/transcribe-1
> Source: https://github.com/googleapis/python-genai/blob/main/CHANGELOG.md

## Context and capabilities

- Context/output: 1,048,576 input tokens; 262,144 output tokens; up to 8 hours of audio per request, 15 minutes with speaker diarization.
- Documented capabilities: transcription, up to 93 languages with detection and code-switching, diarization (up to 8 speakers), word timestamps, custom vocabulary (up to 1,000 terms), Smart transcription.

## Price and billing conditions

- $1.25 per 1M audio input tokens (about $0.0019/min), $7.50 per 1M text output; free tier at no charge, where data is used to improve Google products.
- Treat rates as provider- and tier-specific; confirm current terms before budgeting.

Prices checked 2026-12-26: https://aistudio.google.com/docs/pricing

## Selection tradeoffs

- Strengths: long-form transcription at a lower rate than 3.5 Transcribe.
- Limitations and unknowns: knowledge cutoff not stated.
- Adoption evidence: unknown; no comparable public usage metric inspected.

## Lifecycle and verification

- Streaming uses the separate `gemini-transcribe-live-1` ID; its price was not captured.
- No Batch, Flex, Priority, Live API, function calling, caching or thinking.
- Word timestamps and diarization require verbatim mode; diarization is incompatible with Smart transcription and timestamps.

## Sources

- https://ai.google.dev/gemini-api/docs/models/gemini-transcribe-1
- https://docs.cloud.google.com/gemini/platform/models/gemini/transcribe-1
- https://github.com/googleapis/python-genai/blob/main/CHANGELOG.md

Fetched: 2026-12-25
The model page was read via aistudio.google.com, where the ai.google.dev page redirects.
