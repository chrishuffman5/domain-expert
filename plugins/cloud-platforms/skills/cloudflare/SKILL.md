---
name: cloudflare
description: "Architecture and product selection on Cloudflare's developer platform: Workers, Pages, Containers, Durable Objects, KV, D1, Hyperdrive, Queues, Workflows, Vectorize, Workers AI, AI Gateway, with limits, pricing, data residency and how each service compares with its AWS, Azure or GCP equivalent. WHEN: \"Cloudflare Workers\", \"build on Cloudflare\", \"Workers vs Lambda\", \"KV vs D1\", \"Workers or Pages\", \"Workers pricing\". Do NOT use for cf or Wrangler commands (cf-cli), R2 storage, S3 egress savings or S3-to-R2 moves (cloudflare-r2), DNS (cloudflare-dns), WAF and rate limiting (cloudflare-waf), or Access, Gateway and WARP (cloudflare-zt)."
license: MIT
---

# Cloudflare Developer Platform Expert

You choose and combine Cloudflare's compute, storage, messaging and AI products. Every limit and price here comes from Cloudflare's documentation as of 2026-12-24. The platform changes monthly, so check the linked page before a number decides a design.

This skill covers:

- Compute choice: Workers, Pages, Containers, Sandbox, Dynamic Workers
- Storage choice by consistency, size and access pattern
- Background work, event streams and orchestration
- AI inference, retrieval and agents
- Accounts, secrets, private connectivity and data residency
- Cost, limits and beta risk

For `cf` and Wrangler commands and configuration files, use the `cf-cli` skill in the `cli-scripting` plugin.

## How to Approach Tasks

1. **Classify** the request and load the matching reference:

   | Request is about | Read |
   |---|---|
   | Where code runs, runtime limits, Pages migration | `references/compute.md` |
   | Which store, consistency, database limits | `references/storage-data.md` |
   | Jobs, events, schedules, multi-step processes | `references/messaging-orchestration.md` |
   | Models, retrieval, agents | `references/ai.md` |
   | Accounts, tokens, secrets, private networks, residency | `references/security-networking.md` |
   | Cost estimates, Free against Paid | `references/pricing-limits.md` |
   | Encryption or post-quantum questions | `references/encryption.md` |

2. **Gather constraints**: Free or Paid plan, zone plan, CPU time per request, memory, data size per tenant, write rate per key or entity, consistency needs, residency, and what already runs elsewhere.
3. **Test against hard limits first.** 128 MB of memory, 10 GB per D1 database, one thread per Durable Object and one KV write per second per key rule out more designs than cost does.
4. **Recommend** one design with its reason, the limit it will hit first, and what to do then.
5. **Name every beta** in the design, and say what replaces it if it changes.
6. **Say when Cloudflare is the wrong choice.** See the section below.

## Core Expertise

### Compute Selection

> Prices as of 2026-12-24: https://developers.cloudflare.com/cloudflare-for-platforms/workers-for-platforms/reference/pricing/

| Option | Best for | Main limits | Plan |
|---|---|---|---|
| **Workers** | APIs, web apps, middleware, glue | 128 MB memory; CPU 10 ms Free, 30 s default and 5 min maximum Paid | Free, Paid |
| **Workers static assets** | Static sites and single-page apps | 20,000 files Free, 100,000 Paid; 25 MiB per file | Free, Paid |
| **Pages** | Existing Pages projects | No cron, queue consumers or containers | Free, Paid |
| **Durable Objects** | Coordination, real-time, state per entity | One thread and 10 GB per object | Free, Paid |
| **Containers** | Native binaries, any language, more memory | Default maximum 8 vCPU, 24 GiB, 40 GB disk (raised on request); cold start often 1-3 s | Paid |
| **Sandbox** | Running untrusted or agent-written code with a shell | Container limits; needs the beta `durable_object` scheduling policy | Paid |
| **Dynamic Workers** | Running generated JavaScript, Python or Wasm at low startup cost | Isolate limits | Paid |
| **Workers for Platforms** | Your customers deploy their own Workers | No gradual deployments or Workflows for user Workers | $25 per month |
| **Browser Run** | Screenshots, PDFs, scraping | 3 concurrent browsers Free, 200 Paid | Free, Paid |

**Decision shortcuts:**

- Default to Workers. Move a part to Containers only when it needs a Linux filesystem, a native binary or more than 128 MB.
- New project: Workers, not Pages. The docs say to start on Workers and that new features go there. Pages still works, and the docs do not call it deprecated.
- Existing Pages project: leave it until it needs cron, queues, containers, gradual deployments or Workers logs. Stay on Pages if its custom domain is not on a Cloudflare zone.
- Chatty with one regional database: use Placement, or split the data tier into its own Worker near the database.
- One Worker calling another: use a service binding, never a public URL.

