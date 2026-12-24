# Cloudflare Storage and Data

Read this when choosing a data store, checking a consistency claim, or sizing against a storage limit. Prices are in `pricing-limits.md`.

## Choosing a store

> Source: https://developers.cloudflare.com/workers/platform/storage-options/

| Store | Shape | Consistency | Choose for | Hard edge |
|---|---|---|---|---|
| KV | Key-value, global reads | Eventual; other locations can lag 60 s or more | Config, sessions, routing data read far more than written | 1 write per second per key |
| D1 | Managed SQLite, HTTP API | Primary is consistent; replicas lag, and sessions keep order | Relational app data, many small databases | 10 GB per database, single-threaded |
| Durable Objects (SQLite) | Compute plus private storage per object | Strong, serialized per object | Coordination, real-time rooms, per-entity state | One thread per object, 10 GB per object |
| R2 | Objects, S3-compatible | Strong | Files, media, backups, data lake | 1 write per second per key |
| Hyperdrive | Pool and cache in front of your own Postgres or MySQL | Your database's; cached reads can be stale | Existing or large (1 TB+) databases | Origin connection limit |
| Vectorize | Vector index | Writes visible after a few seconds | Similarity search with your own embeddings | 20M vectors per index |
| Basin | Iceberg tables on R2, with ingestion and SQL | Exactly-once delivery to R2 | Analytics over event data | SQL is read-only |
| Analytics Engine | Time-series data points | Not stated | High-cardinality usage metrics | 3 months of retention |
| Artifacts | Versioned storage that speaks Git | Not stated | Repos for agents and generated code | Paid: 1 GB per repo (10 GB if created before 2026-09-29); Free: 32 MB |

Ask in this order: does one entity need serialized writes (Durable Objects)? Is it relational (D1 under 10 GB, Hyperdrive above)? Is it a file (R2)? Is it read everywhere and rarely written (KV)?

## KV

> Source: https://developers.cloudflare.com/kv/concepts/how-kv-works/

- A change is usually visible at once where it was made, and can take 60 s or more elsewhere. Missing keys are cached too, so a key read before it exists can keep reading as missing.
- Never use KV for counters, locks, balances or read-after-write flows. Use a Durable Object.

> Source: https://developers.cloudflare.com/kv/platform/limits/

| Limit | Value |
|---|---|
| Value, key, metadata size | 25 MiB, 512 bytes, 1,024 bytes |
| Writes to one key | 1 per second (all plans) |
| Operations per Worker invocation | 1,000 |
| Free plan per day | 100,000 reads; 1,000 each of writes, deletes and lists |
| Minimum `cacheTtl` | 30 s (default 60 s) |

## D1

> Source: https://developers.cloudflare.com/d1/platform/limits/

| Limit | Free | Paid |
|---|---|---|
| Database size | 500 MB | 10 GB (cannot be raised) |
| Storage per account | 5 GB | 1 TB (can be raised) |
| Databases per account | 10 | 1,000,000 |
| Time Travel (point-in-time restore) | 7 days | 30 days |

- Limits on both plans: 30 s per query, 100 columns per table, 2 MB per row, 100 bound parameters, 100 KB per SQL statement.
- One database runs queries one at a time. Average query time sets the ceiling: about 1,000 queries per second at 1 ms, about 10 at 100 ms. Index first, then split by tenant.
- Because a database cannot pass 10 GB, plan one database per tenant or entity from the start when growth is likely.

> Source: https://developers.cloudflare.com/d1/best-practices/read-replication/

- Read replicas are asynchronous and cost nothing extra. Use the Sessions API and pass bookmarks, or a user can miss their own write. All writes go to the primary.

## Durable Objects

> Source: https://developers.cloudflare.com/durable-objects/best-practices/rules-of-durable-objects/

- Make one object per unit of coordination: a room, a document, a customer. Never one global object. It is single-threaded, and it becomes the bottleneck for the whole application.
- Derive IDs from names so every request reaches the same object. Use parent and child objects when one entity gets hot.
- Keep state in storage, not only in memory: an idle object is hibernated or evicted.

> Source: https://developers.cloudflare.com/durable-objects/platform/limits/

| Limit | Free | Paid |
|---|---|---|
| Classes per account | 100 | 500 |
| Storage per account | 5 GB | Unlimited |
| Storage per SQLite object | 10 GB inside a 5 GB account cap, or 1 GB: the docs conflict, so plan for 1 GB | 10 GB |
| Requests per object | 1,000 per second (soft, not guaranteed) | Same |
| CPU per request | 30 s default, up to 5 min | Same |
| WebSocket message received | 32 MiB | 32 MiB |

- Use the SQLite backend. Free plans have no other, and since 2026-07-09 accounts without existing key-value-backed namespaces cannot create them.
- Point-in-time recovery covers the last 30 days on SQLite objects.

> Source: https://developers.cloudflare.com/durable-objects/best-practices/websockets/

- Use the Hibernation API (`acceptWebSocket()`) for WebSockets. Standard `accept()`, timers and pending I/O keep the object in memory, and duration is billed the whole time.

