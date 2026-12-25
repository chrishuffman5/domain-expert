# ELK Stack Architecture

## Elastic Stack Components

```
DATA SOURCES (Apps, OS, Containers, Network, Cloud)
        |
COLLECTION LAYER
  Elastic Agent (unified, Fleet-managed)     Beats (legacy/lightweight)
  └─ Integrations: logs, metrics, APM        ├─ Filebeat  ├─ Metricbeat
                                             ├─ Heartbeat ├─ Auditbeat
                                             └─ Packetbeat
        |
PROCESSING LAYER
  Ingest Node Pipelines (grok/dissect/date/enrich)
  Logstash (heavy ETL -- optional)
        |
STORAGE LAYER
  Elasticsearch Cluster
  ├─ Hot nodes (fast NVMe SSD, recent data)
  ├─ Warm nodes (SSD/HDD, 1-30 days, read-only)
  ├─ Cold nodes (fully mounted searchable snapshots, local copy)
  └─ Frozen tier (partially mounted, data stays in object storage)
        |
VISUALIZATION / MANAGEMENT
  Kibana: Discover, Streams, APM, Dashboards, Fleet, Alerting
```

## Elasticsearch -- Observability Role

Stores and indexes logs, metrics, and traces. Provides near-real-time search and aggregation.

**Data streams:** Time-ordered abstraction over backing indices. Naming: `<type>-<dataset>-<namespace>` (e.g., `logs-nginx.access-production`). Always writes to the latest backing index; ILM triggers automatic rollover.

**Time series data streams (TSDS):** `index.mode: time_series` for metrics. Documents are routed and sorted by dimension, which compresses far better and allows downsampling. From 9.5, documents with `@timestamp` more than 9 minutes in the future are rejected by default (30 minutes before): raise `index.look_ahead_time` if clients have clock skew.

**Logsdb index mode:** Default for new `logs-*-*` data streams since 9.0. Elastic's benchmarks show up to 60% less storage at a 10-20% indexing cost. Clusters upgraded from 8.x keep existing `logs-*-*` streams in standard mode: set `index.mode: logsdb` in the template or `@custom` component template, then roll over.

**Failure store (GA 9.1):** Documents that fail mapping or an ingest pipeline go to a separate failure store in the same data stream instead of being rejected. Query it with `FROM logs-myapp-default::failures`. Enable it for custom log streams.

**Data stream lifecycle:** A simpler alternative to ILM that handles rollover and retention with one `data_retention` value. Use ILM when you need tiers, shrink, or searchable snapshots.

**Streams (GA 9.2):** Kibana UI for parsing, routing, and retention on data streams, on top of the same pipelines and templates.

## Elastic Agent and Fleet

**Elastic Agent** is a single binary running multiple integrations, replacing separate Beats:

- **Fleet-managed:** Policies pushed from Kibana Fleet UI. Zero-touch rollout -- enroll once, policy applied automatically
- **Standalone mode:** Config file (`elastic-agent.yml`) without Fleet Server -- useful for air-gapped environments
- **Fleet Server:** Special Elastic Agent instance acting as relay between agents and Kibana/Elasticsearch
- **OTel Collector mode:** Elastic Agent embeds an OpenTelemetry Collector (GA 9.2), in the same `elastic-agent.yml` or as a separate gateway
- **Integration packages:** 300+ pre-built configurations from the Elastic Package Registry

```yaml
# elastic-agent.yml (standalone)
outputs:
  default:
    type: elasticsearch
    hosts: ["https://es-cluster:9200"]
    api_key: "key-id:key-value"
inputs:
  - type: filestream          # `logfile` is the legacy input
    id: nginx-access
    streams:
      - id: nginx-access-logs
        data_stream: { dataset: nginx.access }
        paths: ["/var/log/nginx/access.log"]
        processors:
          - add_fields: { fields: { service.name: nginx } }
  - type: system/metrics
    id: system-metrics
    streams:
      - metricsets: [cpu]
        data_stream: { dataset: system.cpu }
        period: 10s
      - metricsets: [memory]
        data_stream: { dataset: system.memory }
        period: 10s
```

```bash
# Enroll an agent with Fleet
elastic-agent install \
  --url=https://fleet-server:8220 \
  --enrollment-token=<token> \
  --certificate-authorities=/path/to/ca.crt
```

## APM Server

Receives traces, transactions, errors, and metrics from language agents:
- Run it as the `apm` integration managed by Fleet, or as the standalone `apm-server` binary. Both are supported in 9.x
- Default port: 8200
- Supports the Elastic agent protocol and OpenTelemetry OTLP (gRPC and HTTP)
- New OTel-first deployments can use an Elastic Agent gateway Collector instead of APM Server

## Index Lifecycle Management (ILM)

| Phase | Typical Age | Storage | Key Actions |
|-------|-------------|---------|-------------|
| Hot | 0-1 days | Fast NVMe SSD | Write, rollover, set_priority |
| Warm | 1-30 days | SSD/HDD | Read-only, shrink, forcemerge |
| Cold | 30-90 days | Fully mounted searchable snapshot (local copy, no replicas) | searchable_snapshot |
| Frozen | 90-365 days | Partially mounted searchable snapshot (object storage + local cache) | searchable_snapshot |
| Delete | >365 days | -- | delete |

