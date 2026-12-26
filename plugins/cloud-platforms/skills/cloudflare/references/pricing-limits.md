# Cloudflare Developer Platform Pricing

Read this when estimating cost, comparing Free with Paid, or explaining a bill. Runtime limits are in `compute.md`, `storage-data.md` and `messaging-orchestration.md`. All prices are US dollars as published in the docs on 2026-12-24. Check the linked page before quoting a figure to a customer.

## Plan structure

> Prices as of 2026-12-24: https://developers.cloudflare.com/workers/platform/pricing/

- Workers Paid costs at least $5 per month per account. It raises limits and includes usage across Workers, KV, D1, Durable Objects, Queues and more.
- On Free, a product stops at its daily limit instead of billing. Do not run production on Free.
- Workers Paid is separate from the zone plan (Free, Pro, Business, Enterprise).

## Compute

> Prices as of 2026-12-24: https://developers.cloudflare.com/workers/platform/pricing/

| Item | Free | Included in Paid | Then |
|---|---|---|---|
| Requests | 100,000 per day | 10M per month | $0.30 per million |
| CPU time | 10 ms per invocation | 30M CPU-ms per month | $0.02 per million CPU-ms |
| Static asset requests | Free, unlimited | Free, unlimited | None, unless Workers Caching is enabled: then the request rate |
| Logpush for Workers | Not available | 10M log events per month | $0.05 per million |

- Not billed: wall-clock duration, egress from Workers, subrequests, and WebSocket messages passed through a Worker. Service binding calls add no request fee.
- Worked example from the docs: 15M requests at 7 ms each cost $8.00 per month, which is $5.00 base, $1.50 requests and $1.50 CPU.
- A Worker runs before the zone cache, so cached responses still cost a request. Narrow the route instead of excluding paths in code.

> Prices as of 2026-12-24: https://developers.cloudflare.com/containers/platform/pricing/

| Containers | Included in Paid | Then |
|---|---|---|
| Memory (provisioned) | 25 GiB-hours per month | $0.0000025 per GiB-second |
| CPU (active use) | 375 vCPU-minutes per month | $0.000020 per vCPU-second |
| Disk (provisioned) | 200 GB-hours per month | $0.00000007 per GB-second |
| Egress, North America and Europe | 1 TB | $0.025 per GB |
| Egress, Oceania, Korea and Taiwan | 500 GB | $0.05 per GB |
| Egress, elsewhere | 500 GB | $0.04 per GB |

- Containers do pay egress, even to R2. Workers and Durable Object charges come on top. Memory and disk are billed at the provisioned size while the instance runs, so set a short idle timeout.

> Prices as of 2026-12-24: https://developers.cloudflare.com/dynamic-workers/pricing/

- Dynamic Workers: 1,000 unique per month included, then $0.002 per Dynamic Worker per day, plus requests and CPU at Workers rates.

> Prices as of 2026-12-24: https://developers.cloudflare.com/cloudflare-for-platforms/workers-for-platforms/reference/pricing/

- Workers for Platforms: $25 per month, including 20M requests, 60M CPU-ms and 1,000 scripts. Then $0.30 per million requests, $0.02 per million CPU-ms and $0.02 per script.

> Prices as of 2026-12-24: https://developers.cloudflare.com/browser-run/pricing/

- Browser Run: 10 browser hours per month included in Paid, then $0.09 per hour. 10 concurrent browsers included, then $2.00 each, on the monthly average of daily peaks.

## Storage and data

> Prices as of 2026-12-24: https://developers.cloudflare.com/r2/pricing/

| R2 | Free tier per month | Standard | Infrequent Access |
|---|---|---|---|
| Storage | 10 GB-month | $0.015 per GB-month (changing, see below) | $0.01 per GB-month, 30-day minimum |
| Class A (writes, lists) | 1M | $4.50 per million | $9.00 per million |
| Class B (reads) | 10M | $0.36 per million | $0.90 per million |
| Retrieval | None | None | $0.01 per GB |
| Egress | Free | Free | Free |

- The Standard storage price rises to $0.0185 per GB-month: from 2027-01-01 for new subscriptions, from 2027-03-15 for existing ones, and at renewal for contracts. Use the new price in any 2027 estimate. The Workers pricing page already shows it.
- The free tier covers Standard storage only.

