# OpenTelemetry Instrumentation

> Latest releases as of 2026-12-25: Java agent 2.34.0, Java SDK 1.69.1, Python 1.46.2, JavaScript 3.2.0, Go 1.48.0, .NET 1.22.0, .NET auto-instrumentation 1.21.0, Operator 0.165.0, OBI (eBPF) 1.0.1.

**Match the port to the protocol.** `4317` is gRPC, `4318` is HTTP. The Java agent, .NET auto-instrumentation, and JavaScript default to `http/protobuf`, so point them at `4318` or set `OTEL_EXPORTER_OTLP_PROTOCOL=grpc`. A mismatch fails with connection or parse errors and no telemetry.

## Auto-Instrumentation

### Java -- OTel Java Agent

```bash
wget https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/latest/download/opentelemetry-javaagent.jar

java -javaagent:opentelemetry-javaagent.jar \
  -Dotel.service.name=my-service \
  -Dotel.exporter.otlp.endpoint=http://otelcol:4318 \
  -Dotel.traces.sampler=parentbased_traceidratio \
  -Dotel.traces.sampler.arg=0.1 \
  -jar myapp.jar
```

Instruments: Spring, Hibernate, JDBC, gRPC, Kafka, AWS SDK, HTTP clients, servlet containers, and 100+ more frameworks automatically.

### Python -- opentelemetry-instrument

```bash
pip install opentelemetry-distro opentelemetry-exporter-otlp
opentelemetry-bootstrap -a install

OTEL_SERVICE_NAME=my-service \
OTEL_EXPORTER_OTLP_PROTOCOL=grpc \
OTEL_EXPORTER_OTLP_ENDPOINT=http://otelcol:4317 \
opentelemetry-instrument python app.py
```

### Node.js -- Auto-instrumentation via require

```bash
npm install @opentelemetry/api @opentelemetry/auto-instrumentations-node

OTEL_SERVICE_NAME=my-service \
OTEL_EXPORTER_OTLP_ENDPOINT=http://otelcol:4318 \
node --require @opentelemetry/auto-instrumentations-node/register app.js
```

JavaScript SDK 3.0 (November 2026) needs Node.js 22.15.0 or later. SDK 2.x stays supported for one year, so keep 2.x on older Node versions. Use a custom `NodeSDK` setup file only when you need to configure instrumentations in code.

### .NET -- Auto-instrumentation

There is no `dotnet tool` for this. Use the installer script from the release:

```bash
curl -sSfLO https://github.com/open-telemetry/opentelemetry-dotnet-instrumentation/releases/download/v1.21.0/otel-dotnet-auto-install.sh
# read the script, then run it
sh ./otel-dotnet-auto-install.sh

. $HOME/.otel-dotnet-auto/instrument.sh
OTEL_SERVICE_NAME=my-service \
OTEL_EXPORTER_OTLP_ENDPOINT=http://otelcol:4318 \
dotnet MyApp.dll
```

The installer verifies release signatures; see the zero-code .NET docs page for the prerequisites. On Windows use the PowerShell module `OpenTelemetry.DotNet.Auto.psm1`.

### eBPF -- OBI (no SDK, no restart)

OpenTelemetry eBPF Instrumentation (OBI) reached 1.0 in 2026. It captures HTTP, gRPC, and database traffic from the kernel on Linux, for any language, including compiled Go and Rust. Use it for services you cannot modify. It cannot see business logic, so add SDK spans where you need them.

### Kubernetes -- OTel Operator Auto-instrumentation CR

```yaml
apiVersion: opentelemetry.io/v1alpha1
kind: Instrumentation
metadata:
  name: my-instrumentation
spec:
  exporter:
    endpoint: http://otelcol-collector:4318   # injected agents default to http/protobuf
  propagators:
    - tracecontext
    - baggage
  sampler:
    type: parentbased_traceidratio
    argument: "0.25"
```

Leave out the per-language `image` fields to use the versions tested with your Operator release. If you override one, pin a tag and never use `:latest`, because a pod restart would then change the agent version. `Instrumentation` is still `v1alpha1`; `OpenTelemetryCollector` is `v1beta1`.

Annotate pods to inject: `instrumentation.opentelemetry.io/inject-java: "true"`.

### Declarative Configuration

The YAML configuration file format is stable since March 2026. Set `OTEL_CONFIG_FILE=/etc/otel/config.yaml` to define samplers, processors, and exporters in one file. C++, Go, Java, JavaScript, and PHP implement it; check the status page for the rest. When the file is set, most other `OTEL_*` variables are ignored unless the file references them.

## Manual Instrumentation -- Creating Spans

**Span events are being phased out.** Since March 2026 the project recommends recording new events and exceptions as log records correlated with the active span. `add_event` and `record_exception` still work, so leave existing code alone and prefer the logs API in new code.

### Python

```python
from opentelemetry import trace
from opentelemetry.trace import StatusCode

tracer = trace.get_tracer("my.library", "1.0.0")

def process_order(order_id: str):
    with tracer.start_as_current_span("process_order") as span:
        span.set_attribute("order.id", order_id)
        span.set_attribute("order.type", "ecommerce")
        
        try:
            result = do_processing(order_id)
            span.set_attribute("order.items_count", result.item_count)
            span.add_event("order.processed", {"processing_time_ms": result.duration_ms})
            return result
        except Exception as e:
            span.record_exception(e)
            span.set_status(StatusCode.ERROR, str(e))
            raise
```

### Java

