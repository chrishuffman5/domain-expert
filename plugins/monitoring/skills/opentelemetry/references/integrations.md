# OpenTelemetry Integrations

## OTel to Prometheus (Metrics)

### Option A: SDK Exposes Prometheus Endpoint Directly

The application SDK serves a `/metrics` endpoint that Prometheus scrapes:

```python
from opentelemetry.exporter.prometheus import PrometheusExporter
exporter = PrometheusExporter(port=8000)  # serves at :8000/metrics
```

### Option B: Collector Pushes via Prometheus Remote Write

```yaml
exporters:
  prometheus_remote_write:
    http:
      endpoint: http://prometheus:9090/api/v1/write
      tls: { insecure: true }
    resource_constant_labels:
      included: ["service.*", "deployment.environment.name"]   # Resource attrs to copy to labels
```

Prometheus itself accepts this only when started with `--web.enable-remote-write-receiver`.

### Option C: Collector Exposes Scrape Endpoint

```yaml
exporters:
  prometheus:
    endpoint: 0.0.0.0:9464
```

### Option D: OTLP Push to Prometheus 3.x

Prometheus 3.x accepts OTLP metrics directly at `/api/v1/otlp/v1/metrics` when started with `--web.enable-otlp-receiver`. Set `OTEL_EXPORTER_OTLP_METRICS_ENDPOINT=http://prometheus:9090/api/v1/otlp/v1/metrics` and `OTEL_EXPORTER_OTLP_METRICS_PROTOCOL=http/protobuf`. No Collector needed for simple setups.

## OTel to Grafana Tempo (Traces)

```yaml
exporters:
  otlp_grpc/tempo:
    endpoint: tempo:4317
    tls:
      insecure: true
```

Tempo natively accepts OTLP/gRPC and OTLP/HTTP. Exemplars in Prometheus metrics link to Tempo trace IDs, enabling metrics-to-traces correlation in Grafana.

## OTel to Grafana Loki (Logs)

```yaml
exporters:
  otlp_http/loki:
    endpoint: http://loki:3100/otlp
```

The `loki` exporter has been removed from the contrib distribution. Loki accepts OTLP natively and keeps `trace_id` as structured metadata.

In Grafana, configure Loki derived fields to extract trace IDs from log lines and link to Tempo for log-to-trace correlation.

## OTel to Elasticsearch

```yaml
exporters:
  elasticsearch:
    endpoint: https://elasticsearch:9200
    api_key: ${env:ES_API_KEY}
    # leave logs_index / traces_index unset: data goes to data streams
    # default mapping mode is otel
```

- **Kibana APM needs enrichment.** Run the `elasticapm` processor and connector (in Elastic Agent acting as an OTel Collector gateway) before the exporter, or the service inventory and service map stay empty.
- **Elastic Cloud:** send OTLP to the Managed OTLP Endpoint instead.
- **Elasticsearch `/_otlp` endpoint:** OTLP/HTTP only. Metrics are GA from 9.3; logs and traces are in technical preview from 9.5. Send to it from a gateway Collector, not from applications.

## OTel to Datadog

```yaml
exporters:
  datadog:
    api:
      key: ${env:DD_API_KEY}
      site: datadoghq.com
    traces:
      span_name_as_resource_name: true
    metrics:
      histograms:
        mode: distributions
```

## OTel to New Relic

```yaml
exporters:
  otlp_http/newrelic:
    endpoint: https://otlp.nr-data.net
    headers:
      api-key: ${env:NEW_RELIC_LICENSE_KEY}
```

New Relic accepts OTLP natively. Use `https://otlp.eu01.nr-data.net` for EU accounts and `https://otlp.jp.nr-data.net` for Japan. All three signals (traces, metrics, logs) are supported.

## OTel to Dynatrace

```yaml
exporters:
  otlp_http/dynatrace:
    endpoint: https://{your-environment-id}.live.dynatrace.com/api/v2/otlp
    headers:
      Authorization: "Api-Token ${env:DT_API_TOKEN}"
```

Dynatrace takes OTLP over HTTP only, and metrics must use delta temporality: add the `cumulativetodelta` processor or set `OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE=delta`.

## Kubernetes Deployment Patterns

The Operator serves `OpenTelemetryCollector` as `opentelemetry.io/v1beta1`, where `config` is a YAML object. The older `v1alpha1` form with `config: |` as a string is deprecated.

### DaemonSet (Node Agent)

One Collector per node. Ideal for host_metrics, file_log, and journald collection.

```yaml
apiVersion: opentelemetry.io/v1beta1
kind: OpenTelemetryCollector
metadata:
  name: otel-daemonset
spec:
  mode: daemonset
  config:
    receivers:
      otlp:
        protocols:
          grpc:
            endpoint: 0.0.0.0:4317
      host_metrics:
        collection_interval: 30s
        scrapers:
          cpu: {}
          memory: {}
          filesystem: {}
      file_log:
        include: [/var/log/pods/*/*/*.log]
        include_file_path: true
        operators:
          - type: container       # parses containerd, CRI-O and Docker formats
    processors:
      memory_limiter:
        check_interval: 1s
        limit_percentage: 80
        spike_limit_percentage: 25
      k8s_attributes:
        auth_type: serviceAccount
    exporters:
      otlp_grpc:
        endpoint: otel-gateway-collector:4317
        tls:
          insecure: true          # in-cluster example; use TLS across trust boundaries
        sending_queue:
          sizer: items
          queue_size: 100000
          batch: {}
    service:
      pipelines:
        metrics:
          receivers: [otlp, host_metrics]
          processors: [memory_limiter, k8s_attributes]
          exporters: [otlp_grpc]
        logs:
          receivers: [otlp, file_log]
          processors: [memory_limiter, k8s_attributes]
          exporters: [otlp_grpc]
        traces:
          receivers: [otlp]
          processors: [memory_limiter, k8s_attributes]
          exporters: [otlp_grpc]
```

