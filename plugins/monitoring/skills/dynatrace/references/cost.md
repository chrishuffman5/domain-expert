# Dynatrace Cost Reference

Prices checked (this file, unless noted) 2026-12-24: https://www.dynatrace.com/pricing/rate-card/

> Platform Subscription (DPS) rates, classic Host Units and DDUs, log pricing, optimization strategies, and commitments.

---

## First Question: Which License Model?

| Model | Who has it | Unit |
|-------|-----------|------|
| **Dynatrace Platform Subscription (DPS)** | All new contracts | Annual dollar commitment, drawn down by usage at rate-card prices |
| **Classic licensing** | Older contracts not yet migrated | Host Units (HU), Davis Data Units (DDU), DEM units |

The two models size hosts differently, so never mix their arithmetic. Check Account Management > Subscription before you estimate anything.

---

## DPS Rates

US list prices from the public rate card, checked 2026-12-25 at https://www.dynatrace.com/pricing/rate-card/. Contract prices can be lower.

| Capability | Unit | List price |
|-----------|------|-----------|
| Full-Stack Monitoring | Memory-GiB-hour | $0.01 |
| Infrastructure Monitoring | Host-hour | $0.04 |
| Foundation & Discovery | Host-hour | $0.01 |
| Runtime Vulnerability Analytics | Memory-GiB-hour | $0.00225 |
| Runtime Application Protection | Memory-GiB-hour | $0.00225 |
| Metrics (beyond those included with hosts) | 100,000 data points | $0.15 |
| Logs, ingest and process | GiB | $0.20 |
| Logs, retain (usage-based queries) | GiB-day | $0.0007 |
| Logs, query (usage-based queries) | GiB scanned | $0.0035 |
| Logs, retain with included queries | GiB-day | $0.02 |
| Real User Monitoring | Session | $0.00225 |

**Key implications:**
- Full-Stack cost follows **memory**. Infrastructure Monitoring is a flat price per host, so it is the cheaper mode for any host above 4 GiB, and the gap grows with RAM. A 64 GiB host costs about $467 a month in Full-Stack and about $29 in Infrastructure mode (730 hours).
- Log cost has three parts: ingest, retention, and query. A dashboard that rescans large log buckets every minute can cost more than ingest. "Retain with included queries" removes that risk for heavily queried buckets.

---

## Classic Licensing

### Host Unit Sizing

| Host RAM | Full-Stack HU | Infrastructure HU |
|----------|---------------|-------------------|
| 1.6 GiB | 0.10 | 0.03 |
| 4 GiB | 0.25 | 0.075 |
| 8 GiB | 0.5 | 0.15 |
| 16 GiB | 1 | 0.3 |
| 32 GiB | 2 | 0.6 |
| 48 GiB | 3 | 0.9 |
| 64 GiB | 4 | 1.0 (cap) |
| 80 GiB | 5 | 1.0 |
| 96 GiB | 6 | 1.0 |
| 112 GiB | 7 | 1.0 |
| Each further 16 GiB | +1 | 1.0 |

RAM is rounded up to the next tier. A 64 GiB database server uses 4 HU in Full-Stack mode and 1 HU in Infrastructure mode.

### Davis Data Units (DDU)

DDUs cover custom metrics, metrics ingested by API or extensions, custom events, and some log and trace ingestion. For metrics, 1 DDU covers 1,000 data points. One time series reported every minute is 525,600 data points a year, or about 526 DDUs.

---

## Cost Optimization Strategies

### 1. Use the Cheapest Mode That Answers the Question

- **Full-Stack**: hosts that run application code you need to trace
- **Infrastructure**: database hosts, jump boxes, build servers, load balancers
- **Foundation & Discovery** (DPS): inventory and basic health only

**Kubernetes:** choose the mode in the DynaKube resource. Use `cloudNativeFullStack` for full-stack, `applicationMonitoring` for application traces without host agents, and `hostMonitoring` for infrastructure only. `classicFullStack` is deprecated, so move existing clusters to `cloudNativeFullStack`.

### 2. Control Log Ingestion

- Ingest only relevant files, using log ingest rules on OneAgent
- Drop DEBUG and health-check lines before ingest, or in OpenPipeline
- Extract a metric from a high-volume log in OpenPipeline instead of keeping every line

### 3. Set Retention per Bucket

Default log retention is 35 days. Route high-volume, low-value logs to a short-retention Grail bucket, and audit logs to a long one. Queries that name the bucket also scan less data.

### 4. Audit Metric Consumption

Review usage in Account Management (DPS), or the DDU consumption views (classic). Turn off extensions and custom metrics that no dashboard or alert uses, and drop high-cardinality dimensions.

### 5. Write Cheaper DQL

Filter on bucket and time range first, then on indexed fields. Scheduled queries and auto-refreshing dashboards are the usual cause of surprise query cost.

### 6. Do Not Expect Segments to Save Money

Segments (and classic management zones) limit what people see. They do not reduce agent or ingest scope.

### 7. Commitment

A DPS commitment is one annual amount that any capability can draw from. Forecast:
- GiB-hours of monitored memory, including autoscaling peaks
- Log volume, retention days, and query volume
- RUM sessions and synthetic executions

Commit to the stable baseline. Over-committing wastes the unused balance, and usage beyond the commitment is billed as on-demand. Ask for the on-demand rate in the contract.

---

## Cost Estimation

### Example: 50-Host Environment (DPS list prices, 730 hours a month)

```
Application servers (20 hosts, 16 GiB), Full-Stack:
  20 x 16 x 730 x $0.01  = $2,336
Kubernetes nodes (15 hosts, 32 GiB), Full-Stack:
  15 x 32 x 730 x $0.01  = $3,504
Database servers (5 hosts, 64 GiB), Infrastructure:
  5 x 730 x $0.04        = $146
Utility hosts (10 hosts, 8 GiB), Infrastructure:
  10 x 730 x $0.04       = $292
Logs, 200 GiB a month ingested, 35 days retained:
  200 x $0.20 + 200 x 35 x $0.0007 = $45   (plus $0.0035 per GiB scanned)
RUM, 100,000 sessions:
  100,000 x $0.00225     = $225
                           ------
Total                      about $6,550 a month, before synthetics and queries
```

The same estate under classic licensing: 20 x 1 + 15 x 2 = **50 Full-Stack HU**, and 5 x 1.0 + 10 x 0.15 = **6.5 Infrastructure HU**.

---

## Common Cost Surprises

**1. Large-RAM hosts in Full-Stack mode**
A 128 GiB host costs about $934 a month in Full-Stack under DPS (8 HU under classic). Check whether big database and data nodes need tracing at all.

**2. Uncontrolled log ingestion**
Broad log ingest rules send debug and access logs to Grail. Review the rules for each host group.

**3. High-cardinality custom metrics**
Extensions and API-ingested metrics with many dimensions multiply data points.

**4. Kubernetes node scaling**
Autoscaling raises monitored memory, and Full-Stack cost with it. Set budget alerts in Account Management.

**5. Query-heavy dashboards**
Under usage-based log queries, each refresh is billed by GiB scanned.

## Sources

- https://www.dynatrace.com/pricing/rate-card/ (fetched 2026-12-25)
- https://docs.dynatrace.com/docs/license/classic-licensing/application-and-infrastructure-monitoring (fetched 2026-12-25)
- https://docs.dynatrace.com/docs/license/monitoring-consumption-classic (fetched 2026-12-25)