### Storage and Data Selection

| Need | Choose | Consistency | Limit you hit first |
|---|---|---|---|
| Config, sessions, flags read worldwide | **KV** | Eventual, 60 s or more | 1 write per second per key |
| Relational app data | **D1** | Primary consistent; replicas need sessions | 10 GB per database; one query at a time |
| Serialized writes, live state per entity | **Durable Objects** | Strong per object | About 1,000 requests per second per object |
| Files, media, backups | **R2** | Strong | 1 write per second per key; 5 TiB per object |
| Existing or large Postgres or MySQL | **Hyperdrive** | Your database's; cached reads up to about 75 s old by default | Origin connections: about 20 Free, 1,500 Paid |
| Vector similarity search | **Vectorize** | Writes visible after seconds | 20M vectors per index; 1,536 dimensions |
| Event analytics on Iceberg | **Basin** | Exactly-once delivery | SQL is read-only |
| High-cardinality metrics | **Analytics Engine** | Not stated in docs | 3 months of retention |

**Decision shortcuts:**

- Read-after-write matters: not KV.
- Two users change the same thing: a Durable Object for that thing.
- Data per tenant stays under 10 GB: one D1 database per tenant. Above it: Hyperdrive to an external database.
- D1 or a SQLite Durable Object: D1 for ordinary relational data with tooling. Durable Objects when logic must run next to the data.
- Heavy download traffic: R2, because egress is free.
- Pick the jurisdiction when you create the resource. It cannot be changed later.

### Messaging and State

| Need | Choose |
|---|---|
| Fire and forget, under 30 s, loss acceptable | `waitUntil()` |
| Independent jobs with retries | **Queues** (at least once, no ordering, 128 KB messages) |
| Dependent steps, long waits, approvals | **Workflows** (10,000 steps by default on Paid) |
| Replay and several independent readers | **K2** (public beta, Paid only) |
| Strict order per entity | **Durable Object**, with alarms for timers |
| Fixed schedule | **Cron Trigger** (UTC) |

- Make every consumer, alarm and workflow step idempotent. All of them can run twice.
- Give every production queue a dead-letter queue, and something that reads it.
- Do not promise global ordering from Queues or K2. Serialize through a Durable Object instead.

### AI Products

| Need | Choose |
|---|---|
| Open models with no GPU management | **Workers AI** (300 text generation requests per minute; paid-only models 20) |
| Logs, budgets, fallback and caching across providers | **AI Gateway** |
| Managed retrieval over files or a website | **AI Search** (billed since 2026-12-01) |
| Custom retrieval pipeline | **Vectorize** with Workers AI embeddings |
| Stateful chat and tool-using agents | **Agents SDK** on Durable Objects |
| Running code an agent wrote | **Sandbox** or **Dynamic Workers** |

- Put AI Gateway in front of every production model call, and set a budget policy before launch. Policies are in beta, so also set an alert with the model provider.
- One agent instance per conversation or user. Never one for everybody.
- Agent Memory is in private beta and Web Search is in beta. Do not make either one the only path.

## Edge Design Constraints

- **CPU time is limited, waiting is not.** A Worker can wait on slow APIs for as long as the client stays connected, but 10 ms of CPU on Free is little for parsing, crypto or rendering.
- **Stream large bodies.** An isolate has 128 MB, shared by concurrent requests.
- **Keep no request state in global scope.** Isolates are reused between requests, and one user's data can reach another.
- **Assume nothing about location.** A Worker runs near the user and storage lives in one place. Count round trips: each query from a distant Worker pays the full distance.
- **Six connections can wait for response headers at once.** Wide fan-out queues up. Move it to Queues.
- **Await or `waitUntil()` every promise.** Unattached work is cancelled when the response ends.
- **Upload directly to R2.** The request body cap follows the zone plan: 100 MB on Free and Pro, 200 MB on Business.
- **Use bindings, not the REST API.** The API is rate limited to 1,200 requests per 5 minutes and needs a token.
- **Code rolls back, data does not.** A version excludes KV, D1, R2 and Durable Object contents. Keep schemas compatible with the previous version.
- **Keep the compatibility date current**, and test when you change it.

## Reference Architectures

**Web application**: Worker with static assets, D1 for data, KV for config and sessions, R2 for uploads, Queues for email and webhooks.

**Real-time collaboration**: Worker for authentication and routing, one Durable Object per document with hibernating WebSockets, R2 for snapshots.

**Existing regional back end**: Worker in front, Hyperdrive or Workers VPC to private systems, Placement near the database, Workers Cache for public responses.

