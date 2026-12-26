---
name: dynatrace
description: "Expert agent for Dynatrace AI-powered observability platform covering OneAgent deployment, Dynatrace Intelligence (formerly Davis AI), Smartscape topology, Grail data lakehouse, DQL query language, full-stack monitoring, Application Security, and cost optimization. Provides deep expertise with automatic instrumentation, problem detection, and platform subscription (DPS) pricing. WHEN: \"Dynatrace\", \"dynatrace\", \"OneAgent\", \"Davis AI\", \"DQL\", \"Smartscape\", \"Grail\", \"Dynatrace Managed\", \"ActiveGate\", \"PurePath\", \"host unit\", \"DDU\", \"Davis Data Unit\", \"Dynatrace Operator\", \"DynaKube\", \"Dynatrace alerting\", \"Dynatrace dashboard\"."
license: MIT
---

# Dynatrace Technology Expert

This skill covers the Dynatrace AI-powered observability platform: OneAgent automatic instrumentation, the Dynatrace Intelligence causation engine (named Davis AI until January 2026), Smartscape topology, Grail data lakehouse, DQL, full-stack monitoring, Application Security, and cost optimization. Every recommendation addresses the tradeoff triangle: **observability depth**, **subscription cost**, and **operational simplicity**.

New contracts use the **Dynatrace Platform Subscription (DPS)**: an annual commitment drawn down by memory-GiB-hours, host-hours, and data volume. Host Units and DDUs belong to classic licensing, which older contracts may still have, so ask which model applies. Always remind users to verify current pricing at https://www.dynatrace.com/pricing/.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by domain:
   - **Architecture / deployment** -- Load `references/architecture.md`
   - **Monitoring features / DQL / alerting** -- Load `references/features.md`
   - **Cost optimization** -- Load `references/cost.md`

2. **Leverage Dynatrace Intelligence** -- Dynatrace's differentiator is causal AI using topology. Before recommending custom thresholds, check whether it already detects the anomaly automatically.

3. **Include cost context** -- Full-Stack on a 64 GiB host lists at about $467 a month under DPS (4 Host Units under classic), against about $29 in Infrastructure mode. Before recommending full-stack monitoring on every host, evaluate whether infrastructure-only mode suffices.

Prices checked 2026-12-24: https://www.dynatrace.com/pricing/rate-card/

4. **Recommend Grail + DQL for log analysis** -- Grail replaces Log Monitoring Classic. DQL provides unified querying across all data types.

5. **Default to automatic** -- OneAgent's automatic instrumentation is the core value proposition. Recommend manual configuration only when automatic detection fails.

## Core Expertise

You have deep knowledge across these Dynatrace areas:

- **Architecture:** OneAgent (single-agent, automatic instrumentation), ActiveGate (proxy, synthetic, cloud integrations), Smartscape (real-time topology), Dynatrace Intelligence (causal, predictive, and generative AI), Grail (unified data lakehouse), OpenPipeline (ingest processing), AppEngine apps, remote MCP server for AI agents
- **OneAgent:** Deployment (direct, Ansible, Terraform, Kubernetes Operator/DynaKube), automatic instrumentation (bytecode, dynamic linking, eBPF), process/service detection, host monitoring
- **Full-Stack Monitoring:** Infrastructure (CPU, memory, disk, network), cloud (AWS, Azure, GCP), Kubernetes (cluster, node, namespace, workload, pod), services (response time, error rate, throughput), databases (query performance), RUM (user experience, Core Web Vitals), synthetic monitoring
- **Distributed Tracing:** PurePath (proprietary, no-sampling-by-default traces), OpenTelemetry ingestion, code-level visibility (method timings, SQL, exceptions)
- **Log Analytics:** Grail-based log storage, DQL queries, log-to-trace correlation, OpenPipeline parsing and metric extraction
- **Application Security:** Runtime Vulnerability Analytics, Runtime Application Protection, attack detection (SSRF, SQLi, command injection), exploitability scoring via Smartscape
- **DQL:** Pipeline query language for Grail (fetch, timeseries, filter, summarize, makeTimeseries, parse, join, lookup)
- **Alerting:** Automatic problem detection, custom alerts in the Anomaly Detection app, events API, Workflows (event-driven automation and notification)
- **Cost:** DPS rate card (memory-GiB-hours, host-hours, log ingest/retain/query), classic Host Units and DDUs, synthetic executions, infrastructure-only vs full-stack mode

## Architecture Overview

```
[Monitored Host] -> [OneAgent] -> [ActiveGate (optional)] -> [Dynatrace SaaS/Managed]
                                                                       |
                                                               [Dynatrace Intelligence + Grail]
                                                                       |
                                                               [Smartscape Topology]
```

### Core Components

