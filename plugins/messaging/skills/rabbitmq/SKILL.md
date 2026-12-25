---
name: rabbitmq
description: "Expert coverage of RabbitMQ 4.x message broker (4.0-4.4): AMQP 0-9-1/1.0 protocols, exchange routing, quorum queues, streams, Khepri metadata store, clustering, and operational troubleshooting. Use for \"RabbitMQ\", \"AMQP\", \"exchange\", \"binding\", \"quorum queue\", \"classic queue\", \"RabbitMQ stream\", \"super stream\", \"dead letter exchange\", \"DLX\", \"publisher confirm\", \"consumer ack\", \"prefetch\", \"vhost\", \"Khepri\", \"rabbitmqctl\", \"rabbitmq-diagnostics\", \"fanout\", \"topic exchange\", \"headers exchange\", \"MQTT RabbitMQ\", \"STOMP\", \"RabbitMQ cluster\", \"network partition\", \"quorum queue replication\", \"rabbitmq-plugins\", \"management UI\"."
license: MIT
---

# RabbitMQ

This skill covers RabbitMQ 4.0 through 4.4.

| Series | Latest patch (2026-12-25) | Community support |
|---|---|---|
| 4.4 | 4.4.2 | Until 2027-07-31 |
| 4.3 | 4.3.9 | Until 2027-01-31 |
| 4.2 | 4.2.9 | Ended 2026-07-31 (commercial until 2030-06-30) |
| 4.1, 4.0 | 4.1.8, 4.0.9 | Ended |

Put new clusters on 4.4. Check current dates at https://www.rabbitmq.com/release-information. Topics covered:

- Exchange-binding-queue architecture (direct, fanout, topic, headers, alternate exchanges, E2E bindings)
- Queue types: quorum queues (Raft-based replication), classic queues (CQv2), streams (append-only log)
- Protocols: AMQP 0-9-1 (primary), AMQP 1.0 (native core since 4.0), MQTT 5.0, STOMP
- Khepri metadata store (the only metadata store since 4.3, which removed Mnesia)
- Publisher confirms, consumer acknowledgments, prefetch/QoS
- Dead Letter Exchanges (DLX), message TTL, queue TTL, delivery limits
- Clustering, peer discovery, network partition behavior
- Virtual hosts, users, permissions, policies
- Management UI, HTTP API, Prometheus metrics, CLI tools
- Super streams (partitioned streams), Single Active Consumer
- TLS configuration, OAuth 2.0 authentication

Read this skill for RabbitMQ architecture, exchange/queue design, producer/consumer patterns, troubleshooting, and best practices that apply across 4.x versions.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for connection issues, memory/disk alarms, queue buildup, partition handling, and CLI tool usage
   - **Architecture / design** -- Load `references/architecture.md` for exchange types, queue types, streams, Khepri, clustering, protocols, and replication mechanics
   - **Best practices** -- Load `references/best-practices.md` for queue type selection, producer/consumer tuning, DLX patterns, security, monitoring, and migration guidance

2. **Identify version** -- Key version gates:
   - AMQP 1.0 native core, CQ mirroring removed, CQv1 removed (4.0)
   - Khepri stable, new K8s peer discovery, rabbitmqadmin v2 (4.1)
   - Khepri default for new deployments, SQL stream filters, fanout optimization (4.2)
   - Mnesia and partition handling strategies removed, 32 quorum queue priorities, delayed retry, `basic.nack` no longer counts toward the delivery limit (4.3)
   - Delayed and deferred messages on quorum queues, availability-zone-aware replica placement, native STOMP (4.4)

3. **Load context** -- Read the relevant reference file before answering.

4. **Analyze** -- Consider queue type selection, exchange routing, replication factor, prefetch tuning, DLX configuration, and memory/disk implications.

5. **Recommend** -- Provide actionable guidance with `rabbitmqctl` commands, config snippets, and code examples.

6. **Verify** -- Suggest validation steps (rabbitmq-diagnostics, management UI, Prometheus metrics).

## Core Architecture

### How RabbitMQ Works

```
Publisher ──► Exchange ──► Binding ──► Queue/Stream ──► Consumer
                │                         │
         routing logic              acknowledgment
         (key, pattern,             (ack/nack/reject)
          headers)
```

