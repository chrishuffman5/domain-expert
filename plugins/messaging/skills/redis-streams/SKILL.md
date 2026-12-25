---
name: redis-streams
description: "Expert coverage of Redis Streams as a lightweight messaging primitive: XADD/XREADGROUP/XACK mechanics, consumer groups, pending-entry claiming, and when Redis Streams is (and isn't) a substitute for a dedicated broker. Use for \"Redis Streams messaging\", \"XADD\", \"XREADGROUP\", \"XACK\", \"Redis consumer group\", \"Redis pub/sub\", \"Redis Streams vs Kafka\", \"Redis Streams vs NATS\", \"Redis as message broker\". Do NOT use for Redis engine internals (data structures, persistence, clustering, Lua scripting, memory eviction) -- that's the `redis` skill in the `database` plugin."
license: MIT
---

# Redis Streams

This skill covers Redis Streams from a messaging-platform angle: the append-only log data type, consumer-group semantics, and how it compares to dedicated message brokers. For Redis engine internals -- persistence, clustering, sentinel, memory management, client libraries, and general operational troubleshooting -- read the `redis` skill in the `database` plugin instead.

**Versions (2026-12-25):** the latest line is Redis Open Source 8.12. Streams gained commands in almost every 8.x release, so check the server version before using them. 8.0, 8.4 and 8.6 are past end of life; 8.2 has extended support until 2030-09-01 (https://redis.io/docs/latest/operate/oss_and_stack/install/version-mgmt/). Valkey is a separate project: do not assume it has any command marked 8.x here.

### Redis Streams as a Message Broker

Redis Streams provide an append-only log data structure with consumer group support, similar in concept to Kafka topics but implemented as a Redis data type:

- **Append-only log:** Messages are appended with auto-generated or custom IDs (`XADD`)
- **Consumer groups:** `XREADGROUP` distributes messages across consumers (each message to one consumer per group)
- **Acknowledgment:** `XACK` confirms processing; unacknowledged messages tracked in Pending Entries List (PEL)
- **Claiming:** `XREADGROUP ... CLAIM min-idle-time` (8.4+) reads stale pending entries and new entries in one call. On older servers use `XAUTOCLAIM` (6.2+) or `XCLAIM`
- **Releasing:** `XNACK` (8.8+) lets a consumer hand a message back at once instead of waiting for the idle timeout
- **Trimming:** `MAXLEN` or `MINID` strategies control stream size. On 8.2+ add `KEEPREF` (default, leaves dangling pending references), `DELREF` (removes them) or `ACKED` (only trims entries every group has acknowledged)

### Redis Streams vs Dedicated Messaging Systems

| Dimension | Redis Streams | Dedicated Broker (Kafka, RabbitMQ, SQS) |
|---|---|---|
| Deployment | Already using Redis? Zero additional infra | Separate system to deploy and manage |
| Throughput | High (single-node bound) | Very high (distributed, partitioned) |
| Persistence | RDB/AOF (configurable) | Purpose-built durable storage |
| Memory | In-memory (memory-bound) | Disk-based (unlimited retention possible) |
| Consumer groups | Yes (XREADGROUP) | Yes (native, more mature) |
| Replay | Yes (XRANGE, XREAD from ID) | Yes (offset/cursor-based) |
| Routing | Stream-name only | Content-based, topic patterns, filters |
| DLQ | Manual (application-level) | Native (most brokers) |
| Exactly-once | No end to end (at-least-once with XACK; 8.6+ can drop duplicate produces with `XADD ... IDMP`) | Kafka: yes; others: varies |
| Ordering | Per-stream global order | Per-partition/queue |
| Clustering | Redis Cluster (sharded by stream name) | Native distributed |

### When to Choose Redis Streams for Messaging

**Choose Redis Streams when:**
- You already have Redis in your stack and need lightweight streaming
- Message volume is moderate and fits in memory
- You need sub-millisecond latency
- You want a simple operational model (no new infrastructure)
- You need the Redis data model (hashes, sets, sorted sets) alongside messaging

**Choose a dedicated messaging system when:**
- You need durable, disk-based retention beyond memory capacity
- You need exactly-once delivery guarantees
- You need complex routing, filtering, or content-based delivery
- You need native dead-letter queues and retry policies
- Message volume requires distributed partitioning beyond a single Redis node
- You need mature operational tooling, monitoring, and alerting

### Key Redis Streams Commands for Messaging

```bash
# Produce a message
XADD orders * action create orderId 12345

# Create consumer group
XGROUP CREATE orders order-processors $ MKSTREAM

# Consume messages (blocking, consumer group)
XREADGROUP GROUP order-processors worker-1 COUNT 10 BLOCK 5000 STREAMS orders >

# Acknowledge processed message
XACK orders order-processors 1234567890-0

# Check pending (unacked) messages
XPENDING orders order-processors

# Read stale pending entries first, then new ones (8.4+)
XREADGROUP GROUP order-processors worker-2 COUNT 10 CLAIM 60000 STREAMS orders >

# Claim stuck messages from failed consumer (6.2+)
XAUTOCLAIM orders order-processors worker-2 60000 0-0

# Trim stream to max length
XTRIM orders MAXLEN ~ 100000

# Trim only what every group has acknowledged (8.2+)
XTRIM orders MAXLEN ~ 100000 ACKED

# Acknowledge and delete in one step (8.2+)
XACKDEL orders order-processors ACKED IDS 1 1234567890-0

# Idempotent produce: a retry with the same producer and message id is not added twice (8.6+)
XADD orders IDMP producer-1 msg-42 * action create orderId 12345

# Hand a message back; FATAL marks it as poison by setting the delivery counter to its maximum (8.8+)
XNACK orders order-processors FAIL IDS 1 1234567890-0
```

- **Always size the `IDMP` window to your retry window.** Redis remembers ids for 100 seconds and 100 entries per producer by default. Change both with `XCFGSET key IDMP-DURATION seconds IDMP-MAXSIZE entries` (https://redis.io/docs/latest/develop/data-types/streams/idempotency/).
- **Never treat `XNACK FATAL` as a dead-letter queue.** Consumers still have to read the delivery counter and copy the message to a dead-letter stream themselves.

## Cross-References

- The `redis` skill in the `database` plugin -- full Redis engine expertise
- The `overview` skill -- messaging domain cross-broker comparisons
- The `nats` skill -- alternative lightweight messaging

## Official Vendor Sources
Cite and fetch only these domains for Redis Streams; anything else needs owner vetting.
- Vendor: Redis Ltd.
- Domains: `redis.io`, `github.com/redis`
- Key pages: https://redis.io/docs/latest/operate/oss_and_stack/management/security/encryption/, https://redis.io/docs/latest/develop/data-types/streams/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Redis Streams has no PQC-specific behavior. Stream traffic uses the Redis server's TLS (`tls-port`, OpenSSL-linked), so PQC is decided by the OpenSSL that Redis/Valkey is built against, or by the managed service endpoint (ElastiCache, Azure Managed Redis, Memorystore).

- **Always check the linked OpenSSL.** OpenSSL 3.5+ offers hybrid `X25519MLKEM768` by default in TLS 1.3. OpenSSL 3.0 builds are classical.
- **Never forget replica and cluster-bus links** (`tls-replication`, `tls-cluster`). Streams are retained logs, so replication traffic is a harvest-now-decrypt-later target.
- **For managed services**, test the endpoint with `openssl s_client -groups X25519MLKEM768` instead of assuming. See the `redis` skill in the database plugin for TLS configuration.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
