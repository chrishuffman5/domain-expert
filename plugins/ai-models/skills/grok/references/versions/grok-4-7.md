# Grok 4.7 (`grok-4.7`)

Status: active and xAI's current flagship in the model catalog as of 2026-12-14. Released 2026-09-21 per the xAI release notes (re-read 2026-12-25; the model page gives no release date). Canonical API ID: `grok-4.7`; alias `grok-4.7-latest`. xAI docs moved from docs.x.ai to docs.grok.com (301 redirect); the docs.x.ai URLs below redirect there.

## Capability and limits

- Text and image input; text output.
- 500,000-token context window.
- Function calling and structured outputs are listed. Reasoning is supported with low, medium, high and xhigh effort; high is the documented default.
- Model positioning: xAI describes it as its flagship for coding, agentic tasks and knowledge work. Treat this as provider positioning, not a benchmark or independent ranking.
- Pricing shown for US East: $2.00 per million input tokens, $0.50 per million cached input tokens and $6.00 per million output tokens.
- xAI applies a higher-context rate once a request exceeds 200K tokens. The threshold changes the rate for the request; do not multiply the base rate over the whole request without checking the rate table for the selected cluster.
- Batch API IS supported as of 2026-12-14, at 20% below standard rates (the 2026-10-16 snapshot said unsupported; this is a changed fact).
- The model page lists 150 requests/second and 50M tokens per minute, with regions us-east-1, us-west-2 and us-central-1. These are account limits and can change; confirm the live console before relying on them.
- The models page gives a May 2026 knowledge cutoff. On the Responses API the model always returns `reasoning.encrypted_content` (release notes, September 2026).
- Grok 4.7 Fast is the same model at 2x standard token rates (1.5x for long-context), available only inside Grok Build and billed through the plan there, not on the public API (release notes).

Prices checked 2026-12-25: https://docs.x.ai/developers/pricing

> Source: https://docs.x.ai/developers/models/grok-4.7 (inspected 2026-10-16)

## Availability, identity, and licensing

The catalog lists xAI API access and a US East model detail page. The API model page also describes availability across clusters, so use its current region selector and pricing rows for a real deployment. This reference does not claim an AWS Bedrock, Google Cloud or Microsoft hosted endpoint. Availability through an API-compatible gateway, if offered by a gateway, does not change model identity and may expose different features or rates.

License: proprietary hosted API; no public weights or self-hosting license were identified in the inspected model docs. Adoption: no model-level usage or download count was published on the inspected official catalog. Do not use aggregate X/Grok consumer reach as API adoption evidence.

> Source: https://docs.x.ai/developers/models (inspected 2026-10-16)

## Selection guidance

Choose Grok 4.7 when the workload needs a general-capability xAI model with image input, tool use and configurable reasoning. It is also the coding choice: the former coding IDs (`grok-build-0.1`, `grok-code-fast-1`) are retired. Select effort intentionally: higher effort can be useful for difficult work but is not a guarantee of correctness or an accuracy score. For source-grounded current facts, pair it with a retrieval/search design and verify citations rather than assuming model knowledge is live.

Before budgeting, estimate request length and check whether any request crosses 200K. Include cached input, output, selected cluster and tool charges separately. Confirm rate-limit eligibility for the account. Batch requests get a 20% discount per the model page.

Avoid selecting it solely because it is described as a flagship, and do not assume its prompt formats, reasoning controls, cache semantics, tools or exact prices carry over to another provider's API-compatible client. Compare on the user's representative tasks.

> Source: https://docs.x.ai/developers/models/grok-4.7 ; https://docs.x.ai/developers/models (inspected 2026-10-16)

## Migration and lifecycle checks

Use the pinned canonical ID when reproducibility matters. The catalog may evolve and xAI can update models or pricing independently; check the live models list, region selector, release notes and pricing before production changes. Do not promote a page-update date to a release date. No retirement date was published for Grok 4.7. Older siblings grok-4.6, grok-4.5, grok-4.3 and the grok-4.20 family remain listed; `grok-build-0.1` (the former coding tier) reached end of life on 2026-11-19.

> Source: https://docs.x.ai/developers/models (inspected 2026-10-16)

## Sources

- https://docs.x.ai/developers/models
- https://docs.x.ai/developers/models/grok-4.7
- https://docs.x.ai/developers/models
- https://docs.x.ai/developers/models/grok-4.7
- https://docs.x.ai/developers/release-notes

Fetched: 2026-10-16
Re-verified 2026-12-14: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/models/grok-4.7 ; https://docs.x.ai/developers/release-notes ; https://docs.x.ai/ (Grok Build overview names `grok-4.7` as its coding model)
Re-verified 2026-12-25: https://docs.x.ai/developers/release-notes ; https://docs.x.ai/developers/models
