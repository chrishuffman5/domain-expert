# OpenRouter

Prices checked (this file, unless noted) 2026-12-25: https://openrouter.ai/pricing

Read when you are putting an aggregator in front of multiple model vendors, configuring provider or model routing and fallbacks, enforcing compliance constraints on which host serves a request, or wiring BYOK.

Snapshot of OpenRouter docs on 2026-08-05. Routing fields, slugs, and limits change — re-verify at the URLs below.

## Base API and authentication

> Source: https://openrouter.ai/docs/quickstart
> Source: https://openrouter.ai/docs/api-reference/overview

- **Endpoint**: `https://openrouter.ai/api/v1/chat/completions` — an OpenAI-compatible Chat Completions interface, drop-in for the OpenAI SDK.
- **Auth**: `Authorization: Bearer <OPENROUTER_API_KEY>`.
- **Optional attribution headers**: `HTTP-Referer` (identifies your app on openrouter.ai), `X-OpenRouter-Title` / `X-Title` (display name), `X-OpenRouter-Categories` (marketplace category attribution).
- **Model listing**: browse `openrouter.ai/models`, or `GET /api/v1/models`.
- **Streaming**: SSE via `stream: true`. The stream may include comment payloads — ignore them rather than failing to parse.
- **Tool calling**: standard OpenAI-style `tools` array. OpenRouter transforms it per-provider, and for providers without native tool calling it converts to YAML templates. **Check per-model tool-calling support on the model page** — "supported" is not uniform across hosts.
- **Anthropic beta headers** pass through via `x-anthropic-beta` when routed to an Anthropic-backed provider, e.g. `interleaved-thinking-2025-05-14`, `structured-outputs-2025-11-13`.

### Response shape

Normalized to OpenAI Chat conventions, plus fields that only an aggregator can give you:

| Field | Why it matters |
|---|---|
| `choices[]` | `message` (non-streaming) or `delta` (streaming) |
| `usage` | Native-tokenizer counts including cached tokens, plus a cost breakdown |
| `model` | **Which model actually served the request** |
| `finish_reason` | Normalized: `tool_calls`, `stop`, `length`, `content_filter`, `error` |
| `native_finish_reason` | The raw provider reason behind the normalization |

**Always log `model` and `native_finish_reason`.** Without them you cannot reproduce an output, attribute a regression to a host, or tell a content filter from a length cutoff.

### Model naming

Models are addressed by slug. A **tilde prefix** (`~`) marks a "latest alias" that auto-resolves to the newest version of a model family, e.g. `~openai/gpt-latest`. Aliases are convenient and non-reproducible — pin exact slugs for anything you need to reproduce, including evals.

## Provider routing

> Source: https://openrouter.ai/docs/features/provider-routing

Configured with a `provider` object in the request body. This selects **which host serves a given model**.

| Field | Type | Purpose |
|---|---|---|
| `order` | string[] | Providers to attempt in sequence |
| `allow_fallbacks` | boolean | Allow backup providers when the primary is unavailable |
| `require_parameters` | boolean | Route only to providers supporting **all** requested parameters |
| `data_collection` | `"allow"` \| `"deny"` | `"deny"` restricts to providers without non-transient logging |
| `zdr` | boolean | Route only to Zero Data Retention endpoints |
| `enforce_distillable_text` | boolean | Restrict to models that allow text distillation |
| `only` | string[] | Whitelist provider slugs |
| `ignore` | string[] | Blacklist provider slugs |
| `quantizations` | string[] | Filter by quantization: `int4, int8, fp4, mxfp4, nvfp4, fp6, fp8, mxfp8, bf16, fp16, fp32, unknown` |
| `sort` | string \| object | `"price"`, `"throughput"`, `"latency"` — or `{by, partition}` |
| `preferred_min_throughput` | number \| object | Minimum tokens/sec, percentile-based |
| `preferred_max_latency` | number \| object | Maximum latency, percentile-based |
| `max_price` | object | Per-token-type ceiling, e.g. `{"prompt": 1, "completion": 2, "request": 0.5, "image": 0.1}` (per-million-token) |

Behaviors to design around:

