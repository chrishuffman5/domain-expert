# Grafana Architecture Reference

## Dashboard Internals

Dashboards are the primary organizational unit in Grafana. Each dashboard is a JSON-based collection of panels arranged in rows, with support for variables, annotations, and drilldown navigation.

### JSON Model

Dashboard definitions are portable JSON documents that can be:
- Version-controlled in Git (via Git Sync, Terraform, or file-based provisioning)
- Exported/imported between Grafana instances
- Programmatically generated via REST API or Terraform
- Diffed and reviewed like any source code artifact

### Dashboard Structure

```
Dashboard
├── Settings (title, description, tags, time range, refresh interval)
├── Variables (template variables, ad hoc filters)
├── Annotations (event markers from data sources or manual)
├── Tabs (13.0 GA, segment content by context)
├── Rows (collapsible groupings)
│   ├── Panel 1 (query + visualization + transformations)
│   ├── Panel 2
│   └── ...
├── Links (navigation to other dashboards or URLs)
└── Permissions (folder-level or dashboard-level access control)
```

### Time Range Controls

- **Global time range**: Applies to all panels by default; controlled via the time picker
- **Per-panel overrides**: Individual panels can override the global time range for different perspectives
- **Auto-refresh**: Configurable intervals (5s, 10s, 30s, 1m, 5m, 15m, 30m, 1h); applies to all panels
- **Relative time**: `now-5m`, `now-1h`, `now-24h`, `now-7d` -- always resolves relative to current time

### Variables (Template Variables)

Variables enable dynamic, reusable dashboards:

| Variable Type | Description | Example |
|---|---|---|
| **Query** | Populated from a data source query | `label_values(up, instance)` |
| **Custom** | Static comma-separated values | `dev,staging,prod` |
| **Text box** | Free-text input | User-typed filter values |
| **Constant** | Fixed value, hidden from user | API endpoint, schema name |
| **Data source** | Selects between configured data sources | Switch between prod/staging Prometheus |
| **Interval** | Auto-resolution intervals | `$__interval`, `$__rate_interval` |
| **Filters** (formerly ad hoc filters; "Filter and Group by" since 13.1) | Dynamic key-value filtering on the fly | User adds arbitrary label filters |
| **Multi-property** (GA 13.1) | Map multiple identifiers to a single variable | One variable controlling multiple labels |

**Built-in variables:**
- `$__interval` -- Auto-calculated step interval based on time range and panel width
- `$__rate_interval` -- Recommended for `rate()` and `increase()` functions (accounts for scrape interval)
- `$__from` / `$__to` -- Start/end of the current time range (epoch milliseconds)
- `$__timeFilter(column)` -- SQL-compatible time range filter

### Dynamic Dashboards (GA 13.0)

- **Layouts:** Auto grid (panels size themselves) or Custom (manual position and size), per dashboard, row, or tab
- **Show/hide rules:** on panels, rows, and tabs, from variable values, time range, or data. Panel rules are not supported in the Custom layout
- **Schema:** the v2 resource (`dashboard.grafana.app/v2`) models layouts separately from panels (`elements` + `layout`). The legacy `/api/dashboards` endpoints return a down-converted view, so read and write v2 dashboards through `/apis`

### Git Sync (GA 13.0)

- Two-way sync of dashboards and folders with a Git repository: any Git provider, with richer integration for GitHub, GitHub Enterprise, GitLab, and Bitbucket
- UI saves can commit directly or go through a pull request; Git changes are pulled by polling (60 s default) or webhooks
- Covers dashboards and folders only; provision data sources and alerting another way

---

## Data Source Architecture

Data sources are plugins that translate Grafana queries into backend-specific query languages.

### Query Lifecycle

1. User configures a panel with one or more queries
2. Panel sends query to the Grafana server via API (`/api/ds/query`)
3. Grafana server routes query to the appropriate data source plugin
4. Plugin translates the query into the backend-specific language (PromQL, LogQL, SQL, etc.)
5. Plugin sends the query to the backend and receives results
6. Results are returned to the panel in Grafana's internal data frame format
7. Panel applies transformations, thresholds, and overrides
8. Visualization renders the final result

### Server-Side Proxy

All data source queries route through the Grafana server:
- Prevents direct browser-to-database connections
- Centralizes authentication and credential management
- Enables data source-level access control (Enterprise/Cloud)
- Query parameters and credentials never exposed to the browser

### Mixed Data Source Mode

