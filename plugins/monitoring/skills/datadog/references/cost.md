# Datadog Cost Reference

Prices checked (this file, unless noted) 2026-12-26: https://www.datadoghq.com/pricing/list/

> Pricing model, custom metric cardinality, log cost optimization, APM sampling, estimated usage metrics, and common cost traps.

---

## Pricing Model

Datadog uses per-unit pricing. Main billing dimensions, with US list prices for annual commitments checked 2026-12-25:

| Product | Billing Unit | List price |
|---------|-------------|-----------|
| Infrastructure Pro / Enterprise | Per host per month, high-watermark | $15 / $23 |
| APM | Per APM host per month | $31 |
| Logs, ingestion | Per GB ingested | $0.10 |
| Logs, indexing | Per million events, by retention | $1.06 (3 d), $1.27 (7 d), $1.70 (15 d), $2.50 (30 d) |
| Flex Logs | Stored events plus compute | See the price list |
| Custom Metrics | Per 100 above the allotment | See the price list |
| Log rehydration | Per GB scanned plus indexed events | See the price list |
| Synthetics, API | Per 10,000 test runs | $5 |
| Synthetics, browser | Per 1,000 test runs | $12 |
| RUM | Per 1,000 sessions | See the price list |
| Serverless | Per active function, plus per million traced invocations | $5, plus $10 |
| Continuous Profiler, Database Monitoring, Cloud Network Monitoring, Workload Protection | Per host per month | See the price list |

**High-watermark billing:** Datadog measures host count every hour, drops the top 1% of hours, and bills the highest remaining hour. A spike that lasts more than about 7 hours in a month sets the bill.

**Allotments:** Each Pro host includes 100 custom metrics and each Enterprise host 200, pooled across the account. Each APM host includes 150 GB of ingested spans and 1 million indexed spans, but **no** custom metrics. Extra spans cost about $0.10 per GB ingested.

Some accounts are moving to pricing by metric name instead of by time series. Check the contract before you model custom metric cost.

---

## Custom Metric Cardinality

Custom metrics are counted by unique (metric_name + tag combination). High-cardinality tags multiply metric count dramatically.

**Cardinality explosion example:**
```
Metric: api.request.count
Tags: env (3) x service (20) x status_code (5) = 300 time series
Adding user_id (100,000 users) = 300,000,000 time series
```

**Best practices:**
- Never tag with unbounded values: user IDs, session IDs, request IDs, raw URLs
- Use distributions when you need accurate percentiles across hosts, not to save money. Each tag combination costs 5 custom metrics, or 10 with percentiles
- A histogram costs 5 per tag combination **per host**, so on large fleets a distribution can still be the cheaper choice
- Audit with `Metrics > Summary`; filter by `is:custom`; sort by distinct tag combinations
- Use **Metric Volumes** report (`Plan & Usage > Metrics`) to identify top contributors

### Metrics without Limits (MwL)

Configure which tags stay queryable. Billing then has two parts: indexed custom metrics, and ingested custom metrics above the allotment (about $0.10 per 100). Tags you exclude cannot be queried for that period, and there is no archive to re-aggregate later, so check dashboards and monitors first. Enable per metric in `Metrics > Summary`.

---

## Log Cost Optimization

Logs are typically the most variable cost. Strategies ordered by impact:

**1. Exclusion filters (highest impact)**
Drop noisy logs before indexing. Target: access logs, health-check pings, DEBUG logs.

**2. Tiered indexes**
Create multiple indexes with different retention:
- 3-day index for INFO (filter: `status:info`)
- 15-day index for ERROR/WARN (filter: `status:(error OR warn)`)

**3. Log-based metrics**
Extract counts/measures from high-volume logs without indexing every event. One log-based metric is far cheaper than millions of indexed log lines.

**4. Archives**
Ship everything to S3/GCS/Azure Blob (cheap storage). Rehydrate only when needed for investigation.

**5. Sampling in exclusion filters**
Keep a representative 5-10% sample rather than dropping all. Useful for access logs where pattern visibility matters.

### Log Volume Monitoring

Enable estimated usage metrics to track ingestion before the bill:
- `datadog.estimated_usage.logs.ingested_bytes` -- Bytes ingested
- `datadog.estimated_usage.logs.ingested_events` -- Events ingested; filter on `datadog_is_excluded:false` to approximate indexed events

Build dashboards with `sum by {service}` breakdowns to attribute log volume to teams.

---

## APM Trace Sampling

### Ingestion Controls

- `DD_TRACE_SAMPLING_RULES='[{"sample_rate":0.1}]'` -- 10% library-level sampling (`DD_TRACE_SAMPLE_RATE` is deprecated)
- **Ingestion Rules** (Agent-side) -- Per-service sampling rates in Datadog UI
- **Retention Filters** -- Control which ingested spans are indexed for 15-day search

The Agent also keeps up to 10 error traces per second (`DD_APM_ERROR_TPS`). It does not keep every error, slow trace, or rare operation.

### APM Cost Math

APM is billed per APM host, plus ingested spans above 150 GB per host and indexed spans above 1 million per host. Sampling lowers the overage, not the host charge.

---

## Infrastructure Host Count

- Billing follows the high-watermark hour, not every host seen during the month
- Long autoscaling peaks and CI fleets raise the watermark; short spikes fall in the ignored 1%
- Use `datadog.estimated_usage.hosts` for forecasting dashboards
- Consider agent-less monitoring (cloud integrations only) for short-lived workloads

---

## Estimated Usage Metrics

| Metric | Description |
|--------|-------------|
| `datadog.estimated_usage.hosts` | Current reporting host count |
| `datadog.estimated_usage.apm_hosts` | Current APM host count |
| `datadog.estimated_usage.logs.ingested_bytes` | Log bytes ingested |
| `datadog.estimated_usage.logs.ingested_events` | Log events ingested |
| `datadog.estimated_usage.metrics.custom` | Current custom metric count |
| `datadog.estimated_usage.synthetics.api_test_runs` | Synthetics API test run count |

Build a **Cost Dashboard** using these metrics with `sum by {service}` or `sum by {env}` breakdowns to attribute spend to teams.

---

## Common Cost Surprises

**1. Container host counting**
Each Kubernetes node is a host. Products stack: Infra + APM + network + security products per node multiplies fast.

**2. Serverless billing**
Two meters: about $5 per active function per month and about $10 per million traced invocations. A function with 500 million traced invocations costs about $5,000 a month in tracing alone. Sample it.

**3. Custom metric explosion from containers**
Container tags (pod name, container ID) create unique time series per container restart.

**4. Log rehydration**
Rehydrating archives billed per GB. Unplanned incident rehydration generates unexpected charges.

**5. Synthetics at high frequency**
Browser test every 1 minute from 5 locations = 7,200 runs/day = 216,000 runs/month, or about $2,600 a month at $12 per 1,000 runs. Retries and extra browsers count too.

**6. RUM session counting**
Single-page app session replays counted per browser session. High-traffic apps accumulate quickly.

**7. Uncommitted metrics from bugs**
DogStatsD metrics emitted by runaway code can spike custom metric counts until deployment rollback.

---

## Cost Governance Practices

- **Usage Attribution** -- Tag costs by `team`, `service`, `env` for chargeback
- **Usage Summary alerts** -- Notify when usage exceeds threshold %
- **Metrics without Limits** -- Reduce indexed tag combinations after checking which tags dashboards use
- **Plan & Usage dashboard** -- Review monthly at `Organization Settings > Plan & Usage`
- **Committed Use contracts** -- Predictable workloads get lower per-unit rates; use on-demand for burst only