> Prices as of 2026-12-24: https://developers.cloudflare.com/kv/platform/pricing/

| KV | Free | Included in Paid | Then |
|---|---|---|---|
| Reads | 100,000 per day | 10M per month | $0.50 per million |
| Writes, deletes, lists (each) | 1,000 per day | 1M per month | $5.00 per million |
| Storage | 1 GB | 1 GB | $0.50 per GB-month |

- A write costs ten times a read, and reads of missing keys are billed.

> Prices as of 2026-12-24: https://developers.cloudflare.com/d1/platform/pricing/

| D1 | Free | Included in Paid | Then |
|---|---|---|---|
| Rows read | 5M per day | 25B per month | $0.001 per million |
| Rows written | 100,000 per day | 50M per month | $1.00 per million |
| Storage | 5 GB | 5 GB | $0.75 per GB-month |

- Billing counts rows scanned, not rows returned. A missing index turns one lookup into a full-table charge. Each index adds a written row per write.

> Prices as of 2026-12-24: https://developers.cloudflare.com/durable-objects/platform/pricing/

| Durable Objects | Free | Included in Paid | Then |
|---|---|---|---|
| Requests | 100,000 per day | 1M per month | $0.15 per million |
| Duration | 13,000 GB-s per day | 400,000 GB-s per month | $12.50 per million GB-s |
| SQLite rows | As D1 | As D1 | As D1 |
| SQLite storage | 5 GB | 5 GB-month | $0.20 per GB-month |

- Duration is billed at 128 MB while an object is active or cannot hibernate. This is the usual cause of a surprising bill. Incoming WebSocket messages count 20 to 1 request.

> Prices as of 2026-12-24: https://developers.cloudflare.com/hyperdrive/platform/pricing/

- Hyperdrive has no charge of its own. Free allows 100,000 queries per day; Paid is unlimited.

> Prices as of 2026-12-24: https://developers.cloudflare.com/vectorize/platform/pricing/

- Vectorize on Paid: 50M queried vector dimensions per month, then $0.01 per million; 10M stored, then $0.05 per 100 million. Free: 30M queried and 5M stored.

> Prices as of 2026-12-24: https://developers.cloudflare.com/basin/platform/pricing/

- Basin: ingress is free. SQL transforms cost $0.04 per GB after 50 GB. Delivery after 50 GB costs $0.03 per GB as JSON or $0.06 as Parquet or Iceberg. Catalog operations cost $9 per million after 1M. SQL queries cost $2.50 per TB scanned after 10 GB, with a 10 MB minimum. Compaction costs $0.005 per GB after 10 GB and $2 per million objects after 1M. R2 charges are extra.

> Prices as of 2026-12-24: https://developers.cloudflare.com/artifacts/platform/pricing/

- Artifacts on Paid: 10,000 operations per month, then $0.15 per 1,000; 1 GB, then $0.50 per GB-month.

### Fees per resource

> Prices as of 2026-12-24: https://developers.cloudflare.com/d1/platform/pricing/

Paid accounts pay $0.10 per resource per month above these counts, even when the resource is idle. Include this in designs with one resource per tenant.

| Resource | Included |
|---|---|
| R2 buckets, D1 databases | 100,000 each |
| Vectorize indexes | 50,000 |
| Queues | 10,000 |
| AI Search instances | 5,000 (default limit) |
| KV namespaces | 1,000 |

## Messaging and orchestration

> Prices as of 2026-12-24: https://developers.cloudflare.com/queues/platform/pricing/

- Queues: 10,000 operations per day on Free. Paid includes 1M per month, then $0.40 per million. One operation is 64 KB, and a message normally takes three: write, read, delete.

> Prices as of 2026-12-24: https://developers.cloudflare.com/workflows/reference/pricing/

- Workflows: requests and CPU at Workers rates. Steps: 3,000 per day on Free; Paid includes 500,000 per month, then $0.80 per 100,000. Storage: 1 GB-month, then $0.20 per GB-month.

> Prices as of 2026-12-24: https://developers.cloudflare.com/k2/platform/pricing/

- K2 is not billed during the beta. Announced prices: $0.04 per GB in, $0.04 per GB out, $0.02 per GB-month, with 30 days of notice before billing starts.

