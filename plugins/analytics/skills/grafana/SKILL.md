---
name: grafana
description: "Grafana for analytics and BI-style dashboarding: dashboard design, data source configuration, alerting, provisioning as code, plugin management, and the LGTM stack, from the dashboarding/reporting angle. Use for building or troubleshooting Grafana dashboards, panels, alerting rules, or provisioning. WHEN: \"Grafana\", \"Grafana dashboard\", \"Grafana panel\", \"Grafana alerting\", \"Grafana data source\", \"Grafana Cloud\", \"Grafana provisioning\", \"Grafana Terraform\", \"PromQL\", \"LogQL\", \"TraceQL\", \"Loki\", \"Tempo\", \"Mimir\", \"Grafana Alloy\", \"LGTM stack\", \"Grafana plugin\", \"Grafana variable\", \"grafana-cli\", \"Grafana alert rule\", \"notification policy\", \"contact point\", \"mute timing\", \"recording rule\", \"Grafana embed\". Do NOT use for Grafana as part of an observability/monitoring stack (SLOs, on-call alert routing, infra metrics strategy) -- that's the `grafana` skill in the monitoring plugin."
license: MIT
---

# Grafana for Analytics

This skill covers Grafana as a dashboarding and visualization tool within the analytics domain -- BI-style panels, provisioning, and alerting mechanics. For Grafana in infrastructure monitoring and observability strategy contexts (SLOs, alert routing philosophy, the broader metrics/logs/traces stack), see the `grafana` skill in the monitoring plugin.

This skill covers:

- Dashboard design (panels, rows, tabs, variables, annotations, conditional rendering, auto grid layouts)
- Data source configuration (Prometheus, Loki, Tempo, Mimir, InfluxDB, Elasticsearch, SQL databases, cloud providers)
- Query languages (PromQL, LogQL, TraceQL, SQL Expressions)
- Alerting engine (alert rules, notification policies, contact points, silences, mute timings, recording rules)
- Provisioning as code (YAML file-based, Terraform provider, Kubernetes Operator, Crossplane, Git Sync)
- Plugin ecosystem (data source, panel, and app plugins; plugin catalog; custom plugin development)
- LGTM stack (Loki for logs, Grafana for visualization, Tempo for traces, Mimir for metrics, Alloy for collection)
- Deployment tiers (OSS/AGPL, Enterprise, Cloud) and architecture (single instance, HA, Kubernetes)
- Embedded analytics and reporting

The current release is **Grafana 13.4.1** (checked 2026-12-25). There are no version-specific references -- guidance applies to 13.x.

| Line | Released | Support ends |
|---|---|---|
| 13.4 | 2026-12-08 | Not yet in the vendor support table |
| 13.3 | 2026-10-20 | 2027-07-20 |
| 13.2 | 2026-08-18 | 2027-05-18 |
| 13.1 | 2026-06-23 | 2027-03-20 |
| 13.0 | 2026-04-14 | 2027-01-09 (never install 13.0.0: withdrawn) |
| 12.4 | 2026-02-24 | 2027-05-24 (the only supported 12.x) |

12.0-12.3 and 11.x are out of support. Back up the database before upgrading to 13.x: folders and dashboards migrate to unified storage at startup, and rolling back means restoring that backup.

## How to Approach Tasks

1. **Classify** the request:
   - **Dashboard design / visualization** -- Load `references/best-practices.md` for layout patterns, panel selection, variable usage, conditional rendering
   - **Data source / query optimization** -- Load `references/architecture.md` for data source architecture, query engine internals, and `references/best-practices.md` for PromQL/LogQL optimization
   - **Alerting** -- Load `references/architecture.md` for alerting engine architecture, `references/best-practices.md` for alert rule design and notification routing
   - **Performance / troubleshooting** -- Load `references/diagnostics.md` for slow dashboard diagnosis, data source errors, alerting failures, resource usage
   - **Provisioning / IaC / deployment** -- Load `references/architecture.md` for provisioning methods and deployment architecture, `references/best-practices.md` for Terraform and Git Sync patterns
   - **LGTM stack** -- Load `references/architecture.md` for Loki, Tempo, Mimir, Alloy architecture and cross-signal correlation

