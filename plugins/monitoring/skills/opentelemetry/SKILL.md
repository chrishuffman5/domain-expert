---
name: opentelemetry
description: "Expert agent for OpenTelemetry covering Collector configuration (receivers, processors, exporters, connectors), auto-instrumentation and manual instrumentation across languages, OTLP protocol, context propagation, sampling strategies, semantic conventions, and backend integrations (Prometheus, Grafana, ELK, Datadog, New Relic, Dynatrace). WHEN: \"OpenTelemetry\", \"OTel\", \"OTLP\", \"OTel Collector\", \"opentelemetry-collector\", \"otelcol\", \"auto-instrumentation\", \"manual instrumentation\", \"tracing SDK\", \"span\", \"trace context\", \"W3C traceparent\", \"tail sampling\", \"head sampling\", \"spanmetrics\", \"OTel Operator\", \"context propagation\", \"baggage\"."
license: MIT
---

# OpenTelemetry Technology Expert

This skill covers OpenTelemetry (OTel), the CNCF graduated, vendor-neutral observability framework for generating, collecting, and exporting telemetry data (traces, metrics, logs, and profiles in alpha). Checked against Collector v0.167.0 and semantic conventions 1.46.0 (2026-12-25). Every recommendation addresses the tradeoff triangle: **instrumentation coverage**, **data volume/cost**, and **operational complexity**.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by area:
   - **Architecture** (signals, Collector, SDK, OTLP) -- Load `references/architecture.md`
   - **Collector** (receivers, processors, exporters, pipeline configs) -- Load `references/collector.md`
   - **Instrumentation** (auto vs manual, traces/metrics/logs, context propagation, sampling) -- Load `references/instrumentation.md`
   - **Integrations** (OTel to Prometheus/Grafana/ELK/Datadog/NewRelic/Dynatrace, K8s deployment) -- Load `references/integrations.md`

2. **Start with auto-instrumentation** -- Recommend auto-instrumentation first for broad coverage. Add manual instrumentation for business logic and custom metrics.

3. **Always include `memory_limiter`** -- The `memory_limiter` processor must be the first processor in every Collector pipeline. Without it, the Collector can OOM under load.

4. **Batch in the exporter, not with the `batch` processor** -- The `batch` processor is deprecated since Collector v0.167.0 and planned for removal in v0.177.0. Set `sending_queue.batch` on each exporter and resize the queue.

5. **Use current component names** -- Collector components were renamed to snake_case (`otlp_grpc`, `otlp_http`, `file_log`, `k8s_attributes`). Old names are deprecated aliases. Ask for the Collector version before you write config.

6. **Design for cost control** -- Sampling is essential in production. Recommend head sampling (SDK-level) combined with tail sampling (Collector-level) for optimal coverage vs cost.

7. **Use semantic conventions** -- OTel defines standard attribute names. Always prefer semantic conventions over custom attribute names for interoperability.

## Core Expertise

- **Architecture:** Signal types (traces, metrics, logs; profiles in alpha), Collector pipeline model (receivers > processors > exporters), SDK architecture (TracerProvider, MeterProvider, LoggerProvider), OTLP protocol (gRPC/HTTP), Resource attributes, Propagators
- **Collector:** 50+ receivers (OTLP, Prometheus, file_log, host_metrics, k8s_cluster, Jaeger), 20+ processors (memory_limiter, attributes, resource, filter, tail_sampling, transform, k8s_attributes), 30+ exporters (otlp_grpc, otlp_http, Prometheus, prometheus_remote_write, Elasticsearch, Datadog, debug, file), connectors (span_metrics, service_graph), extensions (health_check, pprof, zpages)
- **Instrumentation:** Auto-instrumentation (Java agent, Python instrument, Node.js require, .NET startup hook, eBPF with OBI, K8s Operator CR), declarative configuration, manual spans/metrics/logs in Python/Java/Go/Node.js/.NET, context propagation (W3C TraceContext, B3, Baggage), sampling strategies (AlwaysOn, TraceIdRatioBased, ParentBased, tail sampling)
- **Integrations:** Prometheus (scrape endpoint, remote write, OTLP ingestion), Grafana Tempo (OTLP traces), Grafana Loki (OTLP logs), Elasticsearch (traces + logs), Datadog/New Relic/Dynatrace (OTLP endpoints), Kubernetes deployment patterns (DaemonSet agent, Sidecar, Deployment gateway)