The Operator does not mount host paths for you: add `volumes`, `volumeMounts` for `/var/log/pods`, and the RBAC that `k8s_attributes` needs.

### Sidecar

Collector as sidecar container. Isolates per-pod telemetry.

```yaml
apiVersion: opentelemetry.io/v1beta1
kind: OpenTelemetryCollector
metadata:
  name: otel-sidecar
spec:
  mode: sidecar
  config:
    receivers:
      otlp:
        protocols:
          grpc:
            endpoint: localhost:4317
    processors:
      memory_limiter:
        check_interval: 1s
        limit_percentage: 80
        spike_limit_percentage: 25
    exporters:
      otlp_grpc:
        endpoint: otel-gateway-collector:4317
        tls:
          insecure: true
        sending_queue:
          batch: {}
    service:
      pipelines:
        traces:
          receivers: [otlp]
          processors: [memory_limiter]
          exporters: [otlp_grpc]
```

### Deployment (Gateway)

Centralized Collector fleet. Handles tail sampling, fan-out, and heavy processing. With more than one replica, put a `load_balancing` exporter tier in front so all spans of a trace reach the same replica.

```yaml
apiVersion: opentelemetry.io/v1beta1
kind: OpenTelemetryCollector
metadata:
  name: otel-gateway
spec:
  mode: deployment
  replicas: 3
  config:
    receivers:
      otlp:
        protocols:
          grpc:
            endpoint: 0.0.0.0:4317
    processors:
      memory_limiter:
        check_interval: 1s
        limit_mib: 1500
        spike_limit_mib: 300
      tail_sampling:
        decision_wait: 30s
        policies:               # a trace is kept when any policy matches
          - name: errors
            type: status_code
            status_code: {status_codes: [ERROR]}
          - name: slow
            type: latency
            latency: {threshold_ms: 500}
          - name: sample-rest
            type: probabilistic
            probabilistic: {sampling_percentage: 5}
    exporters:
      otlp_grpc/tempo:
        endpoint: tempo:4317
        tls:
          insecure: true
        sending_queue:
          sizer: items
          queue_size: 100000
          batch: {}
    service:
      pipelines:
        traces:
          receivers: [otlp]
          processors: [memory_limiter, tail_sampling]
          exporters: [otlp_grpc/tempo]
```

## Collector Scaling

### Agent-Gateway Pattern

- **Agents (DaemonSet)** -- Lightweight; forward to gateway; minimal processing
- **Gateway (Deployment)** -- Heavy processing (tail sampling, enrichment); scales horizontally

### Memory Management

- Always include `memory_limiter` as the FIRST processor in every pipeline
- Set `limit_mib` to 80% of container memory limit
- Set `spike_limit_mib` to 20-25% of `limit_mib`

### Queue and Retry

- Enable `sending_queue` on exporters for resilience against backend outages, and set `sending_queue.batch` there (the `batch` processor is deprecated)
- Add a `file_storage` extension and `sending_queue.storage` when queued data must survive a restart
- Set `retry_on_failure` with exponential backoff

### Collector Self-Observability

```yaml
service:
  telemetry:
    logs:
      level: warn          # info in dev, warn in prod
    metrics:
      readers:                 # `address` is ignored since v0.123.0
        - pull:
            exporter:
              prometheus:
                host: '0.0.0.0'  # default 127.0.0.1
                port: 8888
```

Scrape `http://otelcol:8888/metrics` for: queue size, dropped spans, export errors.

## Security Considerations

- Use TLS for all OTLP connections in production (`tls.insecure: false`)
- Authenticate with API keys via environment variables, not hardcoded in config
- Use the `filter` processor to remove sensitive data (PII, secrets) before exporting
- Hash PII attributes with the `attributes` processor `hash` action
- Apply RBAC to Kubernetes service accounts used by Collector for pod/node metadata
- Rotate API keys and use secret management (Vault, AWS Secrets Manager)

## Semantic Conventions Quick Reference

### HTTP

```
http.request.method    -> GET, POST, etc.
http.response.status_code -> 200, 404, etc.
http.route             -> /users/{id}
url.full               -> https://example.com/users/123
server.address         -> example.com
```

### Database

```
db.system.name         -> postgresql, mysql, redis, mongodb
db.namespace           -> my_database
db.operation.name      -> SELECT, INSERT
db.query.text          -> SELECT * FROM users WHERE id = ?
```

These replaced `db.system`, `db.name`, `db.operation`, and `db.statement`. Older SDKs still send the old names. For HTTP, instrumentations can emit both sets during a migration with `OTEL_SEMCONV_STABILITY_OPT_IN=http/dup`; check each library for a database equivalent.

### Messaging

```
messaging.system.name  -> kafka, rabbitmq, aws_sqs   (messaging.system before semconv 1.46)
messaging.destination.name -> my-topic
messaging.operation.name -> client-specific name, e.g. send, ack
messaging.operation.type -> send, receive, process
```

Messaging conventions are still in development, so expect more renames.

### Resource Attributes

Set on every service (`service.name` is the only one the conventions require):
- `service.name` -- Unique service identifier
- `service.version` -- Semantic version
- `deployment.environment.name` -- production, staging, development (formerly `deployment.environment`)

Recommended: `service.namespace`, `host.name`, `k8s.pod.name`, `cloud.provider`, `cloud.region`.
