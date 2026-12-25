# Grafana Architecture

## Grafana Server

Grafana is a single Go binary serving a React/TypeScript frontend. The server handles:

- **HTTP API** -- REST + WebSocket endpoints for dashboards, data sources, alerting, RBAC, and provisioning management
- **Plugin system** -- Data source, panel, and app plugins loaded at startup. Angular plugins were removed in Grafana 12. Grafana 13 runs React 19, so check third-party plugins for compatibility before upgrading
- **Database backend** -- SQLite (default, not for production), MySQL 8.0+, or PostgreSQL 12+ stores metadata: users, teams, dashboards, alert rules, data source configurations, API keys
- **Authentication** -- Built-in username/password, OAuth2/OIDC (Google, GitHub, Okta, Azure AD), SAML 2.0 (Enterprise/Cloud), LDAP; SCIM provisioning for users and groups (Cloud / Enterprise)
- **Versioned API model** -- Resources such as dashboards and folders are served under `/apis/<group>/<version>/` (for example `dashboard.grafana.app`). The legacy `/api` endpoints are deprecated since 13.0, so write new automation against `/apis`

## Data Source Plugins

Data sources bridge Grafana panels and external storage. Each plugin exposes a query editor, variable interpolation support, and health-check endpoint.

| Data Source | Primary Use | Query Language |
|---|---|---|
| Prometheus | Metrics (pull model) | PromQL |
| Loki | Log aggregation | LogQL |
| Tempo | Distributed traces | TraceQL |
| Elasticsearch | Full-text search, logs, metrics | Lucene / Query DSL / ES\|QL |
| CloudWatch | AWS metrics and logs | CloudWatch Metrics Insights / Logs Insights |
| Azure Monitor | Azure metrics, logs, traces | KQL (Kusto) |
| InfluxDB | Time series metrics | SQL / InfluxQL / Flux, by InfluxDB version |
| PostgreSQL | Relational data | SQL |
| Pyroscope | Continuous profiling | FlameQL |
| Mimir/Cortex | Long-retention Prometheus | PromQL |

**Plugin installation:** Use the Plugin Catalog (Administration > Plugins and data > Plugins), provisioning, or `grafana cli plugins install`. The old `grafana-cli` and `grafana-server` commands were removed in 13.0: always call `grafana cli` and `grafana server`.

## Provisioning

Provisioning allows Grafana configuration to be defined as files loaded at startup and reloaded via the Admin API -- enabling GitOps workflows.

### Directory Layout

Default: `/etc/grafana/provisioning/`

```
provisioning/
  datasources/       # YAML files defining data sources
  dashboards/        # YAML providers + JSON dashboard files
  alerting/          # YAML: alert rules, contact points, policies, mute timings
  plugins/           # YAML for plugin installation
  access-control/    # YAML for RBAC role assignments (Enterprise/Cloud)
```

### Data Source Provisioning

```yaml
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
    editable: false
    jsonData:
      httpMethod: POST
      prometheusType: Prometheus
      prometheusVersion: 3.3.0   # nearest listed version at or below yours
```

### Dashboard Provider

```yaml
apiVersion: 1
providers:
  - name: default
    orgId: 1
    type: file
    disableDeletion: true
    updateIntervalSeconds: 30
    allowUiUpdates: false
    options:
      path: /var/lib/grafana/dashboards
      foldersFromFilesStructure: true
```

Grafana watches the `path` directory and reloads JSON dashboard files on change. `foldersFromFilesStructure: true` maps filesystem subdirectories to Grafana folders automatically.

### Alerting Provisioning

```yaml
apiVersion: 1
groups:
  - orgId: 1
    name: service-slos
    folder: SLOs
    interval: 1m
    rules:
      - uid: error-rate-high
        title: Error Rate > 5%
        condition: C
        data:
          - refId: A
            datasourceUid: prometheus-uid
            relativeTimeRange: { from: 600, to: 0 }
            model:
              refId: A
              instant: true
              expr: >-
                sum(rate(http_requests_total{status=~"5.."}[5m]))
                / sum(rate(http_requests_total[5m]))
          - refId: C
            datasourceUid: __expr__
            model:
              refId: C
              type: threshold
              expression: A
              conditions:
                - evaluator: { type: gt, params: [0.05] }
        for: 5m
        labels: { severity: critical }
```

Build the first rule in the UI and use its export function to get the exact `data` block.

Contact points, notification policies, mute timings, and templates can also be provisioned via separate YAML files in `provisioning/alerting/`.