> Source: https://developers.cloudflare.com/durable-objects/reference/data-location/

- An object is created near the first request and does not move. A location hint works only on the first `get()` and is best effort. Create objects from the user's request, not from a central job.

D1 or a SQLite Durable Object: choose D1 for ordinary relational data with tooling and HTTP access; choose Durable Objects when logic must run beside the data and serialize writes.

## R2

> Source: https://developers.cloudflare.com/r2/platform/limits/

| Limit | Value |
|---|---|
| Object size | 5 TiB |
| Single-part upload | 5 GiB (multipart up to 10,000 parts) |
| Writes to the same key | 1 per second (then HTTP 429) |
| Buckets per account | 1,000,000 |

> Source: https://developers.cloudflare.com/r2/reference/consistency/

- Reads, writes, deletes and lists are strongly consistent. Two things relax that: permission changes can take up to a minute, and a custom domain with caching can serve old objects.

> Source: https://developers.cloudflare.com/r2/buckets/public-buckets/

- Serve production traffic from a custom domain, never from `r2.dev`. That address is rate-limited and has no WAF, cache or Access.
- Disable `r2.dev` when Access or WAF protects the custom domain, or the bucket stays public through the other address.
- Choose Infrequent Access only for objects kept 30 days or more and rarely read: it has a 30-day minimum and a retrieval fee.

> Source: https://developers.cloudflare.com/r2/data-migration/

- Migrate all at once with Super Slurper. Use Sippy to copy objects as they are requested, which avoids an upfront egress bill.

## Hyperdrive

> Source: https://developers.cloudflare.com/hyperdrive/reference/supported-databases-and-features/

- Supports PostgreSQL 9.0-18.x, MySQL 5.7-8.x, MariaDB and compatible engines. SQL Server and MongoDB are not supported, and D1 does not need it.
- Pooling is in transaction mode. Session-level advisory locks, `LISTEN`/`NOTIFY` and SQL `PREPARE` do not work. Run those over a direct connection.

> Source: https://developers.cloudflare.com/hyperdrive/concepts/query-caching/

- Query caching is on by default: 60 s fresh, 15 s stale while revalidating. Writes do not invalidate it. Create a second configuration with caching off for reads that must be current.

> Source: https://developers.cloudflare.com/hyperdrive/configuration/tune-connection-pool/

- The origin connection limit is soft: about 20 on Free, up to 1,500 per configuration on Paid, never below 5. Set it below the database's own maximum.

## Vectorize

> Source: https://developers.cloudflare.com/vectorize/platform/limits/

- Per index: 20,000,000 vectors, 1,536 dimensions, 10 metadata indexes, 10 KiB of metadata per vector. `topK` is 100, or 50 when returning values or metadata.
- Dimensions and metric are fixed when you create the index. Create metadata indexes before inserting vectors that need filtering.
- Use AI Search instead when you want ingestion, chunking and retrieval managed for you. See `ai.md`.

## Basin

> Source: https://developers.cloudflare.com/basin/

- Basin covers what were Pipelines, R2 Data Catalog and R2 SQL. It has been generally available since 2026-10-01.
- Pipelines needs Workers Paid. SQL has no DML or DDL. Connect another Iceberg engine for writes.
- Do not use it as a low-latency application database.

## Jurisdiction and location

> Source: https://developers.cloudflare.com/kv/reference/data-location/

- KV, D1, Durable Objects, R2, Queues and Workflows accept a jurisdiction at creation: `eu`, `us` or `fedramp`. It cannot be changed later, so decide before creating production resources. R2 `fedramp` needs Enterprise.
- A KV jurisdiction covers durable storage only. Cached copies can be kept elsewhere.
- Location hints are performance requests, not residency guarantees. See `security-networking.md` for the Data Localization Suite.

## Sources

- https://developers.cloudflare.com/workers/platform/storage-options/
- https://developers.cloudflare.com/kv/concepts/how-kv-works/
- https://developers.cloudflare.com/kv/platform/limits/
- https://developers.cloudflare.com/kv/reference/data-location/
- https://developers.cloudflare.com/d1/platform/limits/
- https://developers.cloudflare.com/d1/best-practices/read-replication/
- https://developers.cloudflare.com/durable-objects/best-practices/rules-of-durable-objects/
- https://developers.cloudflare.com/durable-objects/best-practices/websockets/
- https://developers.cloudflare.com/durable-objects/platform/limits/
- https://developers.cloudflare.com/durable-objects/reference/data-location/
- https://developers.cloudflare.com/r2/platform/limits/
- https://developers.cloudflare.com/r2/reference/consistency/
- https://developers.cloudflare.com/r2/buckets/public-buckets/
- https://developers.cloudflare.com/r2/data-migration/
- https://developers.cloudflare.com/hyperdrive/reference/supported-databases-and-features/
- https://developers.cloudflare.com/hyperdrive/concepts/query-caching/
- https://developers.cloudflare.com/hyperdrive/configuration/tune-connection-pool/
- https://developers.cloudflare.com/vectorize/platform/limits/
- https://developers.cloudflare.com/basin/

Fetched: 2026-12-24