Combine queries from multiple data sources in a single panel:
- Each query targets a different data source
- Results are merged in the panel using transformations
- SQL Expressions can join cross-source data using SQL syntax

### SQL Expressions

On by default in 13.x. Join and combine data from backend data sources (not frontend-only ones) using SQL syntax:
- Removes limitations on cross-data-source data manipulation
- Enables complex data transformations without backend changes
- AI-assisted SQL generation creates queries from natural language (check availability for your edition)

### Connection Configuration

- **Authentication**: Whatever the backend supports (basic auth, tokens, OAuth, cloud IAM, TLS client certificates)
- **Proxy**: Forward proxy support for data sources behind corporate proxies
- **Timeouts**: Configurable per data source (default 30s)
- **Max data points**: Limit per query to prevent excessive memory usage
- **Concurrent queries**: Configurable limits to prevent backend overload

---

## Panel and Visualization Types

### Core Visualizations

| Category | Types |
|---|---|
| **Time-based** | Time series (line, bar, points), State timeline, Status history |
| **Single value** | Stat (with sparkline), Gauge (arc, circular -- revamped, GA 13.0) |
| **Categorical** | Bar chart, Pie chart, Histogram |
| **Tabular** | Table (updated version in preview in 13.4, toggle `table.refresh`), Logs |
| **Spatial** | Geomap, Node graph |
| **Analytical** | Heatmap, Flame graph, Traces, Canvas (freeform) |
| **Informational** | Alert list, Dashboard list, News, Text |

### Transformations Pipeline

Transformations process query results before visualization:
- Filter by name, value, or regex
- Join/merge multiple queries
- Aggregate, group by, or calculate new fields
- Rename fields or convert types
- Regression analysis: predict future values or estimate missing data points
- Sort, limit, or organize results

### Panel Features

- **Query Inspector**: Debug query performance, view raw request/response, check data frame structure, timing
- **Thresholds**: Color-coded boundaries for status indication (green/yellow/red)
- **Value mappings**: Map specific values to display text or colors
- **Field overrides**: Per-field styling (color, unit, decimals, display name)
- **Visualization actions**: Custom actions with user-defined variables, triggered from panel interactions

---

## Alerting Engine Architecture

### Components

```
Alert Rules
  │
  ▼
Evaluation Engine (periodic execution)
  │
  ├── Grafana-managed rules (evaluated by Grafana)
  └── Data source-managed rules (evaluated by Prometheus/Mimir/Loki ruler)
  │
  ▼
Alert State (Normal, Pending, Firing, Recovering, NoData, Error)
  │
  ▼
Notification Policies (tree-structured routing)
  │
  ├── Label matching (severity, team, service, env)
  ├── Grouping (group_by, group_wait, group_interval)
  └── Repeat interval
  │
  ▼
Contact Points (Slack, PagerDuty, email, webhook, etc.)
  │
  ▼
Silences / Mute Timings (suppression)
```

### Alert Rule Types

| Type | Evaluated By | Use Case |
|---|---|---|
| **Grafana-managed** | Grafana alerting engine | Any data source; centralized evaluation |
| **Data source-managed** | Prometheus, Mimir, or Loki ruler | Offload evaluation to the data source |
| **Recording rules** | Grafana (any alerting data source) or the Prometheus/Mimir/Loki ruler | Pre-compute expensive queries; results stored as new time series |

### Evaluation

- Each rule evaluates on a configurable schedule (evaluation interval)
- A rule can produce multiple alert instances (one per unique label set / time series)
- `for` duration: alert must be firing for this duration before transitioning to `Firing` state (avoids transient spikes)
- Configurable evaluation timeout (default 30s) and max attempts (default 3)
- **No Data handling**: `NoData` (default), `Alerting`, `OK`, or `KeepLast`
- **Error handling**: `Error`, `Alerting`, `OK`, or `KeepLast` (UI labels: Normal, Keep Last State)

### Notification Policies

Tree-structured routing rules:
- **Root policy**: Default catch-all; cannot be deleted
- **Child policies**: Nested under root; first label match wins (top-down)
- **Label matchers**: Route alerts based on labels (e.g., `team=platform`, `severity=critical`)
- **Grouping**: `group_by` labels combine related alert instances into single notifications
- **Timing controls**:
  - `group_wait`: Initial delay to batch multiple alerts (default 30s)
  - `group_interval`: How often to send updates for a group (default 5m)
  - `repeat_interval`: How often to re-send firing alerts (default 4h)

### Contact Points

