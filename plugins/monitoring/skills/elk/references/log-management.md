# ELK Log Management

## Log Collection -- Filebeat / Elastic Agent

### Filebeat Configuration

```yaml
# filebeat.yml
filebeat.inputs:
  - type: filestream          # the "log" input is deprecated
    id: nginx-access
    paths: ["/var/log/nginx/access.log"]
  - type: filestream
    id: app-json
    paths: ["/opt/app/logs/*.json"]
    parsers:
      - ndjson: { target: "", overwrite_keys: true }

# Modules live in modules.d/: run `filebeat modules enable nginx system`
filebeat.config.modules:
  path: ${path.config}/modules.d/*.yml

output.elasticsearch:
  hosts: ["https://es:9200"]
  api_key: "${ES_API_KEY}"

setup.ilm.enabled: true        # Filebeat writes to its own filebeat-<version> data stream
```

### Kubernetes Log Collection (Autodiscover)

```yaml
filebeat.autodiscover:
  providers:
    - type: kubernetes
      node: ${NODE_NAME}
      hints.enabled: true        # reads labels: co.elastic.logs/module, etc.
      hints.default_config:
        type: filestream        # the "container" input is deprecated
        id: container-${data.kubernetes.container.id}
        paths: ["/var/log/containers/*${data.kubernetes.container.id}.log"]
        parsers:
          - container: ~
        prospector.scanner.symlinks: true
```

With Elastic Agent on Kubernetes: install as a DaemonSet via the Kubernetes integration in Fleet. Automatically enriches logs with `kubernetes.pod.name`, `kubernetes.namespace`, `kubernetes.container.name`.

## Index Templates for Logs

```json
PUT _index_template/logs-myapp
{
  "index_patterns": ["logs-myapp-*"],
  "data_stream": {},
  "priority": 200,
  "template": {
    "settings": {
      "index.mode": "logsdb",
      "number_of_shards": 1,
      "number_of_replicas": 1,
      "index.lifecycle.name": "observability-logs",
      "default_pipeline": "logs-myapp-parse"
    },
    "mappings": {
      "dynamic_templates": [{
        "strings_as_keyword": {
          "match_mapping_type": "string",
          "mapping": { "type": "keyword", "ignore_above": 1024 }
        }
      }],
      "properties": {
        "@timestamp":   { "type": "date" },
        "message":      { "type": "text" },
        "log.level":    { "type": "keyword" },
        "service.name": { "type": "keyword" },
        "trace.id":     { "type": "keyword" }
      }
    }
  }
}
```

## Data Stream Operations

```bash
GET  _data_stream/logs-*                          # list data streams
GET  _data_stream/logs-nginx.access-prod/_stats   # stats
POST logs-nginx.access-prod/_rollover             # manual rollover
GET  .ds-logs-nginx.access-prod-*/_ilm/explain    # ILM state of the backing indices
POST <backing-index>/_ilm/retry                   # retry failed ILM step
```

## KQL (Kibana Query Language)

KQL is the default query language in Kibana's search bar:

```kql
service.name: "nginx"                           # field match
url.path: /api/*                                # wildcard
log.level: ("ERROR" or "FATAL")                 # multiple values
http.response.status_code >= 400 and http.response.status_code < 500   # range
NOT http.response.status_code: 200              # negation
kubernetes.pod.name: myapp-*                    # wildcard (quotes would make it literal)
http.request.body.content: *                    # field exists
```

## Lucene Query Syntax

For regular expressions, fuzzy matching, and boosting, which KQL lacks. Switch the language in the search bar. ES|QL does not use it.

```
service.name:nginx AND status:[400 TO 599]
message:"connection refused"
url.path:/\/api\/v[0-9]+\//
@timestamp:[now-1h TO now]
message:connectoin~1                            # fuzzy
```

## ES|QL (8.11+ GA)

Pipe-based analytics language:

```esql
FROM logs-nginx.access-prod
| WHERE @timestamp >= NOW() - 1 hour
| WHERE http.response.status_code >= 500
| STATS count = COUNT(*) BY service.name
| SORT count DESC
| LIMIT 10
```

ES|QL additions in 9.x:

| Command | Purpose | Status |
|---------|---------|--------|
| `LOOKUP JOIN` | Join with a lookup-mode index, no enrich policy | GA 9.1 |
| `INLINE STATS` | Add aggregates to each row without collapsing rows | GA 9.3 |
| `TS` | Query time series data streams with `RATE()` and similar | GA 9.4 |
| `PROMQL` | Run PromQL against time series data streams | GA 9.5 |

```esql
FROM logs-nginx.access-prod
| INLINE STATS avg_ms = AVG(event.duration) BY url.path
| WHERE event.duration > 3 * avg_ms
| LOOKUP JOIN service_owners ON service.name
| KEEP @timestamp, url.path, event.duration, avg_ms, owner
| LIMIT 100
```

Check the version before using these: on 8.19 most are missing or in preview.

## Discover and Streams

- **Discover:** The one place to explore logs. Select a data view or use ES|QL, set the time range, and filter. It has log-aware columns, pattern analysis, and field statistics. Save sessions to dashboards.
- **Logs Explorer:** Retired in favor of Discover. Do not send users there on 9.x.
- **Streams (GA 9.2):** Configure parsing, routing, and retention per data stream in the UI.

## Metric Data Streams and Downsampling

Metrics follow `metrics-<dataset>-<namespace>` naming. Time series mode + ILM downsampling reduces long-term storage. Downsampling works only on indices with `index.mode: time_series`, and the hot phase must include `rollover`. Each later interval must be a multiple of the earlier one:

```json
PUT _ilm/policy/metrics-7d
{
  "policy": {
    "phases": {
      "hot":  { "actions": { "rollover": { "max_age": "1d" }, "downsample": { "fixed_interval": "1m" } } },
      "warm": { "min_age": "2d", "actions": { "downsample": { "fixed_interval": "1h" } } },
      "delete": { "min_age": "7d", "actions": { "delete": {} } }
    }
  }
}
```

## Kibana Visualization

- **Lens (recommended):** Drag-and-drop. Chart types: line, bar, area, metric, gauge, heatmap. Formula editor: `count() / moving_average(count(), window=5)`. Layer-based overlays and reference lines.
- **TSVB and aggregation-based editors:** Legacy. Keep existing panels working, build new ones in Lens or ES|QL, and use the convert-to-Lens action when you touch an old one.

## Shard Strategy Best Practices

- **Target shard size:** 10-50 GB for logs; 1-5 GB for metrics (TSDB)
- **Rollover thresholds:** `max_primary_shard_size: 50gb` + `max_age: 30d` -- whichever comes first. Use a shorter `max_age` only when retention must be more precise
- **Avoid over-sharding:** Each shard consumes heap; many small shards degrade cluster stability
- **Replicas:** 1 replica on hot/warm for resilience; 0 replicas on cold/frozen to save storage
