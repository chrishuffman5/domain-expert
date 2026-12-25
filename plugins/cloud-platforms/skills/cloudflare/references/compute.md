# Cloudflare Compute

Read this when choosing between Workers, Pages, Containers, Sandbox, Dynamic Workers, Workers for Platforms and Browser Run, or when a design is close to a runtime limit. Prices are in `pricing-limits.md`. For `cf` or Wrangler commands, use the `cf-cli` skill in the `cli-scripting` plugin.

## Workers runtime model

> Source: https://developers.cloudflare.com/workers/platform/limits/

Workers run in V8 isolates, not in a VM or container per request. Supported languages are JavaScript, TypeScript, Python and Rust, plus WebAssembly.

| Limit | Workers Free | Workers Paid |
|---|---|---|
| Requests | 100,000 per day (resets 00:00 UTC, then Error 1027) | No limit |
| CPU time per HTTP request | 10 ms | 30 s default, up to 5 min |
| CPU time per Cron Trigger | 10 ms | Interval under 1 hour: 30 s default, up to 5 min. 1 hour or more: 15 min |
| Memory per isolate | 128 MB | 128 MB |
| Subrequests per invocation | 50 external, 1,000 to Cloudflare services | 10,000 default, raisable to 10 million |
| Connections waiting for response headers | 6 | 6 |
| Worker size (uncompressed) | 64 MiB | 64 MiB |
| Startup time | 1 s (error 10021) | 1 s |
| Workers per account | 100 | 500 |
| Cron Triggers per account | 5 | 1,000 |
| Environment variables | 64 per Worker, 5 KB each | 128 per Worker, 5 KB each |

- CPU time excludes waiting on I/O. Judge a workload by compute, not by latency.
- HTTP requests have no wall-clock limit while the client stays connected. `waitUntil()` work gets 30 s after the response. Cron, queue consumer and Durable Object alarm handlers get 15 minutes of wall time.
- The 128 MB is shared by every concurrent request in the isolate. Always stream large bodies instead of buffering them.
- Exceeding CPU or memory returns Error 1102.
- Request body size follows the zone's plan, not the Workers plan: 100 MB on Free and Pro, 200 MB on Business, up to 5 GB on Enterprise (self-serve). Send larger uploads straight to R2 with multipart or presigned URLs.
- After upgrading from Free to Paid, redeploy the Worker, or it keeps the old CPU default.

### Protocols beyond HTTP

> Source: https://developers.cloudflare.com/workers/runtime-apis/grpc/ and https://developers.cloudflare.com/workers/runtime-apis/handlers/connect/

- gRPC runs directly on Workers since 2026-12-23, including full-duplex bidirectional streaming for native gRPC clients. gRPC-Web and Connect over HTTP are half duplex only. A Container or Spectrum is no longer needed for a gRPC API.
- Inbound UDP is in public beta: a Worker can be the origin of a Spectrum UDP application. Route packets to a Durable Object for shared state.

## Entry points: routes, custom domains, workers.dev

> Source: https://developers.cloudflare.com/workers/configuration/routing/

| Entry point | Use when | Watch for |
|---|---|---|
| Custom Domain | The Worker is the origin | Zone must be on Cloudflare; 100 per zone |
| Route | The Worker runs in front of an existing origin | Needs a proxied DNS record, or clients get `ERR_NAME_NOT_RESOLVED`; 1,000 per zone |
| `workers.dev` | Development, hobby use | Treated as a Free website; do not run production here |

- Call one Worker from another through a service binding. A global `fetch()` to a Worker on a route in the same zone fails, and a binding adds no request fee.

## Pages or Workers

> Source: https://developers.cloudflare.com/workers/best-practices/

Start new projects on Workers. The docs say: "If you are starting a new project, use Workers instead of Pages. Pages continues to work, but new features and optimizations are focused on Workers." Pages is not described as deprecated.

> Source: https://developers.cloudflare.com/workers/static-assets/migration-guides/migrate-from-pages/

| Capability | Workers | Pages |
|---|---|---|
| Containers, Cron Triggers, queue consumers | Yes | No |
| Workers Logs, Logpush, Tail Workers | Yes | No |
| Gradual deployments, rate limiting binding, Secrets Store | Yes | No |
| Durable Objects and Workflows | In the same Worker | Need a separate Worker |
| Custom domain outside a Cloudflare zone | No | Yes |

- Keep an existing Pages project when it works and needs none of the missing features, or when its custom domain is not on a Cloudflare zone.
- Default order differs. Workers serves a matching static asset first; Pages runs Functions first. Check middleware and auth when migrating, because an asset match skips the Worker unless `run_worker_first` covers it.

## Static assets

> Source: https://developers.cloudflare.com/workers/static-assets/billing-and-limitations/

- Requests served straight from static assets are free and unlimited unless Workers Caching is enabled, and asset storage has no charge. Requests that invoke the Worker, including `run_worker_first` paths, are billed.
- Limits per version: 20,000 files on Free, 100,000 on Paid, 25 MiB per file. Put larger files in R2.
- Do not serve seekable video from static assets: `Range` requests return a full 200 response. Put the video in R2 or Stream, or handle ranges in the Worker under `run_worker_first`.

## Placement

> Source: https://developers.cloudflare.com/workers/configuration/placement/

- By default a Worker runs near the user. When one request makes several round trips to one database, place the Worker near the database instead: the docs show 20-30 ms per query falling to 1-3 ms.
- Prefer an explicit region or host hint when you know where the backend is. Smart Placement needs traffic from several locations and can take up to 15 minutes to decide.
- Do not use placement for a Worker that makes one backend call or none: the latency moves, it does not shrink.
- Split front end and back end into two Workers joined by a service binding, so only the data-heavy half moves.