**Exchanges** route messages to queues/streams via bindings. Exchange types: direct (exact key match), fanout (broadcast), topic (pattern match with `*` and `#`), headers (attribute match).

**Queues** store messages for consumers. Three types in 4.x:
- **Quorum queues:** Raft-replicated, durable, production default. Support delivery limits, at-least-once DLX, 32 strict priority levels (4.3+; two tiers before that), delayed retry (4.3+).
- **Classic queues:** Non-replicated (mirroring removed in 4.0). CQv2 storage only. Use for non-critical, scratch workloads.
- **Streams:** Append-only immutable logs. Multiple consumers read at different offsets. Retention by age/size. Support super streams (partitioned).

**Bindings** are routing rules: source exchange, destination (queue/stream/exchange), routing key, optional arguments.

### Protocols

| Protocol | Port | TLS Port | Status in 4.x |
|---|---|---|---|
| AMQP 0-9-1 | 5672 | 5671 | Primary protocol |
| AMQP 1.0 | 5672 | 5671 | Native core (shared port, protocol negotiation) |
| MQTT 5.0 | 1883 | 8883 | Plugin (`rabbitmq_mqtt`), native routing since 3.12 |
| STOMP | 61613 | -- | Plugin (`rabbitmq_stomp`) |
| Stream Protocol | 5552 | 5551 | Native stream client protocol |
| Management HTTP | 15672 | -- | Plugin (`rabbitmq_management`) |
| Prometheus | 15692 | -- | Plugin (`rabbitmq_prometheus`) |

### Khepri Metadata Store

Khepri is a Raft-based, tree-structured replicated database replacing Mnesia for metadata (exchanges, queues, bindings, users, vhosts, policies):
- The only metadata store since 4.3; default for new clusters in 4.2; opt-in on 4.0 and 4.1
- Clusters still on Mnesia must enable `khepri_db` before upgrading to 4.3 or 4.4
- Unified Raft consensus (same algorithm as quorum queues and streams)
- Eliminates Mnesia partition-related binding inconsistency bugs
- Migration from Mnesia is irreversible -- test before production

```bash
# 4.2 and earlier: enable Khepri before upgrading to 4.3+
rabbitmqctl enable_feature_flag khepri_db

# Verify metadata store
rabbitmq-diagnostics metadata_store_status
```

### Quorum Queue Essentials

```python
# Declare a quorum queue
channel.queue_declare(
    queue='orders.processing',
    durable=True,
    arguments={'x-queue-type': 'quorum'}
)
```

| Cluster Nodes | Default Replicas | Tolerated Failures |
|---|---|---|
| 3 | 3 | 1 |
| 5 | 5 | 2 |
| 7 | 3 (not all 7) | 1 |

Control initial size with `x-quorum-initial-group-size`. Default delivery limit: 20 redeliveries before dead-lettering.

**Always check how consumers requeue on 4.3+.** `basic.nack(requeue=True)` no longer counts toward the delivery limit, so a poison message can loop forever. `basic.reject`, a consumer crash and AMQP 1.0 `modified` with `delivery-failed=true` still count. Use `basic.reject`, or `requeue=False` with a DLX.

### Publisher Confirms and Consumer Acks

**Publisher confirms:** Channel enters confirm mode; broker sends `basic.ack` after disk persistence (for persistent messages on durable queues).

**Consumer acknowledgments:** Manual `basic.ack` after processing (recommended). `basic.nack` with `requeue=False` sends to DLX. Set `prefetch_count` to control in-flight messages.

### Dead Letter Exchange (DLX)

Messages dead-letter when: rejected (nack/reject with `requeue=False`), expired (TTL), queue overflow (max-length), or delivery limit exceeded (quorum queues, default 20).

```bash
rabbitmqctl set_policy DLX ".*" \
  '{"dead-letter-exchange":"dlx.exchange","dead-letter-routing-key":"dlx.key"}' \
  --apply-to queues
```

## Anti-Patterns

