# Cloudflare AI Products

Read this when designing inference, retrieval, agents or model governance on Cloudflare. For agent frameworks and model choice in general, use the skills in the `ai` plugin.

## Choosing

> Source: https://developers.cloudflare.com/workers-ai/

| Need | Choose | Status |
|---|---|---|
| Run an open model without managing GPUs | Workers AI | Generally available |
| One control point for several model providers | AI Gateway | Available on all plans |
| Managed retrieval over documents or a website | AI Search | Generally available since 2026-10-01 |
| Your own embeddings, chunking and ranking | Vectorize plus Workers AI | Generally available |
| Stateful agents with chat, tools and schedules | Agents SDK on Durable Objects | Some capabilities are experimental |
| An agent that drives a browser | Browser Run | See `compute.md` |
| Run code an agent wrote | Sandbox or Dynamic Workers | See `compute.md` |
| Memory shared across agent sessions | Agent Memory | Private beta |
| Live web results for a model | Web Search | Beta |

## Workers AI

> Prices as of 2026-12-24: https://developers.cloudflare.com/workers-ai/platform/pricing/

> Source: https://developers.cloudflare.com/workers-ai/platform/pricing/

- Priced in neurons: $0.011 per 1,000. Both Free and Paid plans get 10,000 neurons per day at no charge.
- Some frontier models need Workers Paid or prepaid AI Gateway credits. Check the model page before committing to one.

> Source: https://developers.cloudflare.com/workers-ai/platform/limits/

| Task | Rate limit |
|---|---|
| Text generation | 300 requests per minute |
| Text generation, paid-only models | 20 per minute, 50 with prepaid credits |
| Text embeddings | 3,000 per minute (1,500 for some models) |

- Design for the limit from the start: use the batch API for offline work, retry with backoff, and put AI Gateway in front with a fallback model.

> Source: https://developers.cloudflare.com/workers-ai/platform/data-usage/

- Cloudflare states that it does not use customer content to train models. Third-party models reached through AI Gateway follow their provider's terms.
- Workers AI is not compatible with Regional Services, so do not use it where inference must stay in one region.

## AI Gateway

> Source: https://developers.cloudflare.com/ai-gateway/

Put AI Gateway in front of every production model call. It adds logs, caching, rate limits, budgets, fallbacks and routing without changing the application's logic.

> Source: https://developers.cloudflare.com/ai-gateway/configuration/authentication/

- New gateways require authentication, and it cannot be turned off once on. Give HTTP clients a Cloudflare API token. Worker bindings are already authenticated.

> Source: https://developers.cloudflare.com/ai-gateway/features/caching/

- Caching is off by default and matches only identical requests. Do not count on it to cut the cost of free-form chat. Never cache personalized answers without a per-user key.

> Source: https://developers.cloudflare.com/ai-gateway/features/unified-billing/

- Unified Billing (beta) pays third-party providers from Cloudflare credits, with a 5% fee when you buy credits.
- With your own stored key, only the one under the `default` alias is used on binding and unified endpoints. Otherwise the request falls through to Unified Billing. Set the gateway to require provider credentials when that must never happen.
- Zero Data Retention routing covers Unified Billing requests only, not requests made with your own key.

> Source: https://developers.cloudflare.com/ai-gateway/features/policies/

- Set a budget before opening a feature to the public. Token cost, not request count, is the exposure.
- Use policies (beta) for budgets and for who may call which model. The older spend limits setting is deprecated; existing rules work until you migrate them.
- A policy that blocks a caller returns 403. A used-up budget returns 429, so handle both.

> Source: https://developers.cloudflare.com/ai-gateway/reference/limits/

- Gateways per account: 10 on Free, 20 on Paid. Use one per application or environment, not one per customer.

## AI Search

> Prices as of 2026-12-24: https://developers.cloudflare.com/ai-search/platform/limits-pricing/

> Source: https://developers.cloudflare.com/ai-search/

- AI Search ingests, chunks, embeds, indexes and retrieves. It includes its own storage and vector index, so do not also build on Vectorize for the same corpus.
- Data sources are R2, websites and built-in storage. D1 as a source is in beta.

> Source: https://developers.cloudflare.com/ai-search/platform/limits-pricing/

| Limit | Free | Paid |
|---|---|---|
| Instances per account | 100 | 5,000 by default; more at $0.10 each per month |
| Files per instance | 100,000 | 1,000,000 (500,000 with hybrid search) |

- Billing started on 2026-12-01. Designs made while it was free need a new cost estimate. See `pricing-limits.md`.

> Source: https://developers.cloudflare.com/ai-search/configuration/indexing/syncing/

- A sync runs every 24 hours by default. Trigger one after important changes, or tell users that answers can lag.

Choose Vectorize when you need your own embedding model, custom chunking, or vectors that are not documents. Choose AI Search for everything else.

## Agents

> Source: https://developers.cloudflare.com/agents/

- An agent is a Durable Object: one instance per conversation, user or task, with its own SQLite state, WebSockets and schedules. Every Durable Object rule in `storage-data.md` applies.
- Never put all users in one agent instance. It is single-threaded and mixes their state.

> Source: https://developers.cloudflare.com/agents/platform/limits/

- State is capped at 10 GB per agent on Paid. CPU is 30 s per request and refreshes with each new request or message. Move long tool runs to a Workflow.

> Source: https://developers.cloudflare.com/agents/concepts/workflows/

- Use the agent for conversation and live state. Hand off multi-step jobs that must survive failure to Workflows.

## Retrieval pattern

> Source: https://developers.cloudflare.com/vectorize/

1. Store source documents in R2 and their metadata in D1.
2. Send each change to a Queue. The consumer chunks, embeds with Workers AI and upserts to Vectorize.
3. At query time, embed the question with the same model, query with a metadata or namespace filter for the tenant, then fetch full text from D1 or R2.
4. Generate through AI Gateway.

- Use the same embedding model for documents and queries. Dimensions are fixed at index creation, so a new model needs a new index.
- Upserts become visible after a few seconds. Do not test read-after-write.
- Enforce tenant isolation in the filter your code builds, never in the prompt.

## Preview products

> Source: https://developers.cloudflare.com/agent-memory/

- Agent Memory is in private beta and not billed yet.

> Source: https://developers.cloudflare.com/web-search/

- Web Search is in beta and uses third-party providers.

Do not make either one the only path in a production design.

## Sources

- https://developers.cloudflare.com/workers-ai/
- https://developers.cloudflare.com/workers-ai/platform/pricing/
- https://developers.cloudflare.com/workers-ai/platform/limits/
- https://developers.cloudflare.com/workers-ai/platform/data-usage/
- https://developers.cloudflare.com/ai-gateway/
- https://developers.cloudflare.com/ai-gateway/configuration/authentication/
- https://developers.cloudflare.com/ai-gateway/features/caching/
- https://developers.cloudflare.com/ai-gateway/features/unified-billing/
- https://developers.cloudflare.com/ai-gateway/features/policies/
- https://developers.cloudflare.com/ai-gateway/reference/limits/
- https://developers.cloudflare.com/ai-search/
- https://developers.cloudflare.com/ai-search/platform/limits-pricing/
- https://developers.cloudflare.com/ai-search/configuration/indexing/syncing/
- https://developers.cloudflare.com/agents/
- https://developers.cloudflare.com/agents/platform/limits/
- https://developers.cloudflare.com/agents/concepts/workflows/
- https://developers.cloudflare.com/vectorize/
- https://developers.cloudflare.com/agent-memory/
- https://developers.cloudflare.com/web-search/

Fetched: 2026-12-24
