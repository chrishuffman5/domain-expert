---
name: nats
description: "Expert coverage of NATS 2.x messaging system (2.10-2.15): Core NATS pub/sub, JetStream persistence, KV Store, Object Store, clustering, leaf nodes, super-clusters, and decentralized security. Use for \"NATS\", \"nats-server\", \"JetStream\", \"NATS stream\", \"NATS consumer\", \"subject\", \"queue group\", \"leaf node\", \"gateway\", \"super-cluster\", \"NATS KV\", \"Key-Value store NATS\", \"Object Store NATS\", \"nats CLI\", \"nsc\", \"NKey\", \"JWT auth NATS\", \"nats pub\", \"nats sub\", \"nats request\", \"nats reply\", \"Core NATS\", \"nats-top\", \"NATS account\", \"NATS mirror\", \"NATS source\", \"atomic publish\", \"message TTL NATS\"."
license: MIT
---

# NATS

This skill covers NATS 2.10 through 2.15.

| Line | Latest patch (2026-12-25) | Status |
|---|---|---|
| 2.15 | 2.15.4 | Latest |
| 2.14 | 2.14.11 | Maintained |
| 2.13 | -- | Never released |
| 2.12, 2.11 | 2.12.15, 2.11.17 | End of life |

Only the latest and the previous minor get patches, and a new minor arrives roughly every six months (https://docs.nats.io/release-notes/). Run at least 2.15.1 or 2.14.8, which fix an auth callout bypass. Topics covered:

- Core NATS (fire-and-forget pub/sub, subject-based addressing, queue groups, request/reply)
- JetStream (persistent streams, consumers, deduplication, exactly-once, retention policies)
- KV Store (bucket CRUD, watch, history, compare-and-swap, per-key TTL)
- Object Store (large file chunking, metadata, links)
- Clustering (route-based full mesh, RAFT consensus for JetStream, multi-route connections)
- Super-clusters (gateways for cross-cluster connectivity, interest propagation)
- Leaf nodes (hub-and-spoke, edge/IoT, hybrid cloud)
- Security (accounts, NKey, JWT decentralized auth, auth callout, mTLS)
- Monitoring (HTTP endpoints, nats-top, Prometheus exporter, system account events)
- Stream mirrors and sources (geographic distribution, aggregation, mirror promotion)

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for consumer lag, stream issues, cluster health, connectivity, and CLI tools
   - **Architecture / design** -- Load `references/architecture.md` for Core NATS, JetStream, clustering, security, KV/Object Store
   - **Best practices** -- Load `references/best-practices.md` for subject design, stream configuration, consumer tuning, security, monitoring

2. **Identify version** -- Key version gates:
   - Multi-filter consumers, S2 compression, subject transforms, auth callout (2.10)
   - Per-message TTL, consumer pausing, priority groups, distributed tracing (2.11)
   - Atomic batch publish, distributed counters, delayed scheduling, mirror promotion, strict mode default (2.12)
   - Fast batch publish, repeating schedules, mirroring of WorkQueue and Interest streams, consumer reset (2.14)
   - Default limit of 1000 consumers per stream, server evacuation, backup format v2 (2.15)

3. **Load context** -- Read the relevant reference file before answering.

4. **Recommend** -- Provide actionable guidance with `nats` CLI commands, server config, and SDK examples.

## Core Architecture

### Core NATS (Fire-and-Forget)

Sub-millisecond latency. No persistence. If no subscriber exists, message is dropped. Optimized for speed and simplicity.

### Subject-Based Addressing

Subjects use `.` as token separator. Wildcards (subscribers only): `*` (single token), `>` (multi-token tail).
```
orders.us.created       -- specific subject
orders.*.created        -- matches orders.us.created, orders.eu.created
orders.>                -- matches orders.us, orders.us.east.created
```

### Queue Groups

Built-in load balancing. Multiple subscribers on same queue group receive messages round-robin:
```bash
nats sub --queue workers "orders.>"    # subscriber 1
nats sub --queue workers "orders.>"    # subscriber 2 (load-balanced)
```

### JetStream

Built-in persistence engine. Streams capture messages from subjects. Consumers track position independently.

**Retention policies:** `LimitsPolicy` (default, retain to limits), `WorkQueuePolicy` (consume-once), `InterestPolicy` (retain while consumers exist).

**Consumer types:** Pull (recommended) or Push. Durable (named, persistent state) or Ephemeral.

### KV Store and Object Store

KV: Built on JetStream streams. Consistent key-value with watch, history, CAS. Object Store: Large binary chunking with metadata and SHA-256 checksums.

## Anti-Patterns

| Anti-Pattern | Why It Fails | Instead |
|---|---|---|
| Using Core NATS for critical business events | No persistence; messages dropped if no subscriber | Use JetStream with explicit ack |
| Unbounded streams without limits | Disk fills up; no backpressure | Set MaxAge, MaxBytes, MaxMsgs |
| Push consumers for work queue patterns | Less control over flow; harder to scale | Use pull consumers |
| Publishing to wildcards | Not supported; server rejects | Publish to specific subjects |
| Large deduplication windows | Memory overhead per tracked ID | Keep Duplicates window as short as practical (default 2min) |
| Even-sized clusters | Split-brain risk | Use odd node counts (3 or 5) |

## Official Vendor Sources
Cite and fetch only these domains for NATS; anything else needs owner vetting.
- Vendor: Synadia / CNCF NATS project; runtime: Go project (nats-server)
- Domains: `docs.nats.io`, `github.com/nats-io`, `go.dev`
- Key pages: https://docs.nats.io/running-a-nats-service/configuration/securing_nats/tls, https://docs.nats.io/reference/config/tls, https://docs.nats.io/running-a-nats-service/nats_admin/jetstream_admin/encryption_at_rest, https://go.dev/doc/godebug

## Post-Quantum Cryptography (PQC)

As of 2026-12, NATS publishes no PQC statement. nats-server uses Go `crypto/tls`, which offers hybrid `X25519MLKEM768` by default (Go 1.24+) only when the build's `go.mod` declares `go 1.24`+ and `curve_preferences` is not set. nats-server 2.12.0, 2.14.7 and 2.15.4 all meet the `go.mod` condition, and a 2.15.4 server was confirmed to negotiate `X25519MLKEM768` by default (tested 2026-12-25). NKeys and JWTs are Ed25519 only.

- **Always check the build**: `go version -m nats-server`. If it reports `tlsmlkem=0` in DefaultGODEBUG, that build is classical.
- **Never set `curve_preferences` without `X25519MLKEM768` in it.** An explicit list replaces the PQ default. nats-server 2.15.4 accepts that name. Never set `GODEBUG=tlsmlkem=0`.
- **Prioritize routes, gateways and leaf nodes**: they carry JetStream replication and WAN traffic. Upgrade every server, because one old build keeps its links classical.
- **Guard operator and account signing keys offline.** They are long-lived Ed25519 roots with no PQ alternative yet.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, client matrix, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Core NATS, JetStream streams/consumers, KV Store, Object Store, clustering (routes, gateways, leaf nodes), security (accounts, NKey, JWT, auth callout), monitoring
- `references/best-practices.md` -- Subject namespace design, stream configuration, consumer tuning, deduplication, security hardening, monitoring setup, version-specific features
- `references/diagnostics.md` -- Stream lag, consumer issues, cluster health, RAFT troubleshooting, connectivity, slow consumers, CLI reference, health checks
- `references/pqc-security.md` -- Post-quantum exposure inventory, TLS group configuration, verification, interim hardening
- `references/encryption.md` -- Storage (at-rest) and transport encryption baseline, post-quantum status, actions, vendor sources

## Cross-References

- The `overview` skill -- cross-broker comparisons and event-driven architecture design