- **Default with no `sort`, `order`, shortcut, or BYOK key** (2026-12-14 docs): OpenRouter weights providers on effective price (including real cache-hit rate and input/output mix), throughput, time to first token, latency, 429 frequency/reliability, and quality (e.g. well-formed tool calls); providers near the best share most traffic by random weight, weaker ones get a small share, providers with far worse errors get none until they recover; retries pick from the remaining providers; follow-up requests stay on the same provider while its prompt cache is warm. (The earlier snapshot described this as inverse-square price weighting plus a 30-second instability exclusion.)
- **Setting `sort` or `order` disables that default load balancing.** You own routing from that point; the price weighting no longer protects you.
- **Slug shortcuts**: `:nitro` sorts by throughput and makes priority-service-tier endpoints eligible; `:floor` sorts by price and makes flex-tier endpoints eligible. Both are routing variants, not separate models in the models API.
- **Sort partitioning**: `sort.by` + `sort.partition`. `partition: "model"` (default) sorts hosts within each requested model; `partition: "none"` sorts globally across all candidate models and hosts — use it to pick the single best-performing option regardless of which model that turns out to be.
- **Performance thresholds**: `preferred_min_throughput` / `preferred_max_latency` use rolling 5-minute metrics at p50/p75/p90/p99 (higher percentile = more conservative). Endpoints failing a threshold are **demoted to fallback position, not hard-excluded** — a bad-latency host can still serve you if everything else fails.
- **Provider slug targeting**: base slugs like `"google-vertex"` match all regional and variant endpoints; fully-qualified slugs like `"google-vertex/us-east5"` target one specific endpoint. Service-tier endpoints require explicit opt-in.

### Compliance routing

`zdr: true`, `data_collection: "deny"`, and `quantizations` are the three levers that make an aggregator usable under a data policy:

- `zdr: true` — Zero Data Retention endpoints only.
- `data_collection: "deny"` — excludes providers with non-transient logging.
- `quantizations` — pin acceptable weight precision. **Set this on evals and production quality-sensitive paths**; silently landing on an int4 host is a real and hard-to-diagnose quality regression.

Set `require_parameters: true` whenever the request uses non-universal parameters, or a host that ignores them serves silently different behavior with no error.

## Model routing (Auto Router)

> Source: https://openrouter.ai/docs/features/model-routing

Distinct from provider routing: the **Auto Router** picks **which model** answers each prompt. Slugs (2026-12-14): `openrouter/auto` for general traffic, `openrouter/auto-code` for coding agents/harnesses, and `openrouter/auto-beta` as the experimental channel where changes land before reaching `openrouter/auto`. Each slug reads only its own plugin ID (`auto-router` for `openrouter/auto`, `auto-beta-router` for `openrouter/auto-beta`); settings under the other ID are silently ignored.

- `allowed_models`: wildcard patterns (`anthropic/*`) as a hard restriction; `excluded_models`: same syntax, applied after `allowed_models`.
- `cost_tier`: `low`, `medium`, `high` select the routing policy; `xhigh` and `max` are accepted and treated as `high`; omitted = default policy (which costs more per task than the previous generation - set `low` to approximate earlier costs).
- `cost_quality_tradeoff` and `pin_model` are **deprecated** and ignored unless a request falls back to the previous-generation router.
- Saved account defaults on the Routing page apply to all three Auto slugs; request values override them unless "prevent overrides" is on.
- The earlier snapshot's description (about 30 task categories, trailing-7-day community spend ranking) was not re-confirmed on the current page.

