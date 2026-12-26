# Gemini 4 Hydrogen

Prices checked (this file, unless noted) 2026-12-26: https://aistudio.google.com/docs/pricing

Canonical model ID: `gemini-4-hydrogen`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: general, coding, agentic, cost-efficient.
- Status: stable (GA; free tier available); succeeded by gemini-helium as the everyday default; no deprecation notice found.
- Release: 2026-11-12.
- License/serving model: proprietary hosted model.
- Availability: Gemini API (free and paid tiers); Google AI Studio; Vertex AI (Gemini Enterprise Agent Platform) lists gemini-4-hydrogen, released Nov 12 2026 (Vertex page via the 2026-12-14 corpus).

> Source: https://aistudio.google.com/docs/models/gemini-4-hydrogen

## Canonical ID, version and aliases

- Canonical API/model identifier recorded by this catalog: `gemini-4-hydrogen`.
- Stable version string on the model page: `gemini-4-hydrogen` (no other versions listed). No `-latest` alias is documented on the models, latest-model or Vertex model-versions pages as of 2026-12-14.
- If a deployment interface presents a different profile, regional route, or alias, verify it against that platform's current model list before substituting it; aliases can have distinct lifecycle and billing.

> Source: https://aistudio.google.com/docs/models/gemini-4-hydrogen

## Context and capabilities

- Context/output: 1,048,576 shared input/output tokens; max output 65,536 synchronous and up to 1,048,576 with long decode; knowledge cutoff not stated.
- Documented capabilities:
  - text/image/video/audio/documents input; text output
  - function calling, code execution, computer use, file search
  - Google Search and Maps grounding, structured outputs, URL context, tool retrieval (Preview)
  - thinking low/medium/high/xhigh
  - implicit caching only; Batch, Flex and Priority supported
  - not supported: audio generation, image generation, Live API

> Source: https://aistudio.google.com/docs/models/gemini-4-hydrogen

## Price and billing conditions

- Catalog price: Standard $1.50/1M input, $7.50/1M output (incl. thinking), implicit cache $0.075; Batch and Flex $0.75/$3.75 (cache $0.0375); Priority $2.70/$13.50 (cache $0.135); free tier available on Standard and Priority; Search/Maps grounding 5,000 free requests per month shared across Gemini 3+ then $14 per 1,000 (not on free tier).
- Treat rates as provider- and tier-specific; modality, region, cache, batch, long-context, and contract modifiers may apply. Confirm current terms before budgeting.

> Source: https://aistudio.google.com/docs/models/gemini-4-hydrogen
> Source: https://aistudio.google.com/docs/pricing

## Selection tradeoffs

### Strengths
- Everyday coding and agentic workflows at $1.50/$7.50 with the same 1M unified context and long decode as the larger Gemini 4 models
- Free tier (Neon, Carbon are paid); adds an xhigh thinking level; default model in Antigravity per the 2026-11-12 changelog

### Limitations and unknowns
- Model page does not compare it with carbon or neon; test hard reasoning against gemini-4-carbon
- Explicit caching unsupported (implicit only); cache writes cost 1.25x input from 2027-01-12
- Knowledge cutoff and rate limits not stated; no Live API, audio or image generation; Vertex Deferred tier excludes Hydrogen (corpus)

- Adoption evidence: New release; public usage metric unknown
- Scope/date: Gemini API / 2026-12-14.
- Do not infer zero use from unknown public telemetry or compare unlike proxies as a shared rank.

> Source: https://aistudio.google.com/docs/models/gemini-4-hydrogen

## Lifecycle and verification

- Google's cookbook (opened 2026-12-25) calls Hydrogen the earlier daily driver and says Helium succeeds it at the same $1.50/$7.50.

> Source: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb

- GA 2026-11-12 on the free and paid tiers at $1.50/$7.50; adds an xhigh thinking level (changelog). Antigravity default model per the same entry.
- Latest update shown on the model page: November 2026. No deprecation notice.
- Dec 3 2026 mid-conversation system instructions (preview), Dec 4 durable implicit caching up to 12 hours, and the Jan 12 2027 cache-write charge apply to Gemini 4 models including hydrogen.
- Choose between hydrogen, neon (gemini-4-neon, $3/$15, xhigh) and carbon ($4/$20) with workload tests: the model pages do not describe quality differences.

> Source: https://aistudio.google.com/docs/changelog
> Source: https://aistudio.google.com/docs/deprecations

## Sources

- https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb
- https://aistudio.google.com/docs/models/gemini-4-hydrogen
- https://aistudio.google.com/docs/models
- https://aistudio.google.com/docs/latest-model
- https://aistudio.google.com/docs/pricing
- https://aistudio.google.com/docs/changelog

Fetched: 2026-12-14
Re-verified 2026-12-14: https://aistudio.google.com/docs/changelog, https://aistudio.google.com/docs/deprecations, https://aistudio.google.com/docs/latest-model, https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/models/gemini-4-hydrogen, https://aistudio.google.com/docs/pricing, 
Re-verified 2026-12-25: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb, https://aistudio.google.com/docs/latest-model