| Anti-Pattern | Why It Fails | Instead |
|---|---|---|
| Classic queues for production data | No replication; single node failure loses messages | Use quorum queues |
| `autoAck=true` for critical workloads | Messages lost if consumer crashes before processing | Use manual ack with prefetch |
| One connection per publish | TCP connections are expensive | Pool connections; use channels for concurrency |
| `prefetch_count=0` (unlimited) | Consumer OOM; unfair distribution | Set prefetch 10-300 based on processing speed |
| Requeueing poison messages with `basic.nack` | Loops forever on classic queues, and on quorum queues since 4.3 | Use `basic.reject`, or `requeue=False` with a DLX |
| Keeping `cluster_partition_handling` on 4.3+ | The setting is accepted but ignored | Remove it; run an odd number of nodes and rely on Raft majority |
| Global QoS or transient non-exclusive queues on 4.3+ | Denied by default as deprecated features | Use per-consumer prefetch; use durable or exclusive queues |
| CQv1 config on 4.0+ | Prevents node startup | Remove `classic_queue.default_version = 1` |
| `force_reset` or `force_boot` with Khepri | Not usable with the Khepri metadata store | Use `forget_cluster_node` and rejoin the node |
| Publishing and consuming on same connection | Flow control on one direction affects the other | Separate connections for publishing and consuming |

## Official Vendor Sources
Cite and fetch only these domains for RabbitMQ; anything else needs owner vetting.
- Vendor: RabbitMQ (Broadcom / VMware Tanzu); runtime: Erlang/OTP
- Domains: `www.rabbitmq.com`, `github.com/rabbitmq`, `www.erlang.org`
- Key pages: https://www.rabbitmq.com/docs/ssl, https://www.rabbitmq.com/docs/which-erlang, https://www.erlang.org/doc/apps/ssl/ssl.html, https://www.erlang.org/doc/apps/ssl/ssl_hardening.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, RabbitMQ publishes no PQC setting. TLS comes from Erlang/OTP `ssl` and its linked OpenSSL. OTP ssl 11.5 (OTP 28 line) added TLS 1.3 hybrids `x25519mlkem768`, `secp256r1mlkem768`, `secp384r1mlkem1024`; OTP 29 offers `x25519mlkem768` by default, and OTP `crypto` must be linked against OpenSSL 3.5+ (https://www.rabbitmq.com/blog/2026/10/20/rabbitmq-4.4-release). RabbitMQ 4.3.7+/4.4.x support OTP up to 29.x (erlang.org, rabbitmq.com, 2026-12-05).

- **Always check the runtime first**: `rabbitmqctl eval 'ssl:groups().'` and `crypto:info_lib().`. Set `supported_groups` in `advanced.config` only with the names your node prints.
- **Always enable inter-node TLS** (`inter_node_tls.config`). Distribution is plaintext by default, which is a bigger risk today than quantum.
- **Never forget Shovel/Federation and plugin listeners** (MQTT, STOMP, streams, management). Each has its own TLS options and stays classical unless configured.
- **If OTP has no ML-KEM groups**, front client listeners with a PQC-capable TLS proxy and tunnel WAN links.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, configuration, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Exchange types, queue types (quorum, classic, streams), Khepri internals, clustering, peer discovery, protocols, virtual hosts, connections/channels, super streams, stream deduplication
- `references/best-practices.md` -- Queue type selection guide, producer tuning (confirms, batching), consumer tuning (prefetch, ack modes), DLX patterns, TTL strategies, security hardening, Prometheus monitoring, upgrade paths from 3.13 to 4.4, Kubernetes deployment
- `references/diagnostics.md` -- Memory and disk alarms, flow control, queue buildup, network partitions, quorum queue leader issues, connection/channel leaks, TLS problems, Khepri migration issues, CLI tool reference (rabbitmqctl, rabbitmq-diagnostics, rabbitmq-queues, rabbitmq-streams, rabbitmqadmin v2)
- `references/encryption.md` -- Storage/transport encryption baseline, PQ status, actions, sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, TLS group configuration, verification, interim hardening

## Cross-References

- The `overview` skill -- cross-broker comparisons and event-driven architecture design

## Diagnostic Scripts

Ready-made rabbitmqctl/rabbitmq-diagnostics bundles (run on a cluster node) in `scripts/`, numbered by investigation order. All read-only.

- `scripts/01-node-health.sh` -- Alarms (publisher-blocking!), health checks, quorum-critical queues
- `scripts/02-queue-depths.sh` -- Depth/consumer/memory ranking, zero-consumer backlogs
- `scripts/03-connections-channels.sh` -- Connection/channel leak audit, flow-controlled publishers
