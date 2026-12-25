---
name: pulsar
description: "Expert coverage of Apache Pulsar 4.x and 5.x distributed messaging and streaming platform: broker/BookKeeper architecture, multi-tenancy, subscription types, geo-replication, tiered storage, Pulsar Functions, Pulsar IO connectors, transactions, and topic compaction. Use for \"Pulsar\", \"Apache Pulsar\", \"BookKeeper\", \"bookie\", \"Pulsar broker\", \"Pulsar topic\", \"Pulsar namespace\", \"Pulsar tenant\", \"Pulsar subscription\", \"Exclusive subscription\", \"Shared subscription\", \"Key_Shared\", \"Failover subscription\", \"Pulsar geo-replication\", \"tiered storage Pulsar\", \"Pulsar Functions\", \"Pulsar IO\", \"pulsar-admin\", \"Pulsar proxy\", \"Pulsar transaction\", \"topic compaction\", \"Pulsar SQL\", \"KoP\", \"Kafka on Pulsar\", \"managed ledger\", \"Pulsar schema\"."
license: MIT
---

# Apache Pulsar

This skill covers Apache Pulsar 5.0 and 4.x.

| Line | Latest patch (2026-12-25) | Support |
|---|---|---|
| 5.0 LTS | 5.0.2 | Active until 2028-10-05, security fixes until 2029-10-05 |
| 4.0 LTS | 4.0.15 | Security fixes only, until 2027-10-21 |
| 4.2 | 4.2.6 | Ended 2026-09-24 |
| 4.1 | 4.1.3 | Ended 2026-03-08 |

Put new clusters on 5.0 LTS. Check current dates at https://pulsar.apache.org/contribute/release-policy/. Topics covered:

- Broker/BookKeeper separated architecture (stateless brokers, durable storage)
- Multi-tenancy (tenant/namespace/topic hierarchy, resource isolation)
- Four subscription types: Exclusive, Shared, Failover, Key_Shared
- Scalable Topics and the v5 Java client API (5.0)
- Geo-replication (async and sync, active-active, replicated subscriptions)
- Tiered storage (offloading to S3, GCS, Azure Blob with erasure coding)
- Pulsar Functions (serverless stream processing)
- Pulsar IO (source and sink connectors)
- Transactions (atomic consume-process-produce across topics)
- Topic compaction (latest-value-per-key)
- Schema registry (Avro, JSON, Protobuf, compatibility modes)
- Status of Pulsar SQL and KoP, neither of which is part of current Pulsar releases

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture / design** -- Load `references/architecture.md` for broker/BookKeeper, multi-tenancy, topics, subscriptions, geo-replication, tiered storage
   - **Best practices** -- Load `references/best-practices.md` for topic design, subscription selection, producer/consumer tuning, geo-replication, security
   - **Troubleshooting** -- Load `references/diagnostics.md` for backlog issues, BookKeeper problems, broker failures, consumer lag, CLI reference

2. **Identify version** -- Load the "Pulsar 5.0" section of `references/architecture.md` for anything on 5.0 or an upgrade to it: Java floor, metadata store, defaults and client API all changed.

3. **Recommend** -- Provide actionable guidance with `pulsar-admin` commands, broker configuration, and SDK code.

## Core Architecture

### Separated Compute and Storage

```
Producers/Consumers --> Brokers (stateless) --> BookKeeper (bookies, durable storage)
                                             --> Metadata Store (Oxia or ZooKeeper)
```

Brokers are stateless. BookKeeper provides durable storage via ledgers. Adding/removing brokers requires no data migration.

### Multi-Tenancy
```
Instance --> Cluster --> Tenant --> Namespace --> Topic
```
Tenants define auth, allowed clusters. Namespaces define retention, TTL, backlog quotas, dispatch rates, replication.

### Topic Types
- **Persistent:** `persistent://tenant/namespace/topic` -- stored in BookKeeper
- **Non-persistent:** `non-persistent://tenant/namespace/topic` -- broker memory only
- **Partitioned:** Logical topic backed by N internal partition topics

