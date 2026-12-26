# Rate Limits, Spend Tiers, and Token Counting

Read when sizing throughput, diagnosing 429s, or pre-flighting request size.

## Rate limit model

> Source: https://platform.claude.com/docs/en/api/rate-limits

Two independent controls: **spend limits** (max monthly USD an org can incur) and **rate limits** (requests and tokens over a window). Limits are set at the org level by usage tier; new orgs may start in an "Evaluation" tier below standard limits.

Limits use a **token-bucket** algorithm — capacity replenishes continuously rather than resetting on the minute. A "60 RPM" limit can behave like ~1 request/second, so a burst can 429 even when the per-minute average is under the limit. Smooth your request rate; do not batch-fire at the start of each minute.

Rate limits are per model — different models do not share a bucket, except where the tables below combine a generation. Limits are shared across `inference_geo` values: `"us"` and `"global"` draw from the same pool.

### Monthly spend caps

| Tier | Cap |
|---|---|
| Start | $500 |
| Build | $1,000 |
| Scale | $200,000 |
| Custom | No cap (negotiated) |

Prices checked 2026-12-26: https://platform.claude.com/docs/en/api/rate-limits

### Cache-aware ITPM — the main throughput lever

Only **uncached** input counts toward ITPM on most models:

- `input_tokens` (after the last breakpoint) → counts
- `cache_creation_input_tokens` → counts
- `cache_read_input_tokens` → does **not** count.

A 2,000,000 ITPM limit with an 80% hit rate effectively processes ~10,000,000 input tokens/minute (2M counted uncached + 8M free cached).

OTPM is evaluated in real time against tokens actually generated — `max_tokens` does not affect OTPM accounting, so there is no rate-limit reason to set it low.

## Messages API limits by tier

> Source: https://platform.claude.com/docs/en/api/rate-limits

Columns are RPM / ITPM / OTPM.

| Model | Start | Build | Scale |
|---|---|---|---|
| Claude Fable 5.2 | 4,000 / 500k / 100k | 10,000 / 1.5M / 300k | 13,000 / 4M / 800k |
| Claude Fable 5.1 and Fable 5 (combined)* | 4,000 / 500k / 100k | 10,000 / 1.5M / 300k | 13,000 / 4M / 800k |
| Claude Opus 5.6 and 5.5 (combined) | 4,000 / 2M / 400k | 10,000 / 5M / 1M | 13,000 / 10M / 2M |
| Claude Opus 5 | 1,000 / 2M / 400k | 5,000 / 5M / 1M | 10,000 / 10M / 2M |
| Claude Opus 4.x** | 1,000 / 2M / 400k | 5,000 / 5M / 1M | 10,000 / 10M / 2M |
| Claude Sonnet 5.6 and 5.5 (combined) | 4,000 / 2M / 400k | 10,000 / 5M / 1M | 13,000 / 10M / 2M |
| Claude Sonnet 5 | 1,000 / 2M / 400k | 5,000 / 5M / 1M | 10,000 / 10M / 2M |
| Claude Sonnet 4.6 | 1,000 / 2M / 400k | 5,000 / 5M / 1M | 10,000 / 10M / 2M |
| Claude Haiku 5.5 | 4,000 / 2M / 400k | 10,000 / 5M / 1M | 13,000 / 10M / 2M |
| Claude Haiku 4.5 | 1,000 / 2M / 400k | 5,000 / 5M / 1M | 10,000 / 10M / 2M |

\* Fable 5.1 and Fable 5 share one bucket; **Fable 5.2 has its own separate limit**. Mythos 5.2, 5.1 and 5 share a separate combined limit.
\*\* Opus 4.x is a **combined** bucket across Opus 4.8/4.7/4.6/4.5 (Opus 4.5 is deprecated); Opus 5.6/5.5 share one bucket and Opus 5 has its own.

Fable's ITPM/OTPM stay markedly lower than Opus/Sonnet at every tier — plan Fable throughput separately. Claude 5.5 and 5.6 models get 4,000 RPM at Start (vs 1,000 for their 5/4.x predecessors). The page no longer lists Haiku 3.5 (retired).

