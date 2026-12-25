# OpenTelemetry Collector

> Checked against Collector v0.167.0 (core and contrib, December 2026). Component behavior changes between 0.x releases: check the version with `otelcol-contrib --version` before copying config.

## What Changed Recently

| Change | What to write now |
|--------|-------------------|
| Component types moved to snake_case; old names still work as deprecated aliases | `otlp_grpc`, `otlp_http`, `file_log`, `host_metrics`, `k8s_attributes`, `prometheus_remote_write`, `load_balancing`, `span_metrics`, `service_graph`, `resource_detection` |
| `batch` processor deprecated in v0.167.0 (planned removal v0.177.0) | Batch in the exporter with `sending_queue.batch` |
| `loki` exporter removed | `otlp_http` to Loki's `/otlp` endpoint |
| `service.telemetry.metrics.address` ignored since v0.123.0 | `service.telemetry.metrics.readers` |
| `filter` and `transform` accept flat conditions and statements with context paths | `span.attributes["http.route"]` instead of a nested context block |
| `resource_to_telemetry_conversion` deprecated in Prometheus exporters | `resource_constant_labels` |

On a Collector older than the release that introduced a new name, keep the old name. Run `otelcol-contrib validate --config=config.yaml` before every rollout.

## Configuration File Structure

```yaml
receivers:
  <receiver_name>:
    <config>

processors:
  <processor_name>:
    <config>

exporters:
  <exporter_name>:
    <config>

connectors:
  <connector_name>:
    <config>

extensions:
  <extension_name>:
    <config>

service:
  extensions: [<list>]
  pipelines:
    traces:
      receivers: [<list>]
      processors: [<list>]
      exporters: [<list>]
    metrics:
      receivers: [<list>]
      processors: [<list>]
      exporters: [<list>]
    logs:
      receivers: [<list>]
      processors: [<list>]
      exporters: [<list>]
  telemetry:
    logs:
      level: info
    metrics:
      readers:
        - pull:
            exporter:
              prometheus:
                host: '0.0.0.0'   # default is 127.0.0.1, unreachable from outside a container
                port: 8888
```

## Receivers

### otlp -- OTLP over gRPC and HTTP

```yaml
receivers:
  otlp:
    protocols:
      grpc:
        endpoint: 0.0.0.0:4317
        max_recv_msg_size_mib: 4
      http:
        endpoint: 0.0.0.0:4318
        cors:
          allowed_origins: ["*"]
```

### prometheus -- Scrape Prometheus-format endpoints

```yaml
receivers:
  prometheus:
    config:
      scrape_configs:
        - job_name: my-service
          scrape_interval: 15s
          static_configs:
            - targets: [localhost:8080]
```

### file_log -- Tail and parse log files

```yaml
receivers:
  file_log:
    include: [/var/log/app/*.log]
    start_at: beginning
    operators:
      - type: json_parser
        timestamp:
          parse_from: attributes.time
          layout: "%Y-%m-%dT%H:%M:%S.%LZ"
      - type: severity_parser
        parse_from: attributes.level
```

### host_metrics -- Host-level metrics (CPU, memory, disk, network)

```yaml
receivers:
  host_metrics:
    collection_interval: 10s
    scrapers:
      cpu:
        metrics:
          system.cpu.utilization:
            enabled: true
      memory:
      disk:
      filesystem:
      network:
      load:
      processes:
```

### k8s_cluster -- Kubernetes cluster-level metrics

```yaml
receivers:
  k8s_cluster:
    collection_interval: 10s
    node_conditions_to_report: [Ready, MemoryPressure, DiskPressure]
    allocatable_types_to_report: [cpu, memory, ephemeral-storage]
```

### journald -- Systemd journal

```yaml
receivers:
  journald:
    directory: /run/log/journal
    units: [ssh, docker, kubelet]
    priority: info
```

### jaeger -- Jaeger-format traces

```yaml
receivers:
  jaeger:
    protocols:
      thrift_http:
        endpoint: 0.0.0.0:14268
      grpc:
        endpoint: 0.0.0.0:14250
```

## Processors

### Batching -- Configure it on the exporter, not as a processor

The `batch` processor is deprecated. Set batching in each exporter's sending queue, so a queued batch survives retries and a persistent queue also covers data waiting to be batched:

```yaml
exporters:
  otlp_grpc:
    endpoint: otelcol-gateway:4317
    sending_queue:
      sizer: items          # count spans, data points, log records
      queue_size: 100000    # size in items; the default sizer counts requests, which are now small
      batch:
        flush_timeout: 1s
        min_size: 8192
        max_size: 16384
```

