# Gemini 4 Live

Canonical model ID: `gemini-4-live`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: audio, real-time, voice agent.
- Status: stable (released 2026-12-02; replaces gemini-3.8-live and gemini-3.8-live-extended-thinking).
- Release: 2026-12-02.
- License/serving model: proprietary hosted model.
- Availability: Gemini API Live API; Google AI Studio.

> Source: https://aistudio.google.com/docs/models/gemini-4-live

## Canonical ID, version and aliases

- Canonical API/model identifier recorded by this catalog: `gemini-4-live`.
- Stable version string on the model page: `gemini-4-live` (no other versions listed). No `-latest` alias is documented on the models, latest-model or Vertex model-versions pages as of 2026-12-14.
- If a deployment interface presents a different profile, regional route, or alias, verify it against that platform's current model list before substituting it; aliases can have distinct lifecycle and billing.

> Source: https://aistudio.google.com/docs/models/gemini-4-live

## Context and capabilities

- Context/output: 131,072 input tokens; 65,536 output tokens; knowledge cutoff and session limits not stated.
- Documented capabilities:
  - streaming text/audio/image/video input
  - text and audio output
  - Live API, function calling, Google Search grounding
  - configurable thinking; Proactive Video; send_context_update
  - not supported: code execution, context caching, file search, Maps grounding, structured outputs, URL context, Batch, Flex, Priority

> Source: https://aistudio.google.com/docs/models/gemini-4-live

## Price and billing conditions

- Catalog price: Paid: $0.75/1M text input, $3.00 audio input ($0.005/min), $1.00 image/video input ($0.002/min); output $4.50 text, $12.00 audio ($0.018/min), incl. thinking; free tier available; Search grounding 5,000 free requests per month shared across Gemini 3+ then $14 per 1,000; token pricing unchanged from gemini-3.8-live; no Batch, Flex or Priority.
- Treat rates as provider- and tier-specific; modality, region, cache, batch, long-context, and contract modifiers may apply. Confirm current terms before budgeting.

Prices checked 2026-12-26: https://aistudio.google.com/docs/pricing

> Source: https://aistudio.google.com/docs/models/gemini-4-live
> Source: https://aistudio.google.com/docs/pricing

## Selection tradeoffs

### Strengths
- Unified real-time audio model: fast voice by default (time to first audio over 3x faster than Gemini 3.8 Live) and deeper reasoning on the same endpoint via thinking_level LOW to HIGH
- Over 2,000 voices, Proactive Video, mid-session instruction/tool updates, upgraded telephony VAD

### Limitations and unknowns
- Specialist Live endpoint, not a general text model; no code execution, caching, file search, Maps grounding, structured outputs or URL context
- Deeper thinking mode requires NON_BLOCKING function declarations and does not support BLOCKING calls or response scheduling; thinking_budget and XHIGH unsupported
- Custom voice replication needs a Tier 3 project; session limits not stated

- Adoption evidence: New release; public usage metric unknown
- Scope/date: Gemini API / 2026-12-14.
- Do not infer zero use from unknown public telemetry or compare unlike proxies as a shared rank.

> Source: https://aistudio.google.com/docs/models/gemini-4-live

## Lifecycle and verification

- Released 2026-12-02 on the Live API together with gemini-4-live-translate (changelog). Latest update on the model page: December 2026.
- Replaces gemini-3.8-live and gemini-3.8-live-extended-thinking: token pricing unchanged, paid-tier TPM limits higher (model page). The deprecations page lists gemini-3.8-live as not deprecated with replacement gemini-4-live and no shutdown date.
- Fast default mode: omit thinking_level or set MINIMAL. Deeper thinking mode: LOW, MEDIUM or HIGH.
- Not stated: knowledge cutoff, session limits.

> Source: https://aistudio.google.com/docs/changelog
> Source: https://aistudio.google.com/docs/deprecations

## Sources

- https://aistudio.google.com/docs/models/gemini-4-live
- https://aistudio.google.com/docs/models
- https://aistudio.google.com/docs/pricing
- https://aistudio.google.com/docs/changelog
- https://aistudio.google.com/docs/deprecations

Fetched: 2026-12-14
Re-verified 2026-12-14: https://aistudio.google.com/docs/changelog, https://aistudio.google.com/docs/deprecations, https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/models/gemini-4-live, https://aistudio.google.com/docs/pricing, 
Note 2026-12-25: the latest-model page now lists `gemini-live-1` and `gemini-live-duplex-1` as live voice models and does not list `gemini-4-live`, while Google's cookbook still uses `gemini-4-live`. No deprecation notice for `gemini-4-live` was found; check the models page before a new voice deployment.
Re-verified 2026-12-25: https://aistudio.google.com/docs/latest-model, https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started_LiveAPI.ipynb