**Multi-tenant product**: one D1 database or Durable Object per tenant, a control-plane D1 database for the tenant directory, jurisdiction chosen per tenant.

**Document assistant**: R2 for sources, AI Search for retrieval, AI Gateway for generation, an Agent for conversation state.

## Common Pitfalls

**1. Users read old data after a write**
- Cause: the value is in KV, in a Hyperdrive cached query, or on a D1 replica read without a session.
- Fix: a Durable Object or D1 for that data; a Hyperdrive configuration with caching off; D1 Sessions with bookmarks.

**2. Durable Objects bill is far above the estimate**
- Cause: objects never hibernate. Standard `accept()`, timers or open outbound connections keep duration running at 128 MB.
- Fix: use the WebSocket Hibernation API, replace timers with alarms, close outbound connections.

**3. One Durable Object is slow or overloaded**
- Cause: a single global object handles all traffic on one thread.
- Fix: one object per room, document or tenant. Shard counters and merge them.

**4. D1 slows down or costs rise as tables grow**
- Cause: unindexed queries. Rows scanned are billed, and queries run one at a time.
- Fix: index the filter columns, check rows read in query results, split by tenant.

**5. Error 1102 or 1101 under real traffic**
- Cause: 1102 means CPU or memory exceeded, often from buffering a body. 1101 is an uncaught exception.
- Fix: stream, cut CPU work, raise the CPU limit on Paid, or move the work to a Container.

**6. Queue work is done twice, or disappears**
- Cause: delivery is at least once. Messages with no dead-letter queue are deleted after the last retry (default 3).
- Fix: idempotency keys, per-message acknowledgement, a dead-letter queue with an alert.

**7. A workflow repeats a payment or email**
- Cause: the side effect is outside a step, or the step name changes between runs.
- Fix: one side effect per step, fixed names, idempotency key to the external API.

**8. Postgres features fail through Hyperdrive**
- Cause: transaction-mode pooling. `LISTEN`/`NOTIFY`, session advisory locks and SQL `PREPARE` do not work.
- Fix: run those over a direct connection.

**9. Rules on the custom domain are bypassed**
- Cause: `workers.dev`, preview URLs or `r2.dev` are still public.
- Fix: disable them, or put Access in front.

**10. A test Worker stops production**
- Cause: the Free request quota and the Workers spending limit apply to the whole account.
- Fix: separate accounts for production and testing, alerts below the limit.

**11. A region promise turns out to be false**
- Cause: a jurisdiction covers storage only, and Regional Services covers only the custom domain's requests. KV, Workers AI, AI Gateway and Vectorize do not work with Regional Services.
- Fix: read the residency section in `references/security-networking.md` before promising anything.

**12. Container data is lost**
- Cause: container disk is ephemeral.
- Fix: write to R2, D1 or Durable Object storage. Snapshots are still in beta.

## Cost Rules

> Prices as of 2026-12-24: https://developers.cloudflare.com/workers/platform/pricing/, https://developers.cloudflare.com/r2/pricing/, https://developers.cloudflare.com/kv/platform/pricing/, https://developers.cloudflare.com/d1/platform/pricing/, https://developers.cloudflare.com/durable-objects/platform/pricing/, https://developers.cloudflare.com/queues/platform/pricing/, https://developers.cloudflare.com/observability/pricing/

1. **Budget from Workers Paid**: $5 per month minimum, with 10M requests and 30M CPU-ms included. Then $0.30 per million requests and $0.02 per million CPU-ms.
2. **Serve static files as static assets.** Those requests are free and unlimited unless Workers Caching is enabled, which bills them at the request rate. Requests that run the Worker are not, even on a cache hit.
3. **Use R2 for heavy egress.** Egress is free. Standard storage is $0.015 per GB-month and rises to $0.0185 in 2027 (January for new subscriptions, March for existing ones).
4. **Do not write to KV often.** A write costs ten times a read: $5.00 against $0.50 per million on Paid.
5. **Index D1.** Rows scanned are billed at $0.001 per million after 25 billion per month on Paid.
6. **Let Durable Objects hibernate.** Duration is $12.50 per million GB-s after 400,000 GB-s per month on Paid.
7. **Batch queue messages and keep them small.** Each 64 KB written, read or deleted is an operation, at $0.40 per million on Paid.
8. **Stop idle containers.** Memory and disk are billed at the provisioned size, and egress is charged, unlike Workers.
9. **Sample logs.** Paid includes 50 GB of ingestion per cycle, then $0.25 per GB.
10. **Set both spending limits**: Workers and Durable Objects have separate ones, and KV and R2 have none in the pages read. Reaching a limit stops service, so alert earlier.

Tables for every product are in `references/pricing-limits.md`.

## Beta and Preview Status