**Ramp limits** (new): a separate cap on how fast per-model token usage can grow; a sharp burst can 429 even under ITPM/OTPM. `error.details.error_code` is `ramp_limit_exceeded` (vs `enforced_spend_limit_reached` for the monthly cap, which has no `retry-after`). Hold traffic steady and raise by at most one step per minute; batches are exempt. **Fast mode** has dedicated rate limits and ramp limits (separate from standard speed; Opus 5.6 and 5.5 share one where both offer it), returning `anthropic-fast-*` headers.

Custom tier limits above Scale are negotiated with sales.

### Message Batches API limits (shared across models)

| Tier | RPM | Max batch requests in processing queue | Max requests per batch |
|---|---|---|---|
| Start | 1,000 | 200,000 | 100,000 |
| Build | 2,000 | 300,000 | 100,000 |
| Scale | 4,000 | 500,000 | 100,000 |

### Claude Managed Agents

Create endpoints (agents/sessions/environments) 300 req/min; read endpoints (retrieve/list/stream) 1,200 req/min. Separate pool from the Messages API.

## Response headers

> Source: https://platform.claude.com/docs/en/api/rate-limits

| Header | Meaning |
|---|---|
| `retry-after` | Seconds to wait before retrying |
| `anthropic-ratelimit-requests-limit` / `-remaining` / `-reset` | Request-count status (reset in RFC 3339) |
| `anthropic-ratelimit-tokens-limit` / `-remaining` / `-reset` | The most restrictive token limit currently in effect |
| `anthropic-ratelimit-input-tokens-*` / `-output-tokens-*` | Input/output-specific variants |
| `anthropic-priority-input-tokens-*` / `-output-tokens-*` | Priority Tier only |

`anthropic-ratelimit-tokens-*` reflects whichever limit currently binds — it will show a Workspace limit when that is tighter than the org limit, so do not read it as an org-level figure.

## Workspace limits

> Source: https://platform.claude.com/docs/en/api/rate-limits

Set lower per-Workspace spend and rate limits to protect shared org capacity; unused Workspace capacity remains available to other Workspaces. Org-wide limits always apply even when Workspace limits sum to more.

Request increases via **Request tier increase** on the Rate limits page in the Claude Console (**Request higher limits** on Claude Platform on AWS and Google Cloud Anthropic-managed). Spend-cap breach returns HTTP 429 with `error_code: enforced_spend_limit_reached` and no `retry-after`; a self-set spend limit returns HTTP 400.

## Token counting endpoint

> Source: https://platform.claude.com/docs/en/build-with-claude/token-counting

`POST /v1/messages/count_tokens` accepts the same structured inputs as Messages (system, tools, images, PDFs, thinking blocks) and returns only the input estimate. It is **free** and does not consume Messages rate limit — it has its own RPM pool: Start 5,000/min, Build 10,000/min, Scale 20,000/min.

```bash
curl https://api.anthropic.com/v1/messages/count_tokens \
  -H "x-api-key: $ANTHROPIC_API_KEY" -H "anthropic-version: 2023-06-01" -H "content-type: application/json" \
  -d '{"model":"claude-opus-5-6","system":"You are a scientist","messages":[{"role":"user","content":"Hello, Claude"}]}'
```

Response: `{"input_tokens": 14}`.

Caveats that make the number differ from your bill:

- It is an **estimate**, and it includes Anthropic system-added tokens that are not billed to you.
- Server-tool token counts reflect only the first sampling call.
- Thinking blocks from **previous** assistant turns are ignored; current-turn thinking counts.
- Caching logic is not applied — `cache_control` blocks are accepted but ignored, since caching only happens during actual message creation.
- Claude 4.7+ models (all Fable/Mythos/Opus 5.x, Sonnet 5.x, Haiku 5.5) use the newer tokenizer (~30% more tokens for the same text than Sonnet 4.6 and earlier). Recount against the target model; never reuse counts across that boundary.

## Sources

- https://platform.claude.com/docs/en/api/rate-limits
- https://platform.claude.com/docs/en/build-with-claude/token-counting

Fetched: 2026-08-05
Re-verified 2026-12-25: https://platform.claude.com/docs/en/api/rate-limits.md, https://platform.claude.com/docs/en/build-with-claude/token-counting.md (rate limits)