2. **Determine scope** -- Identify whether the question is about Grafana OSS, Enterprise, or Cloud. Feature availability differs (e.g., query caching, SAML, reporting, enterprise data sources are Enterprise/Cloud only). Also determine if the question involves the broader LGTM stack or Grafana alone.

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply Grafana-specific reasoning. Consider data source capabilities, query language idioms, alerting architecture, and deployment tier constraints.

5. **Recommend** -- Provide actionable guidance with query examples, YAML provisioning snippets, Terraform resources, or `grafana.ini` configuration.

6. **Verify** -- Suggest validation steps (Query Inspector, browser DevTools Network tab, `/metrics` endpoint, `grafana.log`, Grafana Advisor).

## Ecosystem

```
┌───────────────────────────────────────────────────────────────┐
│                     LGTM Observability Stack                  │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌────────────────┐  │
│  │  Mimir   │ │   Loki   │ │  Tempo   │ │  Grafana Alloy │  │
│  │ (Metrics)│ │  (Logs)  │ │ (Traces) │ │  (Collector)   │  │
│  └─────┬────┘ └────┬─────┘ └────┬─────┘ └───────┬────────┘  │
│        │           │            │                │            │
│        └───────────┴─────┬──────┴────────────────┘            │
│                    ┌─────▼─────┐                              │
│                    │  Grafana  │  Dashboards / Alerting        │
│                    └─────┬─────┘                              │
│         ┌────────────────┼────────────────┐                   │
│  ┌──────▼──────┐  ┌──────▼──────┐  ┌──────▼──────┐          │
│  │  Dashboards │  │   Alerting  │  │  Drilldown  │          │
│  │  (Panels)   │  │   Engine    │  │   Apps      │          │
│  └─────────────┘  └─────────────┘  └─────────────┘          │
└───────────────────────────────────────────────────────────────┘
         │                    │                │
  ┌──────▼──────┐     ┌──────▼──────┐  ┌──────▼──────┐
  │   Web UI    │     │  Terraform  │  │  Kubernetes │
  │   Browser   │     │  Provider   │  │  Operator   │
  └─────────────┘     └─────────────┘  └─────────────┘
```

| Component | Purpose | Deployment |
|---|---|---|
| **Grafana** | Dashboard visualization, alerting, query interface | Self-hosted or Cloud |
| **Mimir** | Long-term, horizontally scalable metrics storage (PromQL-compatible) | Self-hosted or Cloud |
| **Loki** | Horizontally scalable log aggregation (LogQL) | Self-hosted or Cloud |
| **Tempo** | Distributed tracing backend (TraceQL) | Self-hosted or Cloud |
| **Grafana Alloy** | OpenTelemetry-compatible telemetry collector (replaces Grafana Agent) | Self-hosted |
| **Grafana Cloud** | Fully managed SaaS for entire LGTM stack | Managed SaaS |

## Dashboard Architecture

Dashboards are JSON-based collections of panels arranged in rows, with support for variables, annotations, and drilldown navigation.

**Core elements:**
- **Panels** -- Individual visualizations (time series, stat, gauge, bar chart, table, heatmap, geomap, logs, traces, canvas, node graph, etc.)
- **Rows** -- Collapsible containers grouping related panels
- **Tabs** (Dynamic Dashboards, GA in 13.0) -- Segment dashboard content by context without creating multiple dashboards
- **Variables** -- Template variables enabling dynamic, reusable dashboards (`$env`, `$service`, `$instance`)
- **Annotations** -- Event markers on time-series graphs (deployments, incidents, config changes)
- **Dashboard links** -- Navigation between related dashboards; drilldown workflows
- **Show/hide rules** (conditional rendering) -- Show or hide panels, rows, and tabs based on variable values, time range, or data availability; panel rules need the auto grid layout
- **Auto grid layout** -- Panels resize and fit automatically; **Custom** layout is for manual positioning