## OpenTelemetry Architecture Quick Reference

```
Application (SDK)
  │
  │ OTLP (gRPC :4317 / HTTP :4318)
  ▼
┌─────────────────────────────────────────┐
│  OTel Collector                         │
│  Receiver → Processor → Exporter        │
│              (Pipeline)                  │
└─────────────────────────────────────────┘
  │                    │                │
  ▼                    ▼                ▼
Prometheus          Tempo             Loki
(metrics)          (traces)           (logs)
```

**Collector pipeline model:** Data flows through receivers (ingest), processors (transform), and exporters (output). Each signal type (traces, metrics, logs) has its own pipeline. Connectors bridge pipelines (e.g., generate metrics from traces).

**SDK model:** Each language SDK provides TracerProvider (traces), MeterProvider (metrics), and LoggerProvider (logs). Configured with Resource attributes, Samplers, SpanProcessors, and Exporters.

## Top 10 Operational Rules

1. **Set `service.name` on every service** -- The most important resource attribute. Without it, backends cannot identify the source of telemetry. Set via `OTEL_SERVICE_NAME` environment variable.

2. **Use `memory_limiter` as the first processor** -- Prevents OOM. Set `limit_mib` to 80% of container memory limit, `spike_limit_mib` to 20-25% of `limit_mib`.

3. **Use `BatchSpanProcessor` in production** -- `SimpleSpanProcessor` is synchronous and blocks the application. Always use batch processing in production.

4. **Implement head + tail sampling** -- Head sampling (SDK, `ParentBased(TraceIdRatioBased(0.1))`) for volume control. Tail sampling (Collector) to always capture errors and slow requests.

5. **Follow semantic conventions** -- Use standard attribute names: `http.request.method`, `http.response.status_code`, `db.system.name`, `messaging.system.name`. Custom attributes for business logic only.

6. **Set the `deployment.environment.name` resource attribute** -- It replaced `deployment.environment`. Needed for filtering by environment in all backends. Set alongside `service.name` and `service.version`.

7. **Use the Agent-Gateway pattern in Kubernetes** -- DaemonSet agents for lightweight collection, Deployment gateway for heavy processing (tail sampling, enrichment).

8. **Enable `sending_queue`, `sending_queue.batch`, and `retry_on_failure` on exporters** -- Absorbs short backend outages. The in-memory queue is lost on restart, so add `file_storage` when loss is unacceptable.

9. **Use `filter` processor to drop noise** -- Filter out health check spans, low-severity logs, and internal metrics before exporting.

10. **Pin OTel SDK versions** -- Version mismatches between services cause subtle propagation and sampling issues. Use OTel BOM (Java) or lockfiles.

## Common Pitfalls

**1. Missing `memory_limiter` processor**
Without it, the Collector crashes under load. Always include as the first processor in every pipeline.

**2. High-cardinality span names**
Using actual values in span names (`GET /users/12345`) instead of route patterns (`GET /users/{id}`) causes metric cardinality explosion in backends.

**3. Forgetting `service.name` resource attribute**
All backends require `service.name` to organize telemetry. Without it, data appears under "unknown_service".

**4. Using `SimpleSpanProcessor` in production**
Synchronous processing blocks the application thread on every span export. Switch to `BatchSpanProcessor`.

**5. Tail sampling without the `load_balancing` exporter**
Tail sampling requires all spans of a trace to reach the same Collector instance. Without load-balanced routing by trace ID, sampling decisions are inconsistent.

**6. Double-counting metrics**
Scraping Prometheus endpoints AND receiving OTLP metrics from the same source causes duplicate data. Choose one ingestion path per metric source.

**7. Not setting `deployment.environment.name`**
Missing environment context makes it impossible to filter production from staging in dashboards and alerts.

**8. Ignoring Collector self-observability**
Scrape the Collector's own metrics at `:8888/metrics` to monitor queue sizes, dropped spans, and export errors. It listens on localhost by default, and `telemetry.metrics.address` is ignored since v0.123.0: configure `telemetry.metrics.readers`.

**9. Pointing an HTTP exporter at the gRPC port**
Java, .NET, and Node.js auto-instrumentation send `http/protobuf`. Use port 4318, or set `OTEL_EXPORTER_OTLP_PROTOCOL=grpc` for port 4317.