**Session stickiness**: the router can pick a different model each turn but avoids switching because switches invalidate the prompt cache; it prefers adjusting reasoning effort first and changes models mainly when the task changes or signals like repeated errors or failing tests appear. Sessions are identified by an explicit `session_id` or a fingerprint of your messages, and also keep requests on the same provider (see OpenRouter's Provider Sticky Routing page for duration and the `x-session-id` header). Check the response `model` field to see who answered.

The Auto Router's ranking depends on community spend patterns, so its choices shift over time. Never use it for reproducible evaluation — pin a model there.

## BYOK (Bring Your Own Key)

> Source: https://openrouter.ai/docs/use-cases/byok

Supply your **own** provider credentials instead of paying OpenRouter's shared-capacity rate; keys are encrypted and used for requests routed to that provider.

- **Prioritized keys** are attempted before shared OpenRouter capacity. **Fallback keys** are used only after shared endpoints fail.
- **"Always use for this provider"** forces all matching requests onto your key with no fallback to shared capacity.
- **Providers described on the page**: OpenAI, Anthropic, Azure (AI Foundry and Azure OpenAI), Amazon Bedrock, Google Vertex AI, Google AI Studio (lab key), Fireworks (data region settings); no complete list given.
- **Fee**: **5% of what the same model/provider would normally cost on OpenRouter**, deducted from your OpenRouter credit balance. The free allowance is now **plan-based and measured by list-price inference cost, not request count**: pay-as-you-go includes **$25,000/month**, enterprise is custom (the earlier snapshot said first 1,000,000 BYOK requests/month).
- **Key setup by provider**: Azure needs either simplified Foundry config or per-deployment setup; AWS Bedrock accepts a simple API key or full AWS IAM credentials; Google Vertex needs a service-account JSON key with appropriate permissions.
- **Guardrail and workspace budgets exclude BYOK spend by default**; turn on "Include BYOK spend" (or `include_byok_in_budgets: true` via the management API) to count what OpenRouter would have charged. Workspace setting applies to all intervals; no effect on a guardrail without a budget limit. A cap you believe is enforcing is not enforcing until you turn this on.

BYOK is the answer to "we want vendor pricing and our own commitments, but we still want routing, fallback, and one observability surface."

## Rate limits and credits

> Source: https://openrouter.ai/docs/api-reference/limits

- Two independent mechanisms: **credit limits** (spend caps tied to balance and per-key caps) and **rate limits** (request-frequency caps plus DDoS protection).
- Limits are governed **globally per account** — "making additional accounts or API keys will not affect your rate limits." Key sharding does not buy throughput.
- **Free model variants** (slugs ending `:free`):

| Lifetime credits purchased | Requests/minute | Requests/day |
|---|---|---|
| < $10 | 20 | 50 |
| ≥ $10 | 20 | 1,000 |

- Check remaining credits and usage: `GET /api/v1/key` (returns `limit`, `limit_remaining`, `limit_reset`, daily/weekly/monthly usage, BYOK usage, `is_free_tier`, `free_model_daily_requests`, and new `budgets` / `effective_budget`; the `rate_limit` object is deprecated). Free-model tier is by all-time credits purchased (>= ~$9-10 unlocks 1,000/day); BYOK requests are not gated by the daily cap.
- **Insufficient balance is HTTP 402**, not 429. Handle them separately. 402 `error.metadata.limit_source` (2026-12-14): `openrouter_in_flight_budget` (prepaid/newer accounts under an in-flight spending budget - wait for `Retry-After` and retry), `openrouter_key_limit` (key credit cap exhausted), `openrouter_credits` (balance cannot cover the request). A negative balance can 402 even free models. Guardrail/workspace budget limits return **403** (`openrouter_guardrail_budget`, `openrouter_workspace_budget`). Mid-stream 429s arrive as SSE events with `finish_reason: "error"`.
- Usage is tracked all-time and in daily/weekly/monthly windows, with **separate tracking for BYOK usage vs OpenRouter-credit usage**.

## Fees and credits

> Source: https://openrouter.ai/docs/faq (fetched 2026-12-25)

- Provider prices are passed through with **no markup**. OpenRouter charges a fee when you **buy credits** (crypto payments have a separate fee). The percentages were not retrievable from the page text: read the live FAQ or pricing page before quoting one.
- BYOK: pay-as-you-go includes $25,000/month of list-price inference with no BYOK fee; above that, 5%.
- Unused credits may be expired one year after purchase. Refunds are available within 24 hours of purchase; platform fees and crypto payments are not refunded.

## Sources

- https://openrouter.ai/docs/faq
- https://openrouter.ai/docs/quickstart
- https://openrouter.ai/docs/api-reference/overview
- https://openrouter.ai/docs/features/provider-routing
- https://openrouter.ai/docs/features/model-routing
- https://openrouter.ai/docs/use-cases/byok
- https://openrouter.ai/docs/api-reference/limits

Fetched: 2026-08-05
Re-verified 2026-12-14: https://openrouter.ai/docs/api-reference/limits, .../features/provider-routing, .../features/model-routing, .../use-cases/byok (quickstart/api-reference overview not re-fetched)
Re-verified 2026-12-25: https://openrouter.ai/docs/faq, .../features/provider-routing, .../use-cases/byok