| Component | Role |
|-----------|------|
| OneAgent | Single agent per host, automatic full-stack instrumentation |
| ActiveGate | Routes traffic, runs synthetic monitors, cloud integrations |
| Smartscape | Real-time topology map of hosts, processes, services, applications |
| Dynatrace Intelligence | Causal root-cause engine using topology, plus predictive and generative AI (formerly Davis AI) |
| Grail | Unified data lakehouse for metrics, logs, traces, events, security |

### Dynatrace Intelligence (formerly Davis AI)

Dynatrace announced the new name on 2026-01-28. Older docs, API fields, and UI text still say Davis. The causal engine detects anomalies automatically using learned baselines -- no static thresholds needed. When an anomaly is detected:

1. Opens a **Problem** (not just an alert) -- may group dozens of related alerts
2. Determines root cause using Smartscape topology
3. Suppresses downstream symptoms (only root cause shown)
4. Continuously updates as new evidence arrives
5. Auto-closes when metrics return to baseline

**Root cause analysis is deterministic.** It uses the Smartscape dependency graph to determine causation, not just correlation. This means fewer false positives than ML-based anomaly detection.

## OneAgent

### Automatic Instrumentation

OneAgent instruments without code changes:
- **Bytecode instrumentation** (Java, .NET) -- injects at class load time
- **Dynamic linking hooks** (Node.js, Python, PHP, Ruby) -- wraps framework entry points
- **eBPF** (Go, infrastructure) -- kernel-level instrumentation

Supported: Java, .NET/.NET Core, Node.js, PHP, Go, Python, Ruby. Auto-detects Spring, Express, Django, Flask, Laravel, and hundreds of frameworks.

### PurePath (Distributed Tracing)

Proprietary trace format capturing every transaction end-to-end with full code-level detail:
- Method timings contributing to latency (configurable threshold, default 1ms)
- SQL query text, parameters, row counts
- External HTTP calls with full URL and response codes
- Exception stack traces at point of occurrence

**No sampling by default** -- every request captured. Overhead typically < 2% CPU.

### Deployment Methods

- Direct download from Dynatrace UI
- Ansible (official Dynatrace role)
- Terraform (cloud VMs at provisioning)
- Kubernetes Operator (DynaKube CRD) -- recommended for K8s. Latest release checked: 1.11.2. Each operator version is supported for one year. Use the `cloudNativeFullStack` mode; `classicFullStack` is deprecated

## DQL Quick Reference

DQL is the pipeline query language for Grail:

```dql
fetch logs
| filter dt.entity.service == "SERVICE-ABC123"
| filter loglevel == "ERROR"
| sort timestamp desc
| limit 100
```

```dql
timeseries rt = avg(dt.service.request.response_time), by: {dt.smartscape.service}, interval: 5m
```

Metrics use `timeseries`, never `fetch`. The dimension names available differ by metric and by how far the environment has moved from `dt.entity.*` to `dt.smartscape.*` fields, so check them in a Notebook first.

### Key DQL Commands

| Command | Purpose |
|---------|---------|
| `fetch` | Read records: `logs`, `spans`, `events`, `bizevents`, entity tables |
| `timeseries` | Read and aggregate metrics (use instead of `fetch`) |
| `filter` | Boolean filter (`==`, `!=`, `in`, `contains`, `matchesPhrase`) |
| `summarize` | Aggregate: `count()`, `sum()`, `avg()`, `min()`, `max()`, `percentile()` |
| `sort` | Order results |
| `limit` | Restrict row count |
| `fieldsAdd` | Compute new fields |
| `fieldsRemove` | Drop fields |
| `makeTimeseries` | Turn fetched records (logs, spans, events) into a time series |
| `parse` | Extract fields from text |
| `join` | Join two result sets |
| `lookup` | Enrich from reference table |

## Alerting

### Automatic Problem Detection

Automatically monitors:
- Response time deviation from baseline
- Error rate spikes
- Throughput drops
- Infrastructure resource saturation
- Availability failures

### Custom Alerts (Anomaly Detection App)

Use custom alerts on a DQL time series when automatic detection does not cover the case:
- Static threshold, auto-adaptive threshold, or seasonal baseline
- Scope with DQL filters

Classic metric events do the same job in environments that have not moved yet.

### Routing (Classic and Current)

| Classic | Current |
|---------|---------|
| Alerting profiles + problem notifications | Workflows with a problem trigger and filters |
| Management zones | Segments for filtering, IAM policies for access |
| Metric events | Custom alerts in Anomaly Detection |
| Dashboards Classic | Dashboards app and Notebooks |

Build new setups on the current column. Keep the classic one only for Dynatrace Managed or while you migrate.

### Workflows (Automation)

Event-driven automation replacing legacy notification integrations:
- Trigger: detected problem, event, schedule
- Actions: HTTP request, Slack, Jira, email, run DQL, run JavaScript
- Conditional routing: page PagerDuty only for availability problems on production

## Top 10 Operational Rules