```java
Tracer tracer = openTelemetry.getTracer("my.library", "1.0.0");

Span span = tracer.spanBuilder("process_order")
    .setAttribute("order.id", orderId)
    .startSpan();

try (Scope scope = span.makeCurrent()) {
    span.addEvent("order.validated");
    span.setAttribute("order.total_usd", totalUsd);
} catch (Exception e) {
    span.recordException(e);
    span.setStatus(StatusCode.ERROR, e.getMessage());
    throw e;
} finally {
    span.end();
}
```

### Go

```go
tracer := otel.Tracer("my.library")

func processOrder(ctx context.Context, orderID string) error {
    ctx, span := tracer.Start(ctx, "process_order",
        trace.WithAttributes(
            attribute.String("order.id", orderID),
        ),
    )
    defer span.End()

    if err := doWork(ctx); err != nil {
        span.RecordError(err)
        span.SetStatus(codes.Error, err.Error())
        return err
    }
    return nil
}
```

## Manual Instrumentation -- Recording Metrics

### Python -- Counter, Histogram, UpDownCounter, Gauge

```python
from opentelemetry import metrics

meter = metrics.get_meter("my.library", "1.0.0")

# Counter
order_counter = meter.create_counter(
    "orders.processed",
    unit="{order}",
    description="Orders processed",
)

# Histogram
request_duration = meter.create_histogram(
    "http.server.request.duration",
    unit="s",
    description="Duration of HTTP requests",
)

# UpDownCounter
active_requests = meter.create_up_down_counter(
    "http.server.active_requests",
    unit="{request}",
    description="Number of active HTTP requests",
)

# Usage
def handle_request(method, route):
    base = {"http.request.method": method, "url.scheme": "https"}
    active_requests.add(1, base)
    start = time.monotonic()
    status = 500
    try:
        response = process(method, route)
        status = response.status_code
        order_counter.add(1, {"order.type": "ecommerce"})
        return response
    finally:
        request_duration.record(time.monotonic() - start, {
            **base,
            "http.route": route,
            "http.response.status_code": status,
        })
        active_requests.add(-1, base)
```

Do not add a separate HTTP request counter: `http.server.request.duration` already carries a count. Auto-instrumentation emits both HTTP metrics above, so record them by hand only when it is off.

### Observable (Async) Gauge

```python
import psutil

def cpu_usage_callback(options):
    yield metrics.Observation(psutil.cpu_percent() / 100)   # ratio 0-1

meter.create_observable_gauge(
    "system.cpu.utilization",
    callbacks=[cpu_usage_callback],
    unit="1",
    description="CPU utilization ratio",
)
```

## Structured Logging with Trace Context

### Python -- Inject trace context into logs

```python
import logging
from opentelemetry import trace

class OTelContextFilter(logging.Filter):
    def filter(self, record):
        span = trace.get_current_span()
        ctx = span.get_span_context()
        if ctx.is_valid:
            record.trace_id = format(ctx.trace_id, '032x')
            record.span_id = format(ctx.span_id, '016x')
            record.trace_flags = ctx.trace_flags
        else:
            record.trace_id = "0" * 32
            record.span_id = "0" * 16
            record.trace_flags = 0
        return True

logging.getLogger().addFilter(OTelContextFilter())
```

## Context Propagation

Context propagation passes trace context across process boundaries via HTTP headers or message metadata.

### W3C TraceContext (Default)

```
traceparent: 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01
             ^  ^                                ^               ^
             |  trace-id (128-bit hex)            span-id (64-bit)  flags
             version
tracestate: vendor1=value1,vendor2=value2
```

### B3 Multi-Header (Zipkin Legacy)

```
X-B3-TraceId: 4bf92f3577b34da6a3ce929d0e0e4736
X-B3-SpanId: 00f067aa0ba902b7
X-B3-Sampled: 1
```

### Baggage (Cross-Service Key-Value)

```
baggage: userId=12345,tenantId=abc,region=us-east-1
```

### Configuring Propagators

```python
from opentelemetry.propagate import set_global_textmap
from opentelemetry.propagators.composite import CompositePropagator
from opentelemetry.trace.propagation.tracecontext import TraceContextTextMapPropagator
from opentelemetry.baggage.propagation import W3CBaggagePropagator

set_global_textmap(CompositePropagator([
    TraceContextTextMapPropagator(),
    W3CBaggagePropagator(),
]))
```

## Sampling Strategies

| Strategy | Where | Pros | Cons |
|----------|-------|------|------|
| `AlwaysOn` | SDK | Full visibility | Cost-prohibitive at scale |
| `TraceIdRatioBased(0.1)` | SDK | Predictable 10% | Misses rare events |
| `ParentBased(TraceIdRatioBased(0.1))` | SDK | Respects parent, 10% roots | Production standard |
| Tail sampling (Collector) | Collector | Captures errors and slow | Requires stateful Collector |

### SDK Configuration

```python
from opentelemetry.sdk.trace.sampling import ParentBased, TraceIdRatioBased

sampler = ParentBased(root=TraceIdRatioBased(0.1))
tracer_provider = TracerProvider(sampler=sampler, resource=resource)
```

**Environment variable configuration:**
```bash
OTEL_TRACES_SAMPLER=parentbased_traceidratio
OTEL_TRACES_SAMPLER_ARG=0.1
```

### Cost Estimation

- Traces: 1M spans/day x 1 KB average = ~1 GB/day before sampling
- At 1% sampling: ~10 MB/day trace storage
- Metrics cardinality: each unique label combination = one time series
