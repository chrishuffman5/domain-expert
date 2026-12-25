---
name: kafka
description: "Expert coverage of Apache Kafka as a messaging platform: broker architecture and operations, consumer-group mechanics, pub/sub and work-queue patterns, Share Groups, and Kafka-vs-traditional-broker trade-offs. Use for \"Kafka messaging\", \"Kafka pub/sub\", \"Kafka queue\", \"Kafka event-driven\", \"Kafka Share Groups\", \"Kafka vs RabbitMQ\", \"Kafka vs Pulsar\", \"Kafka vs NATS\", \"Kafka consumer group messaging\", \"consumer lag\", \"under-replicated partitions\", \"topic config\". Do NOT use for Kafka as a data-pipeline or stream-processing tool (Kafka Connect, Kafka Streams, CDC, ETL usage) -- that's the `kafka` skill in the `etl` plugin."
license: MIT
---

# Apache Kafka

This skill covers Apache Kafka from a messaging-platform angle: broker architecture, consumer-group mechanics, and how Kafka's log-based model maps onto pub/sub, work-queue, and event-driven patterns. As of 2026-12-25 the latest release is 4.4.0 (2026-10-22). The supported lines are 4.4, 4.3 (4.3.2) and 4.2 (4.2.2); 4.1 and older get no more fixes (https://kafka.apache.org/community/downloads/).

For Kafka as a data-integration or stream-processing tool (Connect, Streams, CDC pipelines, Schema Registry-driven ETL), read the `kafka` skill in the `etl` plugin instead.

### Kafka as a Message Broker

Kafka is primarily an event streaming platform, but it can serve messaging use cases:

- **Pub/sub:** Multiple consumer groups on the same topic provide independent message delivery to each group.
- **Work queues:** Consumer groups distribute partitions across consumers. Each partition is processed by exactly one consumer in the group, in both the classic protocol and the newer `consumer` protocol. Prefer `group.protocol=consumer` for new clients: 4.3 logs a recommendation to leave the classic protocol, which is headed for deprecation. Share Groups (4.2 GA) provide queue-like semantics where any consumer can process any message without partition binding.
- **Request/reply:** Not native. Requires application-level correlation ID management with dedicated reply topics.
- **Message ordering:** Per-partition ordering. Use partition key to route related messages to the same partition.

### Kafka vs Traditional Brokers (Messaging Perspective)

| Dimension | Kafka | Traditional Brokers (RabbitMQ, SQS, Service Bus) |
|---|---|---|
| Message lifecycle | Retained in log (offset-based) | Deleted after acknowledgment |
| Replay | Yes (seek to offset/timestamp) | No (except RabbitMQ streams) |
| Routing flexibility | Topic-based only | Exchange/filter/subscription-based |
| Message priority | Not supported | Supported (RabbitMQ, Service Bus) |
| Delayed delivery | Not native | Supported (SQS, Service Bus, RabbitMQ plugin) |
| Queue semantics | Share Groups (4.2+) | Native |
| Throughput | Very high (millions/s) | Medium (thousands to hundreds of thousands/s) |
| Operational complexity | Higher | Lower (especially managed services) |

### Share Groups (Kafka 4.2 GA) -- Queue Semantics

Share Groups provide traditional queue semantics on Kafka topics:
- Messages are delivered to any consumer in the group (not bound to partitions)
- Supports per-message acknowledgment
- Enables more consumers than partitions
- Use for workloads that do not require ordering
- GA in Kafka 4.2; preview in 4.1; EA in 4.0. Run 4.2.1 or later, which fixes a share-group deadlock
- Delivery limit: 5 attempts by default (`group.share.delivery.count.limit`, overridable per group with `share.delivery.count.limit`)
- Clusters with fewer than 3 brokers must set `share.coordinator.state.topic.replication.factor=1` and `share.coordinator.state.topic.min.isr=1` before using share groups