> Prices as of 2026-12-24: https://developers.cloudflare.com/email-service/platform/pricing/

- Email Sending: 3,000 messages per month included in Paid, then $0.35 per 1,000. Inbound routing is unlimited.

## AI

> Prices as of 2026-12-24: https://developers.cloudflare.com/workers-ai/platform/pricing/

- Workers AI: 10,000 neurons per day free on both plans, then $0.011 per 1,000 neurons on Paid.

> Prices as of 2026-12-24: https://developers.cloudflare.com/ai-search/platform/limits-pricing/

- AI Search, billed since 2026-12-01. Included each month: 5M ingestion tokens, 10 GB-month, 1,000 semantic and 1,000 full-text queries. Then $0.75 per million tokens, $2.00 per GB-month, $0.75 per 1,000 semantic queries and $0.10 per 1,000 full-text queries. Images add $0.50 per million tokens.

> Prices as of 2026-12-24: https://developers.cloudflare.com/ai-gateway/reference/pricing/

- AI Gateway core features are free. Unified Billing adds a 5% fee on credits. Policies and Unified Billing are in beta. In accounts whose first gateway was created on or after 2026-09-24, logs are billed as observability data.

## Observability

> Prices as of 2026-12-24: https://developers.cloudflare.com/observability/pricing/

- In effect since 2026-12-01. Free: 0.5 GB per day, kept 7 days. Paid: 50 GB ingested and 10 GB-month stored per cycle, then $0.25 per GB ingested and $0.10 per GB-month.
- The allowance is shared by Workers Logs, traces, Containers logs, R2 data access logs and new AI Gateway logs. Set a sampling rate on busy Workers.

> Prices as of 2026-12-24: https://developers.cloudflare.com/analytics/analytics-engine/pricing/

- Analytics Engine is documented as not currently billed. Published Paid rates: 10M data points, then $0.25 per million; 1M read queries, then $1.00 per million.

## Spending limits

> Source: https://developers.cloudflare.com/workers/platform/spend-management/

- The Workers limit covers requests and CPU for the whole account. At the limit, new invocations fail with Error 1103. It excludes KV, R2 and Durable Objects, and it is not an exact cap.

> Source: https://developers.cloudflare.com/durable-objects/platform/spend-management/

- Durable Objects have their own limit. At the limit, new requests, SQL queries and new alarms are rejected. Open WebSockets and running requests can still add cost, and an alarm held for more than seven days is deleted.
- Set alerts below both limits. A limit prevents a runaway bill by causing an outage, so agree on the threshold with the service owner.

## Sources

- https://developers.cloudflare.com/workers/platform/pricing/
- https://developers.cloudflare.com/workers/platform/spend-management/
- https://developers.cloudflare.com/containers/platform/pricing/
- https://developers.cloudflare.com/dynamic-workers/pricing/
- https://developers.cloudflare.com/cloudflare-for-platforms/workers-for-platforms/reference/pricing/
- https://developers.cloudflare.com/browser-run/pricing/
- https://developers.cloudflare.com/r2/pricing/
- https://developers.cloudflare.com/kv/platform/pricing/
- https://developers.cloudflare.com/d1/platform/pricing/
- https://developers.cloudflare.com/durable-objects/platform/pricing/
- https://developers.cloudflare.com/durable-objects/platform/spend-management/
- https://developers.cloudflare.com/hyperdrive/platform/pricing/
- https://developers.cloudflare.com/vectorize/platform/pricing/
- https://developers.cloudflare.com/basin/platform/pricing/
- https://developers.cloudflare.com/artifacts/platform/pricing/
- https://developers.cloudflare.com/queues/platform/pricing/
- https://developers.cloudflare.com/workflows/reference/pricing/
- https://developers.cloudflare.com/k2/platform/pricing/
- https://developers.cloudflare.com/email-service/platform/pricing/
- https://developers.cloudflare.com/workers-ai/platform/pricing/
- https://developers.cloudflare.com/ai-search/platform/limits-pricing/
- https://developers.cloudflare.com/ai-gateway/reference/pricing/
- https://developers.cloudflare.com/observability/pricing/
- https://developers.cloudflare.com/analytics/analytics-engine/pricing/

Fetched: 2026-12-24