**Panel features:**
- Query Inspector for debugging query performance and response payloads
- Transformations pipeline (filter, join, aggregate, rename, calculate, regression analysis)
- Thresholds and value mappings for color-coded status indication
- Panel overrides for field-level styling
- Visualization actions with custom variables

## Data Sources

Data sources are backend plugins that translate Grafana queries into source-specific query languages.

**Built-in data sources:**
- Prometheus / Mimir (PromQL), Loki (LogQL), Tempo (TraceQL)
- InfluxDB, Graphite, Elasticsearch/OpenSearch
- MySQL, PostgreSQL, Microsoft SQL Server
- CloudWatch, Azure Monitor, Google Cloud Monitoring
- Jaeger, Zipkin (distributed tracing)

**Enterprise/Cloud-only:** Splunk, Oracle, ServiceNow, SAP HANA, Snowflake, Databricks, MongoDB

**Key architecture points:**
- Queries route through the Grafana server (server-side proxy), preventing direct browser-to-database connections
- Mixed data source mode combines queries from multiple sources in a single panel
- SQL Expressions (on by default in 13.x) join and combine data from multiple backend data sources using SQL syntax

## Alerting

Grafana Alerting is built on the Prometheus alerting model with unified multi-data-source support.

**Alert rule types:**
- **Grafana-managed rules** -- Evaluated by the Grafana alerting engine; support any data source
- **Data source-managed rules** -- Evaluated by compatible backends (Prometheus/Mimir/Loki ruler)
- **Recording rules** -- Pre-compute expensive queries for faster dashboard loading

**Notification pipeline:**
1. Alert rules define query + condition + `for` duration
2. Notification policies route alerts via label matchers (tree-structured, top-down matching)
3. Contact points deliver notifications (Slack, PagerDuty, OpsGenie, Teams, email, webhooks, Telegram, Discord)
4. Silences suppress one-time; mute timings suppress recurring (nights, weekends, maintenance)
5. Grouping combines related alert instances (`group_by`, `group_wait`, `group_interval`, `repeat_interval`)

**No Data / Error handling:** Configure explicitly per rule. In provisioning files, the API, and Terraform, No Data takes `NoData`, `Alerting`, `OK`, `KeepLast`; Error takes `Error`, `Alerting`, `OK`, `KeepLast`. `KeepLastState` is rejected.

## Provisioning

Grafana supports multiple infrastructure-as-code approaches:

| Method | Scope | Best For |
|---|---|---|
| **YAML file-based** | Data sources, dashboards, alerting, app plugin settings | Simple deployments, Docker Compose |
| **Terraform provider** | All Grafana resources (dashboards, data sources, folders, alerts, orgs) | Multi-environment IaC |
| **Kubernetes Operator** | Grafana instances + resources via CRDs | Kubernetes-native deployments |
| **Crossplane** (experimental) | Kubernetes manifests for Terraform resources | GitOps with ArgoCD/Flux |
| **Git Sync** (GA in 13.0) | Two-way sync of dashboards and folders with Git | Collaborative dashboard development |
| **HTTP API** | `/apis` resource APIs; legacy `/api` deprecated in 13.0 | CI/CD pipelines, automation |

**File-based provisioning structure:**
```
/etc/grafana/provisioning/
  datasources/
    datasource.yaml
  dashboards/
    dashboard-provider.yaml
  alerting/
    alert-rules.yaml
    contact-points.yaml
    notification-policies.yaml
    mute-timings.yaml
  plugins/
    plugin.yaml          # app settings only; does not install plugins
```

Environment variable substitution: `$ENV_VAR` or `${ENV_VAR}` in provisioning YAML files.

## Deployment Tiers

| Feature | OSS (AGPL) | Enterprise | Cloud |
|---|---|---|---|
| Core dashboards, alerting, plugins | Yes | Yes | Yes |
| Enterprise data sources (Splunk, Oracle, etc.) | No | Yes | Yes |
| SAML / Team Sync / SCIM | No | Yes | Yes |
| Query caching (built-in) | No | Yes | Yes |
| Reporting (scheduled PDF/CSV) | No | Yes | Yes |
| Audit logging | No | Yes | Yes |
| Data source permissions (fine-grained) | No | Yes | Yes |
| White labeling / custom branding | No | Yes | Yes |
| Managed LGTM stack | No | No | Yes |
| Adaptive Metrics / Knowledge Graph (Asserts) | No | No | Yes |
| Synthetic Monitoring / Frontend Observability | No | No | Yes |
| Availability SLA | Self-managed | Self-managed | 99.5% |

