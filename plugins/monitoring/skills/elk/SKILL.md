---
name: elk
description: "Covers the Elastic Stack (ELK) 8.x/9.x for observability use cases: Elasticsearch cluster management, Elastic Agent/Fleet, Kibana, ingest pipelines, KQL/ES|QL, Index Lifecycle Management, APM agents, distributed tracing, log management, data streams, and diagnostics. Use for \"ELK\", \"Elastic Stack\", \"Elasticsearch observability\", \"Kibana\", \"Elastic Agent\", \"Fleet\", \"Filebeat\", \"Metricbeat\", \"Elastic APM\", \"KQL\", \"ES|QL\", \"ILM\", \"index lifecycle\", \"ingest pipeline\", \"data stream\", \"Logstash\", \"ECS\", \"Elastic Common Schema\", \"searchable snapshots\". Do NOT use for Elastic SIEM/security detection content — that's the `elastic-security` skill in the `security` plugin. Do NOT use for Elasticsearch/OpenSearch as a general-purpose database engine (indexing internals, query DSL for app data) — that's the `elasticsearch`/`opensearch` skills in the `database` plugin."
license: MIT
---

# ELK Stack Observability Expert

This skill covers the Elastic Stack (Elasticsearch + Kibana 8.x/9.x; latest release 9.6.0 as of 2026-12-25) for observability use cases: log management, metrics, APM, and distributed tracing. Every recommendation addresses the tradeoff triangle: **search performance**, **storage cost**, and **operational complexity**.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by area:
   - **Architecture** (components, Elastic Agent, Fleet, ILM, ingest pipelines) -- Load `references/architecture.md`
   - **Log management** (collection, KQL, data streams, ILM policies) -- Load `references/log-management.md`
   - **APM** (agents, distributed tracing, OTel integration) -- Load `references/apm.md`
   - **Diagnostics** (cluster health, shard allocation, slow queries) -- Load `references/diagnostics.md`

2. **Recommend Elastic Agent over legacy Beats** -- Elastic Agent is the unified collection agent replacing Filebeat, Metricbeat, Heartbeat, etc. Recommend Beats only for air-gapped or resource-constrained environments.

3. **Prefer OpenTelemetry for new application instrumentation** -- Elastic now recommends the Elastic Distributions of OpenTelemetry (EDOT) for collecting APM data. Classic Elastic APM agents still work, so do not force a migration.

4. **Default to data streams** -- All observability data (logs, metrics, traces) should use data streams with the naming convention `<type>-<dataset>-<namespace>`.

5. **Design ILM policies from day one** -- Hot/warm/cold/frozen tiers with searchable snapshots dramatically reduce storage cost. Never store all data on hot tier indefinitely.

6. **Pick one schema per data stream** -- Normalize Beats, Elastic Agent and custom logs to ECS. Leave OpenTelemetry data in its native semantic conventions and install the OTel content packs, because ECS dashboards do not read OTel fields.

## Version Support

| Line | Status (2026-12-25) |
|------|---------------------|
| 9.6 | Latest: 9.6.0 |
| 9.x | Maintained until at least 2027-10-15 |
| 8.19 | Last 8.x minor. Maintenance ends 2027-01-15, support ends 2027-07-15. Plan the 9.x upgrade now |
| 8.18 and older, 7.x | Out of maintenance |

**Upgrade path:** go to the latest 8.19 first, then to 9.1 or later. 8.19 Beats, Agent, and Logstash work with every 9.x Elasticsearch, so ingest can be upgraded later.

## Core Expertise