**Dead-letter queues (4.4+).** Share groups can route rejected or exhausted records to a DLQ topic. Requires feature level `share.version=2`: new 4.4 clusters have it, upgraded clusters must raise it with `kafka-features.sh`. Create the DLQ topic yourself (auto-creation is off by default), name it with the `dlq.` prefix the broker requires by default, and set `errors.deadletterqueue.group.enable=true` on it; otherwise writes to it are rejected. Then set `errors.deadletterqueue.topic.name` on the share group. By default the DLQ record holds only context headers, not the original message: set `errors.deadletterqueue.copy.record.enable=true` to keep the payload (https://kafka.apache.org/44/configuration/group-configs/). On 4.2 and 4.3, and for ordinary consumer groups on every version, dead-lettering stays application code.

```bash
# Lag for share groups (kafka-consumer-groups.sh does not list them)
bin/kafka-share-groups.sh --bootstrap-server localhost:9092 --describe --all-groups
# Is share-group DLQ support finalized? (share.version must be 2)
bin/kafka-features.sh --bootstrap-server localhost:9092 describe
```

### Version Notes for Operators

- **Security, act now:** CVE-2026-114938 is a JVM bug on x86-64 (AVX-512 Base64). It affects JDK 17, 21, 25 and 27 builds before 17.0.21.1, 21.0.13.1, 25.0.5.1 and 27.0.1.1, and the JRE in every published `apache/kafka` image. Other non-LTS JDK versions get no fix. Patch the JDK, or set `-XX:-UseBASE64Intrinsics` in `KAFKA_OPTS` until you can (https://kafka.apache.org/blog/2026/11/19/mitigating-cve-2026-114938-java4shell-in-apache-kafka-deployments/).
- **4.3 with tiered storage:** run 4.3.2 or later. It fixes size-based retention that could delete data still inside its retention limit.
- **Upgrading to 4.4:** the cluster must already run KRaft at metadata version 3.3 or later. Finish with `kafka-features.sh ... upgrade --release-version 4.4`; the metadata version cannot be downgraded afterwards.
- **4.4 OAUTHBEARER:** brokers with a JWKS endpoint but no expected audience and issuer fail at startup. Set both before upgrading.
- **4.4 deprecations:** use `node.id` instead of `broker.id`, and `kafka-cluster.sh api-versions` instead of `kafka-broker-api-versions.sh`.
- **Java:** 4.4 fully supports Java 17, 21 and 25; newer non-LTS or just-released versions are best-effort (https://kafka.apache.org/44/operations/java-version/).

Source for the 4.4 items: https://kafka.apache.org/44/getting-started/upgrade/

### When to Choose Kafka for Messaging

**Choose Kafka when:**
- You need event replay and long-term retention
- Multiple independent consumer groups need the same data
- High throughput (millions of messages/s) is required
- You need stream processing (Kafka Streams, Flink)
- You already have Kafka infrastructure for ETL/streaming

**Choose a traditional broker when:**
- You need complex message routing (content-based, headers, filters)
- You need message priority, delayed delivery, or request/reply
- You need simple work queues with message deletion after processing
- You want zero-ops managed infrastructure (SQS, Service Bus)
- Message volume is low to moderate

## Cross-References

- The `kafka` skill in the `etl` plugin -- Kafka Connect, Kafka Streams, Schema Registry, CDC pipelines, and per-version feature references
- The `overview` skill -- messaging domain cross-broker comparisons
- The `pulsar` skill -- alternative streaming platform

## Diagnostic Scripts

Ready-made CLI bundles (work with both the Apache `*.sh` names and the Confluent suffix-less names; add --command-config for SASL/TLS) in `scripts/`, numbered by investigation order. All read-only.

- `scripts/01-consumer-lag.sh` -- Lag across all consumer groups with dead-consumer detection (share groups: use `kafka-share-groups.sh`)
- `scripts/02-under-replicated.sh` -- URP / under-min-ISR / offline partition triage (fix order included)
- `scripts/03-topic-config-audit.sh` -- RF vs min.insync sanity, retention overrides, partition ceilings

## Official Vendor Sources
Cite and fetch only these domains for Apache Kafka (and Confluent Platform/Cloud where covered); anything else needs owner vetting.
- Vendor: Apache Software Foundation (Apache Kafka); Confluent; runtime: OpenJDK
- Domains: `kafka.apache.org`, `docs.confluent.io`, `openjdk.org`, `go.dev`
- Key pages: https://kafka.apache.org/documentation/#security_ssl, https://openjdk.org/jeps/527

## Post-Quantum Cryptography (PQC)

As of 2026-12, Apache Kafka has no PQC setting of its own; brokers and Java clients get hybrid `X25519MLKEM768` TLS 1.3 key exchange on JDK 27+ or 25.0.5+ (JEP 527); JDK 17 and 21, and 25 before 25.0.5, stay classical. Deploy 25.0.5.1+ or 27.0.1.1+, because earlier builds carry CVE-2026-114938. No Apache Kafka or Confluent PQC statement was confirmed.

- **Always treat Kafka as a harvest-now-decrypt-later target.** Topics retain sensitive events for long periods and cross the network several times (produce, replicate, consume, MirrorMaker).
- **Always control groups with the JVM, not Kafka**: `-Djdk.tls.namedGroups=X25519MLKEM768,x25519,...` in `KAFKA_OPTS`. Never keep a classical-only `jdk.tls.namedGroups` from old hardening guides, because it silently disables the hybrid.
- **Never stop at the client listener.** Inter-broker replication, the KRaft controller quorum and MirrorMaker links stay classical until every JVM on that link is PQ-capable.
- **Until the JVM runs on JDK 27+ or 25.0.5+ (JEP 527)**, front client listeners with a PQC-capable TLS proxy, or tunnel replication links. Make sure librdkafka clients link OpenSSL 3.5+ and Go clients declare `go 1.24`+ in `go.mod`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, JDK/client matrix, configuration, verification and interim hardening.