Searchable snapshots need an Enterprise license. Without one, use `allocate` and `readonly` in cold and skip frozen. In the policy below, `min_age` counts from rollover, not from ingest.

```json
PUT _ilm/policy/observability-logs
{
  "policy": {
    "phases": {
      "hot": {
        "min_age": "0ms",
        "actions": {
          "rollover": { "max_age": "30d", "max_primary_shard_size": "50gb" },
          "set_priority": { "priority": 100 }
        }
      },
      "warm": {
        "min_age": "2d",
        "actions": {
          "shrink": { "number_of_shards": 1 },
          "forcemerge": { "max_num_segments": 1 },
          "set_priority": { "priority": 50 }
        }
      },
      "cold": {
        "min_age": "30d",
        "actions": {
          "searchable_snapshot": { "snapshot_repository": "my-s3-repo" },
          "set_priority": { "priority": 0 }
        }
      },
      "frozen": {
        "min_age": "90d",
        "actions": { "searchable_snapshot": { "snapshot_repository": "my-s3-repo" } }
      },
      "delete": { "min_age": "365d", "actions": { "delete": {} } }
    }
  }
}
```

## Ingest Pipelines

Transform documents before indexing. Defined via Kibana or API.

| Processor | Purpose |
|-----------|---------|
| `grok` | Regex-based field extraction from unstructured text |
| `dissect` | Fast tokenization for structured text (faster than grok) |
| `date` | Parse timestamp strings into `@timestamp` |
| `rename` / `remove` / `set` | ECS field normalization |
| `json` / `kv` | Parse JSON strings or key=value pairs |
| `geoip` / `ip_location` / `user_agent` | Enrich IP with location / parse User-Agent |
| `enrich` | Lookup from an enrich policy (e.g., asset DB) |
| `script` | Painless script for complex transforms |
| `drop` | Discard documents matching a condition |

```json
PUT _ingest/pipeline/nginx-access-parse
{
  "processors": [
    { "grok": { "field": "message", "patterns": ["%{COMBINEDAPACHELOG}"] } },
    { "date": { "field": "timestamp", "formats": ["dd/MMM/yyyy:HH:mm:ss Z"], "target_field": "@timestamp" } },
    { "rename": { "field": "clientip", "target_field": "source.ip" } },
    { "remove": { "field": ["timestamp", "ident", "auth"] } },
    { "set": { "field": "event.dataset", "value": "nginx.access" } }
  ],
  "on_failure": [{ "set": { "field": "error.message", "value": "{{ _ingest.on_failure_message }}" } }]
}
```

## Elastic Common Schema (ECS)

Always normalize to ECS in ingest pipelines -- required for Kibana Observability features.

| Category | Fields |
|----------|--------|
| Core | `@timestamp`, `message` |
| Host | `host.name`, `host.ip`, `host.os.type` |
| Service | `service.name`, `service.version`, `service.environment` |
| Log | `log.level`, `log.logger` |
| Event | `event.dataset`, `event.module`, `event.category`, `event.outcome` |
| Trace | `trace.id`, `transaction.id`, `span.id` |
| HTTP | `http.request.method`, `http.response.status_code`, `url.full` |
| User | `user.name`, `user.id` |

## Hot-Warm-Cold-Frozen Node Configuration

```yaml
# elasticsearch.yml -- hot node
node.roles: [data_hot, ingest]

# elasticsearch.yml -- warm node
node.roles: [data_warm]

# ILM automatically targets tiers via _tier_preference routing
```

## Performance Tuning

- **Refresh interval:** Set `index.refresh_interval: 30s` on hot indices during high ingest (default 1s burns I/O)
- **Bulk indexing:** 5-15 MB batches; 1-3 concurrent bulk threads per shard
- **Mapping explosion:** Use `dynamic: false` or `dynamic: runtime` to prevent unbounded field creation
- **Index sorting:** Logsdb already sorts by `host.name` and `@timestamp`. Override only after measuring
- **Circuit breakers:** Monitor `GET _nodes/stats/breaker` -- trips indicate heap pressure; leave heap on automatic sizing, or set it to at most 50% of RAM and below the compressed-oops threshold (26 GB is safe on most systems, up to about 30 GB on some)

## Snapshot Lifecycle Management (SLM)

```json
PUT _snapshot/my-s3-repo
{ "type": "s3", "settings": { "bucket": "my-es-snapshots", "region": "us-east-1" } }

PUT _slm/policy/daily-snapshots
{
  "schedule": "0 30 1 * * ?",
  "name": "<daily-snap-{now/d}>",
  "repository": "my-s3-repo",
  "config": {
    "indices": ["logs-*", "metrics-*", "traces-*"],
    "include_global_state": false
  },
  "retention": { "expire_after": "30d", "min_count": 5, "max_count": 50 }
}
```

## Cross-Cluster Search (CCS)

```json
PUT _cluster/settings
{ "persistent": { "cluster.remote.us-east.seeds": ["es-us-east-1:9300"] } }
```

Query: `GET us-east:logs-nginx-*,eu-west:logs-nginx-*/_search`. In Kibana data views, use pattern: `us-east:logs-*,eu-west:logs-*`.
