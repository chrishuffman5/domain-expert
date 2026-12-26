# Gemini 4 Carbon

Prices checked (this file, unless noted) 2026-12-26: https://aistudio.google.com/docs/pricing

Canonical model ID: `gemini-4-carbon`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: frontier, reasoning, coding, agentic.
- Status: stable (GA; Google's "most capable reasoning model"; reroute target of the deprecated gemini-4-argon).
- Release: 2026-11-10.
- License/serving model: proprietary hosted model.
- Availability: Gemini API; Google AI Studio (paid tier only); Vertex AI (Gemini Enterprise Agent Platform) lists gemini-4-carbon, released Nov 10 2026 (Vertex page via the 2026-12-14 corpus).

> Source: https://aistudio.google.com/docs/models/gemini-4-carbon

## Canonical ID, version and aliases

- Canonical API/model identifier recorded by this catalog: `gemini-4-carbon`.
- Stable version string on the model page: `gemini-4-carbon` (no other versions listed). No `-latest` alias is documented on the models, latest-model or Vertex model-versions pages as of 2026-12-14.
- If a deployment interface presents a different profile, regional route, or alias, verify it against that platform's current model list before substituting it; aliases can have distinct lifecycle and billing.

> Source: https://aistudio.google.com/docs/models/gemini-4-carbon

## Context and capabilities

- Context/output: 1,048,576 shared input/output tokens; max output 65,536 synchronous and up to 1,048,576 with long decode; knowledge cutoff not stated.
- Documented capabilities:
  - text/image/video/audio/documents input; text output
  - function calling, code execution, computer use, file search
  - Google Search and Maps grounding, structured outputs, URL context, tool retrieval (Preview)
  - thinking low/medium/high
  - implicit caching only; Batch, Flex and Priority supported
  - not supported: audio generation, image generation, Live API

> Source: https://aistudio.google.com/docs/models/gemini-4-carbon

## Price and billing conditions

- Catalog price: Standard $4/1M input, $20/1M output (incl. thinking), implicit cache $0.20; Batch and Flex $2/$10 (cache $0.10); Priority $7.20/$36 (cache $0.36); paid tier only, no free tier; Search/Maps grounding 5,000 free requests per month shared across Gemini 3+ then $14 per 1,000; the introductory $2/$10 ended 2026-11-30.
- Treat rates as provider- and tier-specific; modality, region, cache, batch, long-context, and contract modifiers may apply. Confirm current terms before budgeting.

> Source: https://aistudio.google.com/docs/models/gemini-4-carbon
> Source: https://aistudio.google.com/docs/pricing

## Selection tradeoffs

### Strengths
- Google's most capable reasoning model: complex software engineering, math and science, high factual accuracy, autonomous multi-step agents, long decode up to 1M tokens
- Same API schema, rate limits and rates as gemini-4-argon, whose existing-project requests are now routed to it

### Limitations and unknowns
- Costs 2.7x gemini-4-hydrogen and 1.3x gemini-4-neon at list; paid tier only
- Thinking levels low/medium/high (no xhigh, unlike neon and hydrogen); explicit caching unsupported (implicit only; from 2027-01-12 Gemini 4 cache writes cost 1.25x input)
- Knowledge cutoff and per-model rate limits not stated on the model page; no Live API, audio or image generation

- Adoption evidence: New release; public usage metric unknown
- Scope/date: Gemini API / 2026-12-14.
- Do not infer zero use from unknown public telemetry or compare unlike proxies as a shared rank.

> Source: https://aistudio.google.com/docs/models/gemini-4-carbon

## Lifecycle and verification

- GA 2026-11-10 at introductory $2/$10 through 2026-11-30; list $4/$20 since 2026-12-01 (changelog).
- gemini-4-argon is deprecated and existing projects' requests to it are routed to gemini-4-carbon at Carbon rates (announced for 2026-12-15; confirmed on https://ai.google.dev/gemini-api/docs/whats-new-gemini-4-carbon on 2026-12-25).
- Dec 3 2026: mid-conversation system instructions (Interactions API, preview) support carbon, neon and hydrogen. Dec 4: durable implicit caching up to 12 hours. Dec 11: Gemini 4 cache writes cost 1.25x base input from 2027-01-12 (5-minute default TTL; read rate stays 0.05x).
- Latest update shown on the model page: November 2026. No deprecation notice for carbon.
- Recheck the exact model ID, access scope, caps, pricing tier and retirement schedule on the platform that will serve requests; Vertex retirement dates can differ from the Gemini API.

> Source: https://aistudio.google.com/docs/changelog
> Source: https://aistudio.google.com/docs/deprecations

## Sources

- https://ai.google.dev/gemini-api/docs/whats-new-gemini-4-carbon
- https://aistudio.google.com/docs/models/gemini-4-carbon
- https://aistudio.google.com/docs/models
- https://aistudio.google.com/docs/latest-model
- https://aistudio.google.com/docs/pricing
- https://aistudio.google.com/docs/changelog
- https://aistudio.google.com/docs/deprecations

Fetched: 2026-12-14
Re-verified 2026-12-14: https://aistudio.google.com/docs/changelog, https://aistudio.google.com/docs/deprecations, https://aistudio.google.com/docs/latest-model, https://aistudio.google.com/docs/models, https://aistudio.google.com/docs/models/gemini-4-carbon, https://aistudio.google.com/docs/pricing, 
Re-verified 2026-12-25: https://aistudio.google.com/docs/whats-new-gemini-4-carbon, https://aistudio.google.com/docs/latest-model (price, thinking levels, routing)