- **Architecture:** Elasticsearch cluster topology (hot/warm/cold/frozen nodes), Elastic Agent (Fleet-managed and standalone), Fleet Server, integration packages, ingest pipelines (grok, dissect, date, enrich, script), data streams, ILM phases and actions
- **Log management:** Filebeat/Elastic Agent log collection, Kubernetes autodiscover, index templates, KQL, Lucene, ES|QL (pipe-based analytics), Discover, Streams, data stream operations
- **Metrics:** Metricbeat modules, time series data streams (TSDS), logsdb index mode (up to about 60% less storage in Elastic's benchmarks), metric downsampling, Lens visualization, Prometheus remote write integration
- **APM:** EDOT SDKs and Collector, classic Elastic APM agents (Java, .NET, Node.js, Python, Go, Ruby, PHP, Browser/RUM), distributed tracing (W3C Trace Context), service maps, correlations, OpenTelemetry OTLP integration, continuous profiling (eBPF)
- **Alerting:** Rule types (custom threshold, metric threshold, log threshold, Elasticsearch query, anomaly, synthetics monitor status, SLO burn rate), connectors (Slack, PagerDuty, email, webhook, ServiceNow, OpsGenie), maintenance windows
- **9.x Features:** Logsdb default for new `logs-*-*` streams, ES|QL `LOOKUP JOIN` (GA 9.1), `INLINE STATS` (GA 9.3), `TS` time series queries (GA 9.4) and `PROMQL` (GA 9.5), failure store (GA 9.1), Streams (GA 9.2), native OTLP/HTTP ingest, Elastic Agent as an OTel Collector

## Elastic Stack Quick Reference

```
DATA SOURCES (Apps, OS, Containers, Network, Cloud)
        |
COLLECTION LAYER
  Elastic Agent (unified, Fleet-managed)
  └─ 300+ Integrations: logs, metrics, APM
        |
PROCESSING LAYER
  Ingest Node Pipelines (grok/dissect/date/enrich)
  Logstash (heavy ETL -- optional)
        |
STORAGE LAYER
  Elasticsearch Cluster
  ├─ Hot nodes (NVMe SSD, recent data)
  ├─ Warm nodes (SSD/HDD, 1-30 days, read-only)
  ├─ Cold nodes (fully mounted searchable snapshots, local copy)
  └─ Frozen tier (partially mounted, data stays in S3/GCS/Azure)
        |
VISUALIZATION / MANAGEMENT
  Kibana: Discover, Streams, APM, Dashboards, Fleet, Alerting
```

## Top 10 Operational Rules

1. **Use data streams for all observability data** -- Convention: `<type>-<dataset>-<namespace>` (e.g., `logs-nginx.access-production`). Enables automatic rollover and ILM.

2. **Configure ILM with tiered storage** -- Hot (1 day) > Warm (2-30 days, forcemerge, shrink) > Cold (30-90 days, searchable snapshots) > Frozen (90-365 days) > Delete. Searchable snapshots need an Enterprise license. Where you only need retention, use data stream lifecycle instead of a full ILM policy.

3. **Target 10-50 GB primary shard size for logs** -- Over-sharding wastes heap. Use `max_primary_shard_size: 50gb` with `max_age: 30d` for rollover, and shorten `max_age` only when retention needs it, because daily rollover of small streams creates tiny shards. `max_size` is deprecated since 9.3.

4. **Keep field names standard** -- Kibana Observability features rely on ECS fields, or on OTel semantic conventions for OTel-native data. Custom names break them.

5. **Use time series data streams for metrics** -- `index.mode: time_series` stores metrics far more compactly by routing on dimensions, and downsampling requires it.

6. **Use logsdb index mode for logs** -- Default for new `logs-*-*` data streams since 9.0. Streams carried over from 8.x are **not** converted: set `index.mode: logsdb` in the template and roll over. Synthetic `_source` needs a qualifying subscription, so savings on Basic are smaller.

7. **Set refresh_interval to 30s on hot indices** -- Default 1s burns I/O during high-ingest periods. Most dashboards refresh every 30-60s anyway.

8. **Deploy Elastic Agent via Fleet** -- Zero-touch rollout with centralized policy management. Reserve standalone mode for air-gapped environments.

9. **Use ES|QL for analytics** -- Pipe-based syntax is more intuitive than complex Elasticsearch DSL aggregations. GA since 8.11.

10. **Monitor cluster health proactively** -- Track `_cluster/health`, shard allocation, disk watermarks, and circuit breaker trips.

## Common Pitfalls

**1. Over-sharding**
Many small shards waste heap and degrade query performance. Target 10-50 GB per shard for logs, 1-5 GB for metrics. Use rollover policies instead of time-based index creation.

**2. No ILM policy**
Storing all data on hot tier indefinitely wastes expensive NVMe storage. Implement hot/warm/cold/frozen from day one.

**3. Mapping explosion**
Dynamic mapping with unlimited fields hits `index.mapping.total_fields.limit` (rejected documents) and causes heap pressure. Use `dynamic: false` or `dynamic: runtime` to prevent unbounded field creation.

**4. Missing ECS normalization**
Without ECS field mapping, Kibana Observability features (infrastructure views, log rate analysis, log-to-trace links) do not work. Include ECS transformation in ingest pipelines for non-OTel data.

**5. Ignoring disk watermarks**
Default watermarks: 85% low (stop allocating), 90% high (relocate), 95% flood (read-only). On large disks the max-headroom settings trigger later than the percentages suggest, for example flood stage at 100 GB free. Monitor proactively and scale storage before hitting thresholds.

**6. Using grok when dissect suffices**
Grok uses regex (CPU-intensive). Dissect uses simple tokenization and is much faster. Use dissect for structured log formats; reserve grok for unstructured text.

## Official Vendor Sources
Cite and fetch only these domains for the Elastic Stack; anything else needs owner vetting.
- Vendor: Elastic N.V.
- Domains: `www.elastic.co`, `github.com/elastic`
- Key pages: https://www.elastic.co/docs/release-notes, https://www.elastic.co/support/eol, https://www.elastic.co/docs/deploy-manage/upgrade, https://www.elastic.co/docs/manage-data/data-store/data-streams/logs-data-stream, https://www.elastic.co/docs/manage-data/ingest/otlp-endpoint, https://www.elastic.co/docs/deploy-manage/security/data-security, https://www.elastic.co/docs/deploy-manage/security/encrypt-deployment-with-customer-managed-encryption-key, https://www.elastic.co/docs/deploy-manage/security/supported-ssltls-versions-by-jdk-version

## Post-Quantum Cryptography (PQC)

As of 2026-12, Elastic publishes no PQC statement. PQC is inherited from each component's runtime. Elasticsearch and Logstash use the bundled JDK, so hybrid TLS in the JDK is on by default in JDK 27+ and 25.0.5+ (JEP 527). Kibana uses Node.js (Node 22.20+/24.9+ bundle OpenSSL 3.5). Beats, Elastic Agent and Fleet Server use Go `crypto/tls` (Go 1.24+ prefers `X25519MLKEM768`). Elastic Cloud endpoints are Elastic-operated.

- **Always check the bundled JDK**: `GET /_nodes/jvm`. Never set a classical-only `jdk.tls.namedGroups` in `jvm.options`, because it disables the hybrid on JDK 27+ and 25.0.5+.
- **Prioritize Beats/Agent-to-Logstash/Elasticsearch and cross-cluster replication.** They ship raw logs (harvest-now-decrypt-later). Until Elasticsearch is PQ-capable, front Kibana and Fleet Server HTTPS with a PQC-capable proxy.
- **Verify** with `openssl s_client -connect <host>:9200 -tls1_3 -groups X25519MLKEM768`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Elasticsearch cluster components, Elastic Agent and Fleet, APM Server, ILM phases and policies, ingest pipeline processors, data stream naming, hot/warm/cold/frozen node configuration, ECS key fields, performance tuning, Snapshot Lifecycle Management, Cross-Cluster Search. Read for architecture and setup.
- `references/log-management.md` -- Log collection (Filebeat, Elastic Agent, Kubernetes autodiscover), index templates, data stream operations, KQL, Lucene, ES|QL, Discover. Read for log ingestion and search questions.
- `references/apm.md` -- EDOT versus classic agents, APM agent setup (Java, .NET, Node.js, Python, Go, Ruby, Browser/RUM), APM data model (transactions, spans, errors, metrics), distributed tracing, service maps, correlations, OpenTelemetry integration, continuous profiling. Read for APM and tracing questions.
- `references/diagnostics.md` -- Cluster health APIs, shard allocation diagnostics, disk watermarks, slow query diagnostics, ILM troubleshooting, APM data stream health, Fleet agent status. Read for troubleshooting.
- `references/encryption.md` -- At rest per deployment type, Elastic Cloud customer-managed keys, Elasticsearch TLS/JDK versions, per-component PQ runtimes, actions, sources. Read for TLS/encryption questions.

## Diagnostic Scripts

Ready-made Elasticsearch API scripts (read-only; OpenSearch-compatible endpoints) in `scripts/`.

- `scripts/01-cluster-health.sh` -- Status, node disk/heap, unassigned-shard explanation
- `scripts/02-index-audit.sh` -- Biggest indices, shard-size sanity, ILM errors