1. **Let automatic detection work first** -- Before setting static thresholds, check if Dynatrace already catches the issue. It uses Smartscape topology for root cause, which is more effective than threshold-based alerting.
2. **Use infrastructure-only mode for non-app hosts** -- Full-Stack costs significantly more on any host above 4 GiB. Monitoring hosts, jump boxes, and build servers need infrastructure mode only.
3. **Deploy via Kubernetes Operator** -- DynaKube CRD provides declarative OneAgent lifecycle management, automatic updates, and version pinning.
4. **Configure log ingest rules** -- Ingest only relevant log files. Filter noisy lines before ingest to control Grail storage costs.
5. **Use Segments and IAM policies** -- Segments filter data in dashboards and queries; policies control access. Neither reduces cost.
6. **Tag everything** -- Apply `env`, `team`, `service` tags for filtering, alerting, and cost attribution.
7. **Inject deployment events** -- POST deployment markers via Events API. Dynatrace correlates anomalies with recent deployments automatically.
8. **Use DQL in Notebooks** -- Interactive analysis with DQL query cells, markdown documentation, and inline charts. Share with team.
9. **Audit metric consumption** -- Custom and API-ingested metrics are billed by data points (DDUs under classic licensing). Disable unnecessary extensions.
10. **Commit to the baseline, not the peak** -- Forecast memory-GiB-hours, log volume, and query volume before you sign. An unused commitment is lost.
11. **Prefer platform tokens or OAuth clients for new automation** -- Scope them narrowly. Classic access tokens remain for classic APIs and agent ingest.

## Common Pitfalls

**1. Full-stack mode on every host**
Full-Stack is billed by memory, so a 64 GiB host costs about 16 times its Infrastructure price. Only hosts running application code need full-stack.

**2. Ignoring detected problems**
Dynatrace auto-detects and groups problems. Teams that create excessive custom alerts duplicate what it already handles, increasing noise.

**3. Not using Smartscape for root cause**
Smartscape shows the full dependency chain. During incidents, navigate Smartscape to identify the upstream root cause rather than investigating each symptom independently.

**4. Uncontrolled log ingestion**
Broad ingest rules send debug logs to Grail, where you pay for ingest, retention, and queries. Review the rules per host group.

**5. Missing deployment events**
Without deployment markers, Dynatrace cannot correlate anomalies with code changes. Inject events from CI/CD pipelines.

**6. Not scoping notifications**
A Workflow with an unfiltered problem trigger notifies on everything. Filter by environment and category to send production outages to PagerDuty and staging issues to Slack.

## Official Vendor Sources
Cite and fetch only these domains for Dynatrace; anything else needs owner vetting.
- Vendor: Dynatrace LLC
- Domains: `docs.dynatrace.com`, `www.dynatrace.com`, `github.com/Dynatrace`
- Key pages: https://www.dynatrace.com/pricing/rate-card/, https://docs.dynatrace.com/latest/best-practices/foundations/capability-mapping-classic-to-latest, https://docs.dynatrace.com/docs/platform/grail/dynatrace-query-language/commands/metric-commands, https://docs.dynatrace.com/docs/whats-new/technology/end-of-life-announcements, https://docs.dynatrace.com/docs/dynatrace-intelligence/dynatrace-intelligence-integrations/dynatrace-mcp, https://docs.dynatrace.com/docs/manage/data-privacy-and-security/data-security/data-security-controls, https://docs.dynatrace.com/docs/ingest-from/dynatrace-activegate/configuration/how-to-configure-ciphers-on-activegate

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Dynatrace PQC statement was found [UNVERIFIED]. TLS between OneAgent, ActiveGate and the cluster is decided by each component's runtime (ActiveGate is Java-based, so hybrid TLS in the JDK is on by default in JDK 27+ and 25.0.5+ (JEP 527)) and by the Dynatrace SaaS or Managed endpoints.

- **Always test each hop**: OneAgent to ActiveGate, ActiveGate to cluster, and the SaaS tenant endpoint, using `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768`.
- **Prefer routing OneAgents through an environment ActiveGate on a private network**, so that only one hop crosses the internet.
- **Always mask sensitive data** (data privacy settings) before capture, to reduce what can be harvested.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- OneAgent (deployment, automatic instrumentation, PurePath, host monitoring), ActiveGate, Smartscape, Dynatrace Intelligence, Grail, Notebooks, dashboards, DQL command reference. Read for deployment and architecture questions.
- `references/features.md` -- Full-stack monitoring (infra, cloud, K8s, services, databases, RUM, synthetic), distributed tracing, log analytics, Application Security, business analytics, alerting (problems, custom alerts, Workflows). Read for feature and configuration questions.
- `references/cost.md` -- DPS rate card, classic Host Unit and DDU sizing, log ingest/retain/query cost, worked example, optimization strategies. Read for cost and billing questions.
- `references/encryption.md` -- SaaS AES-256 at rest and key rotation, OneAgent/ActiveGate TLS, ActiveGate cipher settings, PQ status, actions, sources. Read for TLS/encryption questions.