## Caching

> Source: https://developers.cloudflare.com/workers/cache/

- Workers Cache stores a Worker's own responses. It is private to that Worker, is tiered by default and obeys only `Cache-Control`. Zone Cache Rules do not apply. Hits are billed as requests, with no CPU time.
- The older Cache API is local to one data center and does not work with tiered caching. Do not use it as a shared store.

## Deployments, versions and previews

> Source: https://developers.cloudflare.com/workers/versions-and-deployments/

- A version captures code, assets, bindings and compatibility settings. It does not capture KV, R2, D1 or Durable Object data, so rollback never undoes a data change. Make schema changes backward compatible.
- A gradual deployment splits traffic between at most two versions. Expect version skew between HTML and assets, and use version affinity when it matters.

> Source: https://developers.cloudflare.com/workers/previews/

- Previews are public by default. Put Access in front of them.
- Each Preview gets new Durable Object namespaces and containers, and does not inherit production settings. It shares KV, D1 or R2 with production only when its configuration names the same resource. Always name separate ones.

## Containers

> Source: https://developers.cloudflare.com/containers/platform/limits/

Workers Paid only. Use for code that needs a Linux filesystem, a native binary, an unsupported language, or more than 128 MB of memory.

| Instance type | vCPU | Memory | Disk |
|---|---|---|---|
| `lite` | 1/16 | 256 MiB | 2 GB |
| `basic` | 1/4 | 1 GiB | 4 GB |
| `standard-1` | 1/2 | 4 GiB | 8 GB |
| `standard-2` | 1 | 6 GiB | 12 GB |
| `standard-3` | 2 | 8 GiB | 16 GB |
| `standard-4` | 4 | 12 GiB | 20 GB |
| Custom maximum | 8 | 24 GiB | 40 GB |

> Source: https://developers.cloudflare.com/containers/concepts/architecture/

- Every container sits behind a Durable Object. Requests go Worker, then Durable Object, then container, and all three are billed.
- Images must be `linux/amd64`.
- Disk is ephemeral. Persist to R2, D1, Durable Object storage or an external database. Snapshots are in public beta.
- A container and its Durable Object can run in different locations, so chatty traffic between them can cross regions.

> Source: https://developers.cloudflare.com/containers/configuration/scheduling-policy/

- Choose the scheduling policy with care: it cannot be changed later. The docs mark `default` deprecated while its replacement, `durable_object`, is still in public beta.

> Source: https://developers.cloudflare.com/containers/faq/

- Cold starts are often 1-3 s, depending on image size and startup work.
- There is no built-in autoscaling for a stateless pool. Route across a fixed number of instances yourself, or choose another platform when you need metric-driven scaling.

## Untrusted or generated code

> Source: https://developers.cloudflare.com/sandbox/

| Need | Choose |
|---|---|
| Shell, processes, files, packages, any language | Sandbox SDK on Containers (needs the beta `durable_object` scheduling policy) |
| Run a JavaScript, Python or Wasm snippet with low startup cost | Dynamic Workers |
| Customers deploy their own long-lived Workers to your platform | Workers for Platforms |

- Use one sandbox per user or job. Never share one between tenants, because the sandbox is the unit of trust.
- Keep credentials in the calling Worker and inject them in the outbound handler. Code in the sandbox can read anything placed there.

> Source: https://developers.cloudflare.com/dynamic-workers/

- Dynamic Workers need Workers Paid. They have network access unless you set `globalOutbound: null`. Block it first, then add back what the code needs.
- Load by a stable ID with `.get()`. `.load()` creates, and bills, one per invocation.

> Source: https://developers.cloudflare.com/cloudflare-for-platforms/workers-for-platforms/

- Use one dispatch namespace for all customers, not one per customer. User Workers cannot use gradual deployments, and Workflows are not available in these namespaces.

## Browser Run

> Source: https://developers.cloudflare.com/browser-run/limits/

- Formerly Browser Rendering. Headless browsers for screenshots, PDFs, scraping and agent browsing.
- Free: 10 minutes per day, 3 concurrent browsers. Paid: 200 concurrent browsers, 3 new per second. Sessions close after 60 s idle, extendable to 20 minutes.

## Beta status

> Source: https://developers.cloudflare.com/workers/platform/betas/

The Workers betas page lists Email Workers, Green Compute, outbound TCP sockets, inbound TCP and UDP through Spectrum, federated credentials and OIDC tokens as public beta. Container snapshots and the `durable_object` scheduling policy are also beta. Tell the user before a production design depends on any of them.

## Sources

- https://developers.cloudflare.com/workers/platform/limits/
- https://developers.cloudflare.com/workers/platform/betas/
- https://developers.cloudflare.com/workers/best-practices/
- https://developers.cloudflare.com/workers/configuration/routing/
- https://developers.cloudflare.com/workers/configuration/placement/
- https://developers.cloudflare.com/workers/static-assets/billing-and-limitations/
- https://developers.cloudflare.com/workers/static-assets/migration-guides/migrate-from-pages/
- https://developers.cloudflare.com/workers/cache/
- https://developers.cloudflare.com/workers/versions-and-deployments/
- https://developers.cloudflare.com/workers/previews/
- https://developers.cloudflare.com/containers/platform/limits/
- https://developers.cloudflare.com/containers/concepts/architecture/
- https://developers.cloudflare.com/containers/configuration/scheduling-policy/
- https://developers.cloudflare.com/containers/faq/
- https://developers.cloudflare.com/sandbox/
- https://developers.cloudflare.com/dynamic-workers/
- https://developers.cloudflare.com/cloudflare-for-platforms/workers-for-platforms/
- https://developers.cloudflare.com/browser-run/limits/

Fetched: 2026-12-24