### Grafana Cloud Pricing

| Tier | Cost | Included |
|---|---|---|
| **Free** | $0 | 10K active metrics series, 50 GB each of logs, traces, and profiles per month, 3 users, 14-day retention |
| **Pro** | From $19/mo platform fee + usage | Same included usage, then pay as you go; 13-month metrics, 30-day logs/traces; email support |
| **Enterprise** | From $25,000/year spend commit | Custom retention, premium support |

Prices checked 2026-12-25 at https://grafana.com/pricing/.

## Deployment Architecture

Vendor sizing tiers (starting points; load-test before committing):

| Tier | Concurrent users | Alert rules | Per instance | Instances |
|---|---|---|---|---|
| Small | < 25 | < 100 | 2 cores, 2-4 GB | 1 |
| Medium | 25-200 | 100-1,000 | 4-8 cores, 8-16 GB | 2 |
| Large | 200+ | 1,000+ | 8-16+ cores, 16-32+ GB | 3+ |

**For production:** Use PostgreSQL 12+ or MySQL 8.0+ (not SQLite). Login sessions are tracked in the shared database; follow the HA guide for alerting and Grafana Live, which need their own clustering settings.

## Recent Releases

| Version | Highlights |
|---|---|
| **12.4** (Feb 2026) | SCIM provisioning GA; dynamic dashboards, Git Sync, dashboard templates in preview |
| **13.0** (Apr 2026) | Git Sync GA, Dynamic Dashboards GA and on by default, restore deleted dashboards; breaking changes below |
| **13.1** (Jun 2026) | Quick filters and grouping GA, multi-property variables GA, section variables on rows and tabs |
| **13.2** (Aug 2026) | Saved queries GA (Enterprise/Cloud), redesigned query variable editor, view-panel sidebar (preview) |
| **13.3** (Oct 2026) | Notebooks, cross-dashboard variables introduced, panel time settings and comparison GA |
| **13.4** (Dec 2026) | Cross-dashboard variables GA, undo/redo GA, revamped query editor GA, new table visualization (preview) |

**13.0 breaking changes:** `grafana-cli` and `grafana-server` removed (use `grafana cli`, `grafana server`); Image Renderer plugin no longer supported (run the renderer as a separate service and set a non-default `[rendering] renderer_token`); data source APIs by numeric ID disabled (use UIDs); several legacy Alertmanager config endpoints removed or admin-only; React 19, so update plugins first. Already gone earlier: Angular plugins (12.0) and API keys (replaced by service account tokens).

## LGTM Stack

The LGTM stack provides unified observability across metrics, logs, and traces.

### Cross-Signal Correlation

- Tempo links to Loki (`tracesToLogsV2`) and Mimir (`tracesToMetrics`)
- Loki links to Tempo via derived fields (extract trace IDs from log entries)
- Exemplars link metric data points to specific traces
- Drilldown apps provide code-free navigation between signals

### Grafana Alloy

Replaces Grafana Agent (end-of-life 2025-11-01) and Promtail (end-of-life 2026-03-02) as the telemetry collector:
- OpenTelemetry-compatible pipeline for metrics, logs, and traces
- Declarative, component-based configuration
- Supports Prometheus scraping, OTLP ingestion, and various receivers

## Anti-Patterns

