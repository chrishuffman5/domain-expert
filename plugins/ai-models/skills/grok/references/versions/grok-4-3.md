# Grok 4.3 (`grok-4.3`)

Status: active, listed in the xAI text-model catalog as of 2026-12-14; the model page does not state a lifecycle status. Release date: not stated on the fetched pages (the release notes, re-read 2026-12-25, do not mention Grok 4.3). Canonical API ID: `grok-4.3`; alias `grok-4.3-latest`. It is an older generation than `grok-4.7` (4.5, 4.6 and 4.7 were released later) but remains the cheapest long-context Grok text tier.

## Capability and limits

- Text and image input; text output.
- 1,000,000-token context window (larger than Grok 4.7's 500K).
- Function calling, structured outputs and reasoning. Reasoning effort: none, low, medium, high, xhigh; default low.
- Pricing per 1M tokens under 200K prompt tokens: $1.25 input, $0.20 cached input, $2.50 output. At 200K or more: $2.50 / $0.40 / $5.00, applied to all tokens in the request.
- Batch API supported at 20% below standard rates.
- Rate limits: 37 requests per second and 10,000,000 tokens per minute. Regions: us-east-1, eu-west-1, us-west-2.

Prices checked 2026-12-25: https://docs.x.ai/developers/pricing

> Source: https://docs.x.ai/developers/models/grok-4.3 ; https://docs.x.ai/developers/models (inspected 2026-12-14)

## Availability, identity and licensing

Available on the xAI API in the listed regions. Proprietary hosted API; no public weights or self-hosting license were identified. Adoption: xAI publishes no model-level usage or download figure in the fetched catalog. The grok-4.20 models (`grok-4.20-0309-reasoning`, `grok-4.20-0309-non-reasoning`, `grok-4.20-multi-agent-0309`) have identical listed prices and 1M context; they are not separate catalog rows here.

> Source: https://docs.x.ai/developers/models (inspected 2026-12-14)

## Selection guidance

Choose Grok 4.3 when the workload needs more than 500K tokens of context, or a lower per-token price than Grok 4.7 ($2.00/$6.00) and a newer-generation quality gap is acceptable. Choose Grok 4.7 for the strongest xAI model and for coding agents. The two default to different reasoning efforts (low vs high), so compare cost per completed task, not list price. Verify the price boundary at 200K and your account's rate limits (37 rps vs Grok 4.7's 150 rps).

> Source: https://docs.x.ai/developers/models/grok-4.3 ; https://docs.x.ai/developers/models/grok-4.7 (inspected 2026-12-14)

## Migration and lifecycle checks

Pin the canonical ID. xAI aliases follow the pattern `<model>` = latest stable, `<model>-latest` = newest, `<model>-<date>` = fixed release; the models page does not list specific alias mappings. Recheck the live catalog and release notes before long-lived deployments. No retirement date for Grok 4.3 was found.

> Source: https://docs.x.ai/developers/models ; https://docs.x.ai/developers/release-notes (inspected 2026-12-14)

## Sources

- https://docs.x.ai/developers/models
- https://docs.x.ai/developers/models/grok-4.3
- https://docs.x.ai/developers/models/grok-4.7
- https://docs.x.ai/developers/release-notes

Fetched: 2026-12-14
Re-verified 2026-12-25: https://docs.x.ai/developers/release-notes ; https://docs.x.ai/developers/models/grok-4.3