## Git Sync (GA since Grafana 13.0)

- Syncs dashboards and folders in both directions with a Git repository. Works with any Git provider, with richer integration for GitHub, GitHub Enterprise, GitLab, and Bitbucket
- Changes saved in the Grafana UI are committed to the repository or proposed on a branch; changes pushed to Git are pulled in by polling (60 seconds) or webhooks
- Covers dashboards and folders only. Provision alert rules and data sources with files, Terraform, or the API
- **Never run 13.0.0 with Git Sync.** That release was withdrawn because an upgrade could lose Git Sync dashboards. Use 13.0.1 or later

## Breaking Changes in 13.x

| Change | Action |
|--------|--------|
| Unified storage migration runs at startup | Back up the database first. Downgrade is not supported |
| `grafana-cli` and `grafana-server` removed | Use `grafana cli` and `grafana server` in scripts and unit files |
| Image Renderer plugin removed | Run the renderer as a separate service and set `[rendering] server_url`, `callback_url`, and `renderer_token` |
| Data source APIs by numeric ID disabled | Switch to the UID endpoints |
| Legacy `/api` deprecated in favor of `/apis` | Migrate automation before the next major |
| Legacy Alertmanager config endpoints removed or restricted | Use the alerting provisioning API |
| HTTP compression on by default | Remove duplicate compression at the proxy if it causes problems |
| 13.4 annotation table migration (`alert_uid`) | Plan for a longer first startup on large annotation tables |

## Grafana Cloud vs Self-Hosted

| Aspect | Self-Hosted (OSS/Enterprise) | Grafana Cloud |
|---|---|---|
| Management | Full ownership: patching, HA, backups | Fully managed by Grafana Labs |
| Stack | Grafana + Prometheus + Loki + Tempo + Alertmanager + object storage | Bundled LGTM (Loki, Grafana, Tempo, Mimir) stack |
| Scaling | Manual infrastructure work | Elastic; 1B+ active series |
| Retention | Configurable, storage-bound | 13 months metrics, 30 days logs/traces (paid tiers) |
| RBAC | Enterprise license required | Included |
| Cost | OSS free; Enterprise license fee | Usage-based SaaS pricing; free tier available |
| Compliance | Self-managed | SOC 2 Type II, GDPR |

## RBAC

### Built-in Roles

| Role | Capabilities |
|---|---|
| Viewer | View dashboards and alerts |
| Editor | Create/edit dashboards, alerts, playlists |
| Admin | Full org-level admin (users, data sources, plugins) |
| Grafana Admin | Server-level admin |

### Custom Roles (Enterprise/Cloud)

Define roles by combining specific permissions (actions) on specific resources (scopes). Provision via `provisioning/access-control/`.

```yaml
apiVersion: 2
roles:
  - name: custom:sre:oncall
    uid: sre_oncall
    version: 1
    global: true
    displayName: SRE Oncall
    description: Read dashboards and silence alerts
    permissions:
      - action: dashboards:read
        scope: folders:uid:slos
      - action: alert.silences:create
        scope: '*'
```

### RBAC + Folders

Assign roles to teams at the folder level -- team members can only see and edit dashboards in their folder.

### SCIM Integration

Sync users and teams from SAML/OIDC IdP automatically, including group-to-team and group-to-role mappings.

## Folder Organization

Recommended hierarchy:

```
/ (root)
  General/            # catch-all
  Platform/           # infrastructure dashboards
    Kubernetes/
    Networking/
  Services/           # application service dashboards
    api/
    auth/
    payments/
  SLOs/               # SLO/SLA tracking
  Runbooks/           # diagnostic dashboards
  Alerts/             # alerting-related dashboards
```

Use naming conventions: `[Team] Service -- View` (e.g., `Platform Kubernetes -- Nodes`).

## Performance Optimization

**Query optimization:**
- Reduce time range or increase step interval to reduce data points
- Use Prometheus recording rules for expensive aggregations
- Set `Min interval` in panel query options to align with scrape interval
- Set `Max data points` to cap series per panel
- For Loki, use narrow stream selectors; add line filters early before parsers

**Caching:**
- Prometheus/Mimir query result caching (in-memory or Memcached)
- Grafana Enterprise built-in query caching middleware (datasource-level TTL)

**Limits:**
- Avoid more than 30 panels per dashboard
- Avoid high-cardinality variables with thousands of options
- Limit auto-refresh to 30s or longer
- Increase `dataproxy.max_idle_connections` for dashboards with 50+ panels
