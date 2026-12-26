# Rate limits and usage tiers

Read when planning capacity, diagnosing a 429, or explaining why an account cannot reach expected throughput.

## Tier structure

> Source: https://developers.openai.com/api/docs/guides/rate-limits

Four tiers, auto-upgraded as cumulative credit purchases reach each threshold (the changelog dates the reduction from five tiers to three paid tiers, Build/Launch/Grow, to 2026-10-06):

| Tier | Qualification | Monthly usage limit |
|---|---|---|
| Free | Located in an allowed geography | $100 |
| Build | $5 total credit purchases | $500 |
| Launch | $100 total credit purchases | $5,000 |
| Grow | $500 total credit purchases | $200,000 |

Prices checked 2026-12-25: https://developers.openai.com/api/docs/guides/rate-limits

Standard limits (RPM / TPM): Build 5,000 / 1,000,000 (Luna 5,000 / 2,000,000); Launch 10,000 / 4,000,000 (Luna 10,000 / 10,000,000); Grow 15,000 / 40,000,000 (Luna 30,000 / 180,000,000) for Astra, Sol, Terra. Spend limits are separate from tiers (an alert only notifies; a hard limit returns 429). Scale Tier and Reserved Tier (GPT-5.6 and later) exist for predictable capacity, and meeting a tier threshold does not guarantee access to every model.

Check the tier first when a team is throttled, before optimizing prompts.

## Limit dimensions

> Source: https://developers.openai.com/api/docs/guides/rate-limits

- **RPM** — requests per minute
- **TPM** — tokens per minute
- **RPD** — requests per day
- **TPD** — tokens per day
- **IPM** — images per minute
- **Audio minutes per minute** — streaming/realtime models
- **Batch/Background queued input tokens** for `2h` and `8h` completion windows (counted at submission, released on completion)
- **Vector store ingestion:** 300 requests per minute per vector store

**Whichever limit is hit first applies.** OpenAI's own example: 20 requests of 100 tokens each will exhaust a 20-RPM limit even though the 2,000 total tokens sent are far under any TPM ceiling. High-frequency, small-payload workloads hit RPM long before TPM — batching several logical items into one request is often the fix, not a bigger token budget.

## Checking current limits

> Source: https://developers.openai.com/api/docs/guides/rate-limits

Response headers:

| Header | Meaning |
|---|---|
| `x-ratelimit-remaining-requests` | Requests left in the current window |
| `x-ratelimit-remaining-tokens` | Tokens left in the current window |
| `x-ratelimit-reset-requests` | When the request allowance resets |
| `x-ratelimit-reset-tokens` | When the token allowance resets |
| `x-ratelimit-limit-project-tokens` | Project-level token ceiling |
| `x-ratelimit-remaining-project-tokens` | Project-level tokens remaining |

`Retry-After` (seconds) or `retry-after-ms` may be present on 429 and 503 responses — honor it rather than applying your own backoff guess. An `x-should-retry: false` header means stop retrying even if a delay is given.

Note the project-level headers are distinct from the organization-level ones. A 429 on a project ceiling looks identical to an org-level throttle unless you read both. Limits are viewable in account settings at both levels.

## Batch as a pressure valve

> Source: https://developers.openai.com/api/docs/guides/batch

Batch requests draw from a **separate, substantially higher rate-limit pool**, so moving bulk work to Batch leaves synchronous limits untouched. This is usually a larger throughput win than a tier bump. See `batch.md`.

## Error codes

> Source: https://developers.openai.com/api/docs/guides/rate-limits

`rate_limit_exceeded` (429) means requests are too frequent or one request exceeds the whole limit. `slow_down` (HTTP 429, `rate_limit_error`) fires on rapid traffic increases even within RPM/TPM; once at 1 million input TPM, grow by no more than 50% every 15 minutes. `server_is_overloaded` is 503. Billing errors also return 429 (`credit_balance_exhausted`, `project_spend_limit_exceeded`, `organization_spend_limit_exceeded`), so branch on `error.code`, not status. `Retry-After` may appear on 429 and 503.

## Gaps — do not fill from memory

Per-model numbers outside the Astra/Sol/Terra/Luna table above (e.g. long-context limits, older models) were not shown; check the account dashboard.

## Sources

- https://developers.openai.com/api/docs/guides/rate-limits
- https://developers.openai.com/api/docs/guides/batch

Fetched: 2026-08-05
Re-verified 2026-12-14: https://developers.openai.com/api/docs/guides/rate-limits, https://developers.openai.com/api/docs/changelog
Re-verified 2026-12-25: https://developers.openai.com/api/docs/guides/rate-limits
