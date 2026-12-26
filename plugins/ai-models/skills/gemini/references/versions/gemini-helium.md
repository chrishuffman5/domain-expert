# Gemini Helium

Canonical model ID: `gemini-helium`

## Identity and status

- Provider: Google.
- Family: `gemini`.
- Catalog role: general, coding, agentic, cost-efficient.
- Status: stable; Google's recommended starting point; successor of gemini-4-hydrogen.
- Release: unknown (the Python SDK added the ID in 3.12.0, 2026-12-18).
- License/serving model: proprietary hosted model.
- Availability: Gemini API and Google AI Studio, free and paid tiers.

> Source: https://ai.google.dev/gemini-api/docs/latest-model
> Source: https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb
> Source: https://github.com/google-gemini/cookbook/blob/main/README.md
> Source: https://github.com/googleapis/python-genai/blob/main/CHANGELOG.md

## Context and capabilities

- Context/output: 1,048,576 tokens shared by input, thinking and output; long decode (background) up to 1,048,576 minus input; interactive requests capped at 65,536 (32,768 for non-streaming generateContent).
- Documented capabilities: multimodal input, video (automatic processing by default), PDF as rendered page images, computer use and built-in tools, thinking minimal/low/medium/high (default)/xhigh, implicit caching.

## Price and billing conditions

- Standard $1.50 / $7.50 per 1M input / output tokens; free tier available. Implicit cache discount 95% on prefixes of 4,096+ tokens (cookbook). Implicit cache $0.075; Batch and Flex $0.75 / $3.75; Priority $2.70 / $13.50.
- Treat rates as provider- and tier-specific; confirm current terms before budgeting.

Prices checked 2026-12-26: https://aistudio.google.com/docs/pricing

## Selection tradeoffs

- Strengths: fast, cost-efficient default for coding, subagents and everyday tasks (vendor-reported).
- Limitations and unknowns: release date, knowledge cutoff, rate limits, exact input modality list and non-Standard rates not confirmed.
- Adoption evidence: unknown; no comparable public usage metric inspected.

## Lifecycle and verification

- Explicit caching is not supported.
- No deprecation notice found.
- Read via aistudio.google.com, where the ai.google.dev pages redirect.

## Sources

- https://ai.google.dev/gemini-api/docs/latest-model
- https://github.com/google-gemini/cookbook/blob/main/quickstarts/Get_started.ipynb
- https://github.com/google-gemini/cookbook/blob/main/README.md
- https://github.com/googleapis/python-genai/blob/main/CHANGELOG.md

Fetched: 2026-12-25
Release status rests on the latest-model page and Google's official GitHub repositories.