Each contact point can have multiple integrations:
- Email, Slack, PagerDuty, OpsGenie, Microsoft Teams
- Webhooks, Telegram, Discord, Google Chat, LINE, Threema
- Custom notification templates using Go templates

### Silences and Mute Timings

- **Silences**: One-time suppression matching specific label sets (e.g., during a maintenance window)
- **Mute timings**: Recurring suppression schedules (e.g., nights, weekends)
- **Important**: Mute timings can only be set on child policies (not the root) and are NOT inherited; configure on each one

---

## Provisioning Architecture

### File-Based Provisioning

YAML configuration files placed in provisioning directories:

```
<WORKING_DIR>/conf/provisioning/    # default (binary install)
/etc/grafana/provisioning/           # package install (deb/rpm)
```

**Subdirectories:**
- `datasources/` -- Data source connection parameters, auth, defaults
- `dashboards/` -- Dashboard JSON models loaded from file system or external sources
- `alerting/` -- Alert rules, notification policies, contact points, mute timings
- `plugins/` -- Settings for already-installed app plugins (install with `grafana cli` or `[plugins] preinstall`)

**Features:**
- Environment variable substitution: `$ENV_VAR` or `${ENV_VAR}`
- Dashboard providers re-read files (`updateIntervalSeconds`); data source, alerting, and plugin files need a restart or `POST /api/admin/provisioning/<type>/reload`
- Provisioned resources can be marked read-only (prevents UI modification)

### Terraform Provider

```hcl
resource "grafana_dashboard" "example" {
  config_json = file("dashboards/example.json")
  folder      = grafana_folder.team.uid
}

resource "grafana_data_source" "prometheus" {
  type = "prometheus"
  name = "Prometheus"
  url  = "http://prometheus:9090"
}

resource "grafana_notification_policy" "default" {
  contact_point = grafana_contact_point.slack.name
  group_by      = ["alertname", "service"]
  # child policies...
}
```

Manages dashboards, data sources, folders, alert rules, notification policies, contact points, organizations, and more.

### Kubernetes Operator

Custom Resources for managing Grafana instances and resources:
- `Grafana`, `GrafanaDashboard`, `GrafanaDatasource`, `GrafanaFolder` CRDs
- Reconciliation loop ensures desired state matches actual state
- Alerting resources (for example `GrafanaAlertRuleGroup`) have CRDs too

### HTTP API

- Authenticate automation with service account tokens (API keys are gone)
- Prefer the versioned `/apis/<group>/<version>/namespaces/<ns>/<resource>` APIs (for example `dashboard.grafana.app/v2`, `folder.grafana.app/v1`); legacy `/api` is deprecated since 13.0 but still served
- Legacy dashboards: `POST /api/dashboards/db`; `GET/DELETE /api/dashboards/uid/<uid>`
- Legacy data sources: `/api/datasources` and `/api/datasources/uid/<uid>`
- Legacy alert provisioning: `/api/v1/provisioning/alert-rules`

---

## Plugin System

### Plugin Types

1. **Data source plugins**: Connect to external data backends; translate queries; return data in Grafana's internal format
2. **Panel plugins**: Custom visualization types beyond built-in options
3. **App plugins**: Bundled experiences combining custom pages, panels, and data sources

### Plugin Management

- **Plugin catalog**: community and official plugins
- **CLI installation**: `grafana cli plugins install <plugin-id>` (`grafana-cli` was removed in 13.0)
- **Declarative installation**: `[plugins] preinstall` (or `GF_PLUGINS_PREINSTALL`); provisioning YAML only configures app plugins
- **Signed verification**: Plugins are signed for security; unsigned plugins blocked by default
- **Grafana Advisor**: Automated detection of plugin, data source, and SSO configuration issues

### Plugin Development

- **Backend plugins**: Go (grafana-plugin-sdk-go) -- data source proxying, alerting integration
- **Frontend plugins**: React + @grafana/data + @grafana/ui
- **Scaffolding**: `npx @grafana/create-plugin@latest`

---

## Deployment Tiers

### Grafana OSS (Community Edition)

- Free, open-source (AGPL v3)
- Full dashboard, visualization, and core alerting
- Community plugins; file-based provisioning and REST API
- Self-managed: installation, upgrades, scaling, backups, HA
- **Not included**: Enterprise data sources, SAML, SCIM, query caching, reporting, audit logging, fine-grained data source permissions

### Grafana Enterprise