- **Never run both** the `batch` processor and exporter batching in one pipeline. The Collector warns at startup.
- **Always resize the queue when you migrate.** It now holds unbatched requests, so an old `queue_size: 1000` fills much sooner.
- On older Collectors that still use the processor, keep `batch` as the last processor.

### memory_limiter -- Prevent OOM (MUST be first processor)

```yaml
processors:
  memory_limiter:
    check_interval: 1s
    limit_mib: 512
    spike_limit_mib: 128
```

### attributes -- Add, update, delete, hash attributes

```yaml
processors:
  attributes:
    actions:
      - key: environment
        value: production
        action: insert
      - key: user_agent.original
        action: delete
      - key: db.query.text
        action: hash
      - key: service.name
        from_attribute: k8s.pod.labels.app
        action: upsert
```

### resource -- Mutate Resource attributes

```yaml
processors:
  resource:
    attributes:
      - key: cloud.provider
        value: aws
        action: insert
      - key: host.name
        from_attribute: k8s.node.name
        action: upsert
```

### filter -- Drop spans, metrics, or logs (OTTL expressions)

```yaml
processors:
  filter:
    error_mode: ignore
    trace_conditions:
      - 'span.attributes["http.route"] == "/healthz"'
      - 'span.attributes["http.route"] == "/readyz"'
    metric_conditions:
      - 'metric.name == "go_gc_duration_seconds"'
    log_conditions:
      - 'log.severity_number < SEVERITY_NUMBER_WARN'
```

Any matching condition drops the item. Collectors before v0.146 need the nested form (`traces: span: [...]`, `metrics: metric: [...]`, `logs: log_record: [...]`) without the `span.` prefix.

### tail_sampling -- Sample traces after all spans arrive

```yaml
processors:
  tail_sampling:
    decision_wait: 30s        # default 30s; set above your slowest normal trace
    num_traces: 50000
    expected_new_traces_per_sec: 100
    policies:
      - name: errors-policy
        type: status_code
        status_code: {status_codes: [ERROR]}
      - name: slow-policy
        type: latency
        latency: {threshold_ms: 1000}
      - name: rate-limiting
        type: rate_limiting
        rate_limiting: {spans_per_second: 1000}
      - name: probabilistic-policy
        type: probabilistic
        probabilistic: {sampling_percentage: 10}
```

### transform -- Mutate telemetry using OTTL

```yaml
processors:
  transform:
    error_mode: ignore
    trace_statements:
      - set(span.attributes["url.path"], "/redacted") where span.attributes["url.path"] == "/token"
      - truncate_all(span.attributes, 4096)
    log_statements:
      - set(log.severity_text, "WARN") where log.severity_number == SEVERITY_NUMBER_WARN
```

### k8s_attributes -- Enrich with Kubernetes metadata

```yaml
processors:
  k8s_attributes:
    auth_type: serviceAccount
    passthrough: false
    extract:
      metadata:
        - k8s.namespace.name
        - k8s.deployment.name
        - k8s.pod.name
        - k8s.node.name
      labels:
        - tag_name: app
          key: app
          from: pod
    pod_association:
      - sources:
          - from: resource_attribute
            name: k8s.pod.ip
      - sources:
          - from: connection
```

## Exporters

### otlp_grpc -- OTLP/gRPC to downstream Collector or backend

```yaml
exporters:
  otlp_grpc:
    endpoint: otelcol-gateway:4317
    tls:
      insecure: false
      ca_file: /certs/ca.crt
    retry_on_failure:
      enabled: true
      initial_interval: 5s
      max_interval: 30s
    sending_queue:
      enabled: true
      num_consumers: 10
      sizer: items
      queue_size: 100000
      batch: {}                 # default batch settings: 8192 items or 200 ms
```

### otlp_http -- OTLP/HTTP to backend

```yaml
exporters:
  otlp_http:
    endpoint: https://backend.example.com   # base URL; /v1/traces, /v1/metrics, /v1/logs are appended
    headers:
      api-key: ${env:BACKEND_API_KEY}
```

### prometheus -- Expose as Prometheus scrape endpoint

```yaml
exporters:
  prometheus:
    endpoint: 0.0.0.0:9464
    namespace: otel
    send_timestamps: true
    metric_expiration: 180m
    enable_open_metrics: true
```

### prometheus_remote_write -- Push to Prometheus/Mimir/Cortex