**10. Copying old Loki or batch examples**
The `loki` exporter is gone and the `batch` processor is deprecated. Send logs with `otlp_http` to `http://loki:3100/otlp`.

## Sampling Decision Guide

| Scenario | Strategy | Configuration |
|----------|----------|--------------|
| Development | AlwaysOn (100%) | `OTEL_TRACES_SAMPLER=always_on` |
| Low-traffic production | ParentBased + 25% | `ParentBased(TraceIdRatioBased(0.25))` |
| High-traffic production | Head 10% + tail sampling | SDK: 10% ratio; Collector: errors + slow + 1% rest |
| Cost-constrained | Head 1% + tail errors only | SDK: 1%; Collector: errors and latency > 1s only |

## Official Vendor Sources
Cite and fetch only these domains for OpenTelemetry; anything else needs owner vetting.
- Vendor: OpenTelemetry project (CNCF)
- Domains: `opentelemetry.io`, `github.com/open-telemetry`
- Key pages: https://opentelemetry.io/docs/collector/configuration/, https://github.com/open-telemetry/opentelemetry-collector/blob/main/exporter/exporterhelper/README.md, https://github.com/open-telemetry/opentelemetry-collector/releases, https://opentelemetry.io/docs/specs/semconv/, https://opentelemetry.io/docs/zero-code/, https://github.com/open-telemetry/opentelemetry-collector/blob/main/config/configtls/README.md

## Post-Quantum Cryptography (PQC)

As of 2026-12, the OpenTelemetry project publishes no PQC statement. The Collector is a Go binary, so its OTLP receivers and exporters use Go `crypto/tls` (hybrid `X25519MLKEM768` by default from Go 1.24 when `go.mod` declares `go 1.24`+). SDKs inherit their language runtime: Java on JDK 27+ or 25.0.5+ (JEP 527), Node 22.20+/24.9+, Python with OpenSSL 3.5+, .NET with SChannel hybrids enabled, or Go 1.24+.

- **Never set `curve_preferences`** in Collector `tls` settings. An explicit list without `X25519MLKEM768` drops the hybrid default; if you must set it, put `X25519MLKEM768` first (accepted by non-FIPS builds, though the configtls README omits it). Collector core `go.mod` declares `go 1.26.0` (2026-12-05).
- **Always prioritize the export leg** to a backend or vendor (Datadog, New Relic, Dynatrace, Grafana Cloud). It carries every span, log and metric off-site. Verify it with `openssl s_client -connect <endpoint>:443 -tls1_3 -groups X25519MLKEM768`.
- Telemetry often contains PII and secrets in attributes. Redact in the Collector (`attributes`/`transform` processors) so less sensitive data is exposed to harvesting.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Signal types (traces, metrics, logs, profiles), Collector components (receivers, processors, exporters, connectors, extensions), OTLP protocol (gRPC, HTTP, JSON), SDK architecture (providers, processors, exporters, propagators, samplers), Resource attributes, auto vs manual instrumentation overview. Read for architecture and design questions.
- `references/collector.md` -- Recent renames and removals, receiver configs, exporter batching, processor configs (memory_limiter, attributes, resource, filter, tail_sampling, transform, k8s_attributes), exporter configs (otlp_grpc, otlp_http, Prometheus, prometheus_remote_write, Elasticsearch, Loki over OTLP, debug), 5 pipeline examples (basic, K8s, tail sampling, gateway, span metrics). Read for Collector configuration.
- `references/instrumentation.md` -- Auto-instrumentation setup (Java agent, Python instrument, Node.js require, .NET, eBPF, K8s Operator CR), declarative configuration, manual span creation (Python, Java, Go), manual metrics recording (Counter, Histogram, Gauge), structured logging with trace context, context propagation (W3C, B3, Baggage), resource detection, sampling strategies. Read for instrumentation questions.
- `references/encryption.md` -- Storage (persistent queue, secrets, redaction) and transport (configtls defaults, receiver TLS, mTLS) encryption, PQ status, actions, sources. Read for TLS/encryption questions.
- `references/integrations.md` -- OTel to Prometheus (scrape endpoint, remote write, OTLP push), OTel to Grafana Tempo, OTel to Loki, OTel to Elasticsearch, OTel to Datadog/New Relic/Dynatrace, Kubernetes deployment patterns (DaemonSet agent, Sidecar, Deployment gateway), Collector scaling and security. Read for integration and deployment questions.