Adds over OSS:
- Enterprise data source plugins (Splunk, Oracle, ServiceNow, SAP HANA, Snowflake, Databricks, MongoDB)
- SAML/LDAP enhanced authentication, Team Sync, SCIM (GA 12.4)
- Data source permissions and fine-grained RBAC
- Query caching for improved performance
- Reporting: scheduled PDF/CSV delivery
- Audit logging for compliance
- White labeling and custom branding
- Vault integration for secrets management
- Enterprise support SLAs

### Grafana Cloud

Fully managed SaaS by Grafana Labs:
- Includes full LGTM stack: Grafana + Mimir + Loki + Tempo
- 99.5% availability SLA; automatic upgrades and security patches
- Retention: 14 days on Free; 13-month metrics and 30-day logs/traces on Pro
- **Cloud-exclusive**: Adaptive Metrics, Knowledge Graph (Asserts), Synthetic Monitoring, Frontend Observability, k6, Incident/On-call (IRM), Secrets management

---

## LGTM Stack Architecture

### Loki (Logs)

- Horizontally scalable, multi-tenant log aggregation
- LogQL query language (similar to PromQL)
- Label-based indexing (does not index log content by default) for cost efficiency
- Integrates with Grafana Logs Drilldown for code-free exploration
- Derived fields enable pivoting from log lines to traces in Tempo

### Tempo (Traces)

- Distributed tracing backend with cost-effective object storage
- TraceQL query language with streaming support (partial results)
- Trace-to-logs linking via `tracesToLogsV2` with Loki
- Trace-to-metrics linking via `tracesToMetrics` with Mimir
- Service graph generation for topology visualization
- Grafana Traces Drilldown for deep-dive analysis
- Tempo 3.0 changed the architecture (live-stores and block-builders replace ingesters): plan the migration before upgrading from 2.x

### Mimir (Metrics)

- Long-term, horizontally scalable metrics storage
- Drop-in Prometheus replacement with full PromQL compatibility
- Multi-tenant architecture with per-tenant limits
- Native Prometheus alerting and recording rules via built-in ruler
- 13-month retention in Grafana Cloud Pro
- Ingestion is push: Prometheus `remote_write` or OTLP

### Grafana Alloy (Telemetry Collector)

- Replaces Grafana Agent (EOL 2025-11-01) and Promtail (EOL 2026-03-02); `alloy convert` migrates existing configs
- OpenTelemetry-compatible pipeline for metrics, logs, and traces
- Declarative configuration with component-based architecture
- Supports Prometheus scraping, OTLP ingestion, and various receivers

### Cross-Signal Correlation

- **Tempo -> Loki**: `tracesToLogsV2` configuration links traces to relevant log entries
- **Tempo -> Mimir**: `tracesToMetrics` links traces to metric time series
- **Loki -> Tempo**: Derived fields extract trace IDs from log lines and link to Tempo
- **Exemplars**: Link metric data points to specific traces for drill-down
- **Drilldown apps**: code-free navigation between metrics, logs, and traces

### Deployment Modes

| Mode | Scaling | Use Case |
|---|---|---|
| **Monolithic** | All of a backend's components in one process | Development, small scale |
| **Microservices** | Each component scaled separately | Production; horizontal scaling |
| **Grafana Cloud** | Fully managed, automatic scaling | Managed SaaS |

### Deployment Methods

- **Helm charts**: Production-ready Kubernetes deployment for the full stack
- **Docker Compose**: Development and small-scale production
- **Grafana Cloud**: Fully managed; no infrastructure to operate

---

## Deployment Architecture

Vendor sizing tiers: Small (< 25 concurrent users, < 100 alert rules): 1 instance, 2 cores, 2-4 GB. Medium (25-200): 2 instances, 4-8 cores, 8-16 GB each. Large (200+): 3+ instances, 8-16+ cores, 16-32+ GB each.

### Single Instance

- Small tier; embedded SQLite works for development and evaluation, not recommended for production
- Simplest deployment; no HA

### High Availability

- External database (PostgreSQL 12+ or MySQL 8.0+) for configuration storage
- Multiple Grafana instances behind a load balancer
- Login sessions live in the database; configure alerting HA and Grafana Live HA (Redis or gossip) separately

### Kubernetes

- Helm charts for Grafana and the full LGTM stack
- Grafana Operator for declarative management via CRDs
- Horizontal pod autoscaling based on CPU/memory metrics
- ConfigMaps and Secrets for provisioning configuration
- Size from the vendor tiers above

### Docker Compose

- Pre-built images: `grafana/grafana`, `grafana/grafana-enterprise`
- Volume mounts for persistent storage and provisioning files
- Suitable for development and small production deployments
