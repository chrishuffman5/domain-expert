# Gemini 4 Neon

Canonical model ID: `gemini-4-neon`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: frontier, reasoning, coding, agentic.
- Status: stable.
- Release: 2026-11-18 (recorded by the 2026-12-14 refresh; not re-confirmed).
- License/serving model: proprietary hosted model.
- Availability: Gemini API and Google AI Studio, paid tier.

> Source: https://ai.google.dev/gemini-api/docs/latest-model
> Source: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb

## Context and capabilities

- Context/output: 1,048,576 tokens shared by input, thinking and output; 64K default maximum output, up to 1M with long decode.
- Documented capabilities: thinking low/medium/high (default)/xhigh, long decode, built-in tools, implicit caching.

## Price and billing conditions

- Per 1M input / output tokens: Standard $3 / $15 (implicit cache $0.15); Batch and Flex $1.50 / $7.50; Priority $5.40 / $27. No free tier.
- Treat rates as provider- and tier-specific; confirm current terms before budgeting.

Prices checked 2026-12-26: https://aistudio.google.com/docs/pricing

## Selection tradeoffs

- Strengths: frontier-level intelligence with fast end-to-end task completion (vendor-reported).
- Limitations and unknowns: input modality list, knowledge cutoff, rate limits and non-Standard rates not confirmed here.
- Adoption evidence: unknown; no comparable public usage metric inspected.

## Lifecycle and verification

- Explicit caching is not supported on Gemini 4; cache writes cost 1.25x input from 2027-01-12.
- No deprecation notice found.

## Sources

- https://ai.google.dev/gemini-api/docs/latest-model
- https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb

Fetched: 2026-12-25
Read via aistudio.google.com, where the ai.google.dev latest-model page redirects.