| Anti-Pattern | Problem | Correct Approach |
|---|---|---|
| 30+ panels on a single dashboard | Cumulative lag from parallel data fetches; browser unresponsive | Split into focused dashboards or use tabs; keep overview dashboards to 10-15 panels |
| 5-second auto-refresh on complex dashboards | Constant query load on data sources and Grafana server | 30s-60s for operational dashboards; 5m-15m for trends and capacity |
| `{__name__=~".+"}` catch-all PromQL | Scans all metrics; overwhelms Prometheus/Mimir | Use specific metric names and label selectors |
| Querying months of high-resolution data | Massive data transfer; slow rendering | Use per-panel time range overrides; recording rules for long-term trends |
| Per-pod metrics without aggregation | Thousands of time series per query (high cardinality) | Aggregate: `sum by (service)` instead of per-instance |
| SQLite in production | File-level locking under concurrent load; corruption risk | PostgreSQL or MySQL for production |
| Unsigned plugins in production | Security risk from unverified code | Only install signed plugins; use `allow_loading_unsigned_plugins` for dev only |
| Forgetting No Data / Error state config | False `DatasourceError` or `NoData` alerts | Set `noDataState` / `execErrState` (Terraform: `no_data_state` / `exec_err_state`) per rule |
| Mute timings expected to inherit | Mute timings are NOT inherited from parent notification policies | Apply mute timings on each relevant child policy (the root policy cannot take them) |
| No self-monitoring | Grafana performance degrades silently | Scrape `/metrics` endpoint; build self-monitoring dashboard; alert on resource usage |

## Cross-References

- `overview` skill, this plugin -- technology comparison and selection guidance across BI tools
- `grafana` skill, monitoring plugin -- Grafana for infrastructure monitoring and observability use cases

## Official Vendor Sources
Cite and fetch only these domains for Grafana; anything else needs owner vetting.
- Vendor: Grafana Labs
- Domains: `grafana.com`, `github.com/grafana`
- Key pages: https://grafana.com/docs/grafana/latest/setup-grafana/configure-security/configure-database-encryption/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Grafana publishes no PQC guidance. Grafana is a Go binary, so its native HTTPS listener (`protocol = https` in `grafana.ini`) and its data-source clients use Go `crypto/tls`, which offers `X25519MLKEM768` by default from Go 1.24 when the module's `go.mod` declares 1.24+ (13.4.1 declares `go 1.27.5`; which release first crossed 1.24 is [UNVERIFIED]).
- Always verify on the running endpoint (`openssl s_client -connect grafana:3000 -tls1_3 -groups X25519MLKEM768`) rather than assuming from the Grafana version.
- When Grafana sits behind NGINX/Envoy/a cloud LB, PQC is decided there; configure the proxy (see the `nginx`/`envoy` skills) and keep the proxy-to-Grafana leg TLS 1.3.
- Always check the data-source legs too (Prometheus, Loki, SQL databases): each is a separate TLS client handshake, often the larger harvest-now-decrypt-later exposure.
- Grafana Cloud: no vendor PQC statement found [UNVERIFIED].
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Dashboard internals, data source architecture, panels, alerting engine, provisioning methods, plugin system, deployment tiers, LGTM stack, cross-signal correlation
- `references/best-practices.md` -- Dashboard design (Z-pattern, RED method, hierarchy), query optimization (PromQL/LogQL), alerting rule design, notification policies, provisioning as code (Terraform, Git Sync, Kubernetes), plugin management
- `references/diagnostics.md` -- Slow dashboard diagnosis (Query Inspector, network tab, server metrics, logs), data source error troubleshooting, alerting failure investigation, resource usage monitoring, self-monitoring setup
- `references/encryption.md` -- Storage (stored credentials, extracts/datasets at rest, customer-managed keys) and transport encryption, post-quantum status, actions, vendor sources

## Diagnostic Scripts

Ready-made HTTP API scripts (bash + curl + jq, service-account token) in `scripts/`, numbered by investigation order. All read-only; placeholders are `__UPPER_SNAKE__` tokens.

- `scripts/01-health-and-datasources.sh` -- Instance health plus per-datasource connectivity checks
- `scripts/02-dashboard-inventory.sh` -- Dashboard inventory by folder with stale-content detection
- `scripts/03-alert-rules-status.sh` -- Alert rule health (error/nodata) and currently firing alerts
- `scripts/04-user-access-audit.sh` -- Users by role, last-seen age, service accounts (privilege creep)