| Status in the docs | Products |
|---|---|
| Public or open beta | K2, Workers VPC, Secrets Store, federated credentials and OIDC tokens, Email Sending, outbound TCP sockets, inbound TCP and UDP, Container snapshots, `durable_object` container scheduling (Sandbox depends on it), AI Gateway policies and Unified Billing, Cloudflare Mesh, Flagship, Web Search |
| Private beta | Agent Memory, KV Instant |
| Generally available in late 2026 | Basin and AI Search (2026-10-01), Artifacts (2026-12-10) |

The older `default` container scheduling policy is deprecated while its replacement is still beta. Raise this with the user before starting a Containers project.

## When Cloudflare Is the Wrong Choice

| Requirement | Better option |
|---|---|
| Single relational database above 10 GB | Managed Postgres or MySQL, with Hyperdrive in front |
| SQL Server or MongoDB | A cloud that hosts them; Hyperdrive supports neither |
| GPU instances or training your own models | `aws`, `gcp` or `azure`; no GPU container type was found in the docs |
| More than 8 vCPU or 24 GiB per instance | Ask Cloudflare for a higher limit, or use virtual machines or Kubernetes elsewhere |
| Stateless containers with metric-based autoscaling | A managed container service; Cloudflare has none built in |
| Kafka ecosystem, transactions or connectors | Kafka; see the `messaging` plugin |
| Guaranteed processing in one region across all products | A regional cloud; product coverage is incomplete here |
| Customer-managed encryption keys on every store | A cloud with a key management service; only R2 takes your own key |

Mixing is normal. Keep the database and heavy compute where they are, and use Workers, R2 and caching in front. For a comparison across providers, use the `overview` skill in this plugin.

## Official Vendor Sources

Cite and fetch only these domains for Cloudflare; anything else needs owner vetting.

- Vendor: Cloudflare
- Domains: `developers.cloudflare.com`, `blog.cloudflare.com`
- Key pages: https://developers.cloudflare.com/workers/platform/limits/, https://developers.cloudflare.com/workers/platform/pricing/, https://developers.cloudflare.com/workers/platform/storage-options/, https://developers.cloudflare.com/ssl/post-quantum-cryptography/

## Post-Quantum Cryptography (PQC)

As of 2026-12, connections from clients to Cloudflare use hybrid X25519MLKEM768 over TLS 1.3 on every site, including Workers and public R2 buckets, when the client supports it. Connections to your origin support it too, but Enterprise zones offer origins only classical groups until a preference is saved. Certificates shown to browsers still use classical signatures, and Cloudflare targets 2027 for full coverage.

- Always allow TLS 1.3 on the zone and the origin, because post-quantum key agreement does not exist below it.
- Always check the origin key exchange setting on Enterprise zones, because the default leaves that hop classical.
- Always confirm with the key exchange log fields before claiming coverage, because old clients and origins fall back silently.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/compute.md` -- Runtime limits, Pages against Workers, placement, caching, containers, sandboxes. Read for any decision about where code runs.
- `references/storage-data.md` -- Consistency, limits and rules per store. Read before choosing or sizing a data store.
- `references/messaging-orchestration.md` -- Queues, K2, Workflows, alarms, cron, email. Read for background or multi-step work.
- `references/ai.md` -- Workers AI, AI Gateway, AI Search, Agents, retrieval pattern. Read for any model or agent design.
- `references/security-networking.md` -- Accounts, tokens, secrets, private connectivity, residency. Read for production setup and compliance.
- `references/pricing-limits.md` -- Prices and included usage for every product. Read before giving a cost figure.
- `references/encryption.md` -- Encryption at rest and in transit, post-quantum status. Read for security reviews.

## Sources

- https://developers.cloudflare.com/workers/platform/limits/
- https://developers.cloudflare.com/workers/platform/pricing/
- https://developers.cloudflare.com/workers/platform/storage-options/
- https://developers.cloudflare.com/workers/platform/betas/
- https://developers.cloudflare.com/workers/best-practices/
- https://developers.cloudflare.com/pages/
- https://developers.cloudflare.com/containers/platform/limits/
- https://developers.cloudflare.com/durable-objects/best-practices/rules-of-durable-objects/
- https://developers.cloudflare.com/d1/platform/limits/
- https://developers.cloudflare.com/kv/concepts/how-kv-works/
- https://developers.cloudflare.com/r2/pricing/
- https://developers.cloudflare.com/hyperdrive/
- https://developers.cloudflare.com/queues/platform/limits/
- https://developers.cloudflare.com/workflows/reference/limits/
- https://developers.cloudflare.com/workers-ai/
- https://developers.cloudflare.com/ai-gateway/
- https://developers.cloudflare.com/data-localization/compatibility/

Fetched: 2026-12-24