```yaml
exporters:
  prometheus_remote_write:
    http:
      endpoint: http://mimir:9009/api/v1/push
      tls: { insecure: true }
    resource_constant_labels:
      included: ["service.*", "k8s.namespace.name", "deployment.environment.name"]
```

Name the resource attributes you need. `included: ["*"]` copies every attribute onto every series and multiplies cardinality. The exporter drops non-cumulative (delta) sums and histograms.

### elasticsearch -- Logs, metrics, and traces to Elasticsearch

```yaml
extensions:
  basicauth/es:
    client_auth:
      username: otel_writer
      password: ${env:ES_PASSWORD}

exporters:
  elasticsearch:
    endpoint: https://elasticsearch:9200
    auth:
      authenticator: basicauth/es   # or set api_key directly
```

Leave `logs_index`, `metrics_index`, and `traces_index` empty so data is routed to data streams. The default mapping mode is `otel`, which needs Elasticsearch 8.12 or later and works best from 8.16. Add the extension to `service.extensions`.

### Loki -- Use otlp_http

```yaml
exporters:
  otlp_http/loki:
    endpoint: http://loki:3100/otlp
```

The dedicated `loki` exporter no longer exists in contrib. Loki 3.x stores a default set of resource attributes such as `service.name` as index labels and the rest as structured metadata.

### debug -- Print to stdout (development)

```yaml
exporters:
  debug:
    verbosity: detailed
    sampling_initial: 5
    sampling_thereafter: 200
```

## Pipeline Examples

These show the `service` section only. Batching is set on each exporter with `sending_queue.batch`, so no pipeline lists a `batch` processor.

### Example 1: Basic All-in-One

```yaml
service:
  pipelines:
    traces:
      receivers: [otlp]
      processors: [memory_limiter]
      exporters: [otlp_grpc]
    metrics:
      receivers: [otlp, prometheus]
      processors: [memory_limiter]
      exporters: [prometheus]
    logs:
      receivers: [otlp, file_log]
      processors: [memory_limiter]
      exporters: [otlp_http/loki]
```

### Example 2: Kubernetes Full-Stack

```yaml
service:
  pipelines:
    traces:
      receivers: [otlp]
      processors: [memory_limiter, k8s_attributes, resource]
      exporters: [otlp_grpc/tempo]
    metrics:
      receivers: [otlp, host_metrics, k8s_cluster, prometheus]
      processors: [memory_limiter, k8s_attributes, resource]
      exporters: [prometheus_remote_write]
    logs:
      receivers: [otlp, file_log, journald]
      processors: [memory_limiter, k8s_attributes, resource, attributes]
      exporters: [otlp_http/loki]
```

### Example 3: Tail Sampling with Fan-Out

```yaml
service:
  pipelines:
    traces/ingest:
      receivers: [otlp]
      processors: [memory_limiter, tail_sampling]
      exporters: [otlp_grpc/tempo, datadog]
    metrics:
      receivers: [otlp]
      processors: [memory_limiter, filter]
      exporters: [prometheus_remote_write]
```

### Example 4: Gateway with Load Balancing

```yaml
exporters:
  load_balancing:
    protocol:
      otlp:
        tls:
          insecure: true
    resolver:
      dns:
        hostname: otelcol-sampler
        port: 4317
        interval: 5s
service:
  pipelines:
    traces:
      receivers: [otlp]
      processors: [memory_limiter]
      exporters: [load_balancing]
```

### Example 5: Span Metrics Connector (RED Metrics from Traces)

```yaml
connectors:
  span_metrics:
    histogram:
      explicit:
        buckets: [2ms, 4ms, 6ms, 8ms, 10ms, 50ms, 100ms, 200ms, 400ms, 800ms, 1s, 2s, 5s, 10s]
    dimensions:
      - name: http.request.method
      - name: http.response.status_code
    exemplars:
      enabled: true

service:
  pipelines:
    traces:
      receivers: [otlp]
      processors: [memory_limiter]
      exporters: [span_metrics, otlp_grpc/tempo]
    metrics:
      receivers: [span_metrics]
      processors: [memory_limiter]
      exporters: [prometheus_remote_write]
```

The connector emits `traces.span.metrics.calls` and `traces.span.metrics.duration`, which become `traces_span_metrics_calls_total` and `traces_span_metrics_duration_*` in Prometheus. Tempo's own metrics generator uses `traces_spanmetrics_*`, so match the name to the source. Generate span metrics **before** tail sampling, or the rates undercount.