### Subscription Types

| Type | Consumers | Ordering | Ack | Use Case |
|---|---|---|---|---|
| Exclusive | 1 | Strict global | Cumulative | Single pipeline |
| Shared | Many (round-robin) | None | Individual | Work queue |
| Failover | Many (1 active) | Strict (active) | Cumulative | HA pipeline |
| Key_Shared | Many (per-key) | Per-key | Individual | Per-entity ordering |

These are the v4 client API types and still work in 5.0. The v5 Java API for Scalable Topics uses stream, queue and checkpoint consumers instead.

## Anti-Patterns

| Anti-Pattern | Why It Fails | Instead |
|---|---|---|
| Batching with Key_Shared | Different keys in same batch break per-key routing | Disable batching or use key-based batching |
| Default BookKeeper config in production | Underperforming storage, GC issues | Tune journal, entry logs, GC per workload |
| Ignoring backlog quotas | Unbounded backlog fills BookKeeper storage | Set namespace backlog quotas with producer_request_hold |
| Single-partition topics for high throughput | Throughput limited to one broker | Use partitioned topics |
| Expecting replay without a retention policy | Retention is off by default (0/0), so acknowledged messages are deleted | Set namespace retention (size and time) above the backlog quota |
| No TTL or quota on abandoned subscriptions | Unacknowledged backlog is kept until consumed | Set message TTL and a backlog quota; delete unused subscriptions |
| Starting a new cluster on etcd metadata | The etcd metadata store was removed; `etcd:` URLs are unsupported | Use Oxia (recommended) or ZooKeeper |

## Official Vendor Sources
Cite and fetch only these domains for Apache Pulsar; anything else needs owner vetting.
- Vendor: Apache Software Foundation (Apache Pulsar); runtime: OpenJDK
- Domains: `pulsar.apache.org`, `openjdk.org`
- Key pages: https://pulsar.apache.org/docs/next/security-tls-transport/, https://pulsar.apache.org/docs/next/security-encryption/, https://openjdk.org/jeps/527

## Post-Quantum Cryptography (PQC)

As of 2026-12, Apache Pulsar has no PQC setting of its own; with the default JDK TLS provider, hybrid `X25519MLKEM768` is on by default in JDK 27+ and 25.0.5+ (JEP 527). Pulsar 5.0 servers need Java 21+, with Java 25 recommended; deploy 25.0.5.1+, because earlier builds carry CVE-2026-114938. End-to-end message encryption wraps data keys with RSA/EC only. No Pulsar PQC statement was confirmed.

- **Always set groups on the JVM** (`-Djdk.tls.namedGroups=X25519MLKEM768,x25519,...` in `PULSAR_EXTRA_OPTS`) for brokers, proxies and bookies. Never keep a classical-only list.
- **Never forget broker-to-bookie, metadata-store and geo-replication links.** They carry every stored entry, and one classical peer keeps that leg classical.
- **Treat end-to-end-encrypted topics as quantum-exposed at rest.** The RSA/EC-wrapped data key is stored with each message, so limit retention and rotate consumer key pairs.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, configuration, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Broker/BookKeeper layers, multi-tenancy, topics, subscriptions, acknowledgment, batching, chunking, geo-replication, tiered storage, schema registry, transactions, compaction, Pulsar 5.0 changes and upgrade notes, Pulsar Functions/IO, SQL and KoP status
- `references/best-practices.md` -- Topic design, subscription selection, producer/consumer tuning, namespace policies, geo-replication patterns, security, monitoring
- `references/diagnostics.md` -- Backlog growth, BookKeeper issues, broker failures, consumer lag, compaction, geo-replication lag, CLI reference (pulsar-admin)
- `references/pqc-security.md` -- Post-quantum exposure inventory, TLS group configuration, verification, interim hardening
- `references/encryption.md` -- Storage (at-rest) and transport encryption baseline, post-quantum status, actions, vendor sources

## Cross-References

- The `overview` skill -- cross-broker comparisons and event-driven architecture design
- The `kafka` skill -- Kafka comparison and migration context
