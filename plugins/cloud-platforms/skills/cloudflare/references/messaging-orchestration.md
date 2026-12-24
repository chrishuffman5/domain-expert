# Cloudflare Messaging and Orchestration

Read this when work must outlive a request: background jobs, event streams, multi-step processes, schedules, real-time coordination.

## Choosing

> Source: https://developers.cloudflare.com/workers/best-practices/

| Need | Choose | Why |
|---|---|---|
| Short work after the response, loss is acceptable | `waitUntil()` | Free, but capped at 30 s and not retried |
| Independent jobs, buffering, batching | Queues | Retries and dead-letter queue, no ordering |
| Several dependent steps, long waits, human approval | Workflows | Each step is saved and retried alone |
| Replayable log with several independent readers | K2 (public beta) | Reads do not delete; rewind within retention |
| Ordered or exclusive work per entity | Durable Object, with alarms | One thread per object |
| Load event data into tables | Basin Pipelines | Exactly-once delivery to R2 |
| Fixed schedule | Cron Trigger, or a schedule on the Workflow | No server to run |
| Email in or out | Email Service | Native binding |

Combine them. A common shape is Queue for intake, a consumer that starts a Workflow per item, and a Durable Object for live status.

## Queues

> Source: https://developers.cloudflare.com/queues/reference/delivery-guarantees/

- Delivery is at least once and order is not guaranteed. Always make consumers idempotent: carry an ID in each message and record it before acting.

> Source: https://developers.cloudflare.com/queues/platform/limits/

| Limit | Value |
|---|---|
| Message size | 128 KB |
| `sendBatch` | 100 messages or 256 KB |
| Consumer batch | 100 messages, waiting up to 60 s |
| Throughput per queue | 5,000 messages per second |
| Backlog per queue | 25 GB |
| Concurrent push consumer invocations | 250 |
| Retries | Up to 100 (default 3) |
| Delay | Up to 24 hours |
| Consumer duration | 15 minutes wall time |
| Retention | Free: 24 hours, fixed. Paid: 4 days default, up to 14 days |

- Configure a dead-letter queue on every production queue. Without one, a message is deleted after its last retry.
- Give the dead-letter queue its own consumer or alert: messages in it expire after 4 days when nothing reads them.
- Put large payloads in R2 and send the key. A 128 KB cap and per-64 KB billing both punish big messages.
- Acknowledge messages one by one. Otherwise one failure redelivers the whole batch.
- A queue has one consumer type: a push Worker or HTTP pull. Use pull for consumers outside Cloudflare.
- Await the send, or handle its failure. An error inside `waitUntil()` never reaches the caller.

## K2

> Source: https://developers.cloudflare.com/k2/

K2 is a durable event log. It is in public beta and needs Workers Paid. Do not put the only copy of critical data in it without telling the user it is beta.

> Source: https://developers.cloudflare.com/k2/platform/limits/

| Limit | Value |
|---|---|
| Record, request | 1 MB, 5 MB |
| Write throughput per stream | 30 MB per second |
| Streams per account | 20 |
| Storage per account during beta | 10 GB |
| Retention | 1 hour to 30 days, default 7 days |
| Subscriptions per stream | 100 |

- Each subscription gets every record at least once. There is no deduplication and no order across parallel readers.
- Acknowledgement is per batch, under a 5-minute lease.
- Choose Queues when each message is a unit of work with its own retry. Choose K2 for bulk events, replay or fan-out. For full Kafka semantics, keep Kafka and use the `kafka` skill in the `messaging` plugin.

## Workflows

> Source: https://developers.cloudflare.com/workflows/reference/limits/

| Limit | Free | Paid |
|---|---|---|
| Steps per instance | 1,024 | 10,000 default, up to 25,000 |
| Result per step | 1 MiB | 1 MiB (stream larger results) |
| State per instance | 100 MB | 1 GB |
| Concurrent instances | 100 | 50,000 (waiting ones do not count) |
| CPU per step | 10 ms | 30 s default, up to 5 min |
| Completed-state retention | 3 days | 7 days default, up to 30 days |
| Event payload | 1 MiB | 1 MiB |

> Source: https://developers.cloudflare.com/workflows/build/rules-of-workflows/

- Make every step idempotent. A step can run again after it has already had its effect. Pass an idempotency key to payment and email APIs.
- Keep side effects and non-deterministic values inside steps. Code outside a step reruns when the engine restarts.
- Keep steps small: one external call each, so a retry repeats little.
- Use fixed step names. The name is the cache key, and a timestamp in it defeats replay.
- Await every step. Keep state in step results, not in variables: memory is lost during hibernation.
- Set step timeouts to 30 minutes or less. Use `waitForEvent` for longer waits.
- Workflows cannot run inside Workers for Platforms namespaces.

## Workflows or Agents

> Source: https://developers.cloudflare.com/agents/concepts/workflows/

- Use an Agent for live conversation, WebSockets and state per user. Use a Workflow for a background process that must finish. An Agent can start a Workflow and receive its progress.

## Durable Object alarms and Cron Triggers

> Source: https://developers.cloudflare.com/durable-objects/api/alarms/

- Each object has one alarm at a time. Alarms run at least once, with up to 6 retries when the handler throws, so make handlers idempotent. Store many deadlines in SQLite and set the alarm to the earliest.

> Source: https://developers.cloudflare.com/workers/configuration/cron-triggers/

- Cron runs in UTC. A change can take up to 15 minutes to propagate, and runs in that window can be missed. Fan out to a Queue when the work may exceed 15 minutes.
- Worker Placement does not apply to scheduled handlers. Call a placed Worker through a service binding instead.

## Durable Object calls

> Source: https://developers.cloudflare.com/durable-objects/best-practices/automatic-retries/

- Since 2026-11-05 the runtime retries failed calls to a Durable Object up to four times within 10 s. It does not retry overload errors or errors your code throws. Reduce your own retries, or set `maxRetries: 0`, because attempts multiply. A method can run twice only when you mark it `retryable()`.

## Email

> Source: https://developers.cloudflare.com/email-service/

- Email Sending is in beta. On Workers Free, it reaches only verified destination addresses. Keep an established provider for critical mail until the beta ends.

## Event location

> Source: https://developers.cloudflare.com/queues/configuration/data-location/

- Queues and Workflows accept a jurisdiction at creation only. A dead-letter queue must share its source queue's jurisdiction.

## Sources

- https://developers.cloudflare.com/workers/best-practices/
- https://developers.cloudflare.com/queues/reference/delivery-guarantees/
- https://developers.cloudflare.com/queues/platform/limits/
- https://developers.cloudflare.com/k2/
- https://developers.cloudflare.com/k2/platform/limits/
- https://developers.cloudflare.com/workflows/reference/limits/
- https://developers.cloudflare.com/workflows/build/rules-of-workflows/
- https://developers.cloudflare.com/agents/concepts/workflows/
- https://developers.cloudflare.com/durable-objects/api/alarms/
- https://developers.cloudflare.com/workers/configuration/cron-triggers/
- https://developers.cloudflare.com/email-service/

Fetched: 2026-12-24
