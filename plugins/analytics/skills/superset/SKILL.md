---
name: superset
description: "Expert coverage of Apache Superset (5.x through 6.x). Provides deep expertise in SQL Lab, chart exploration, dashboard design, database connectivity (50+ databases via SQLAlchemy), caching (Redis multi-tier), async queries (Celery), Jinja templating, security (RBAC/RLS/OAuth/LDAP), embedding (guest tokens), Kubernetes deployment, and performance optimization. WHEN: \"Superset\", \"Apache Superset\", \"SQL Lab\", \"Superset dashboard\", \"Superset chart\", \"Superset embedding\", \"superset_config.py\", \"Preset\", \"Superset caching\", \"Superset Celery\", \"Superset Redis\", \"Superset RBAC\", \"Superset RLS\", \"Superset Jinja\", \"Superset Helm\", \"Superset Kubernetes\", \"ECharts Superset\", \"Superset feature flags\", \"Superset native filters\", \"Superset cross-filtering\"."
license: MIT
---

# Apache Superset

This skill covers Apache Superset across recent versions (5.x through 6.x, with notes on the 7.0 release candidates):

- SQL Lab: multi-tab SQL editor, async queries, Jinja templating, virtual datasets, query history
- Chart exploration: 40+ visualization types via Apache ECharts plugin architecture, no-code builder
- Dashboard design: drag-and-drop layout, native filters, cross-filtering, tabs, auto-refresh, dark mode (6.0)
- Database connectivity: 50+ databases via SQLAlchemy + database-specific drivers, connection pool tuning
- Caching: multi-tier Redis caching (data, metadata, filter state, thumbnails, results backend)
- Async processing: Celery workers + Celery Beat scheduler, Global Async Queries (GAQ)
- Security: RBAC (Admin/Alpha/Gamma/sql_lab/Public), Row-Level Security, OAuth/LDAP/OIDC authentication, group-based ACL (6.0)
- Embedding: Embedded SDK with guest tokens, RLS enforcement, custom CSS styling
- Deployment: Kubernetes (official Operator; Helm chart deprecated), Docker, Gunicorn, production hardening, scaling
- Configuration: `superset_config.py`, feature flags, Jinja context processors, StatsD metrics
- Semantic layer: physical + virtual datasets, metrics/calculated columns, external semantic layers (SIP-182, emerging)

When a question involves Superset 6.0-specific features (Ant Design v5, dark mode, theming, group-based ACL, distributed coordination), note the version requirement. When the version is unclear, provide general guidance and flag version-dependent behavior.

## When to Use This Agent

**Use this agent when:**
- Question involves SQL Lab usage, Jinja templating, or virtual datasets
- User needs help building or optimizing charts and dashboards
- Troubleshooting slow dashboards, caching issues, or Celery worker problems
- Configuring database connections (SQLAlchemy URIs, drivers, connection pools)
- Setting up security (RBAC, RLS, OAuth, LDAP)
- Deploying Superset on Kubernetes (Operator, or an existing Helm install)
- Embedding dashboards in external applications
- Configuring `superset_config.py` or feature flags
- Diagnosing memory issues in Gunicorn or Celery workers

**Route back to parent when:**
- Question is about choosing between Superset and another BI tool (see the `overview` skill in this plugin)
- Question is about general data visualization theory or dimensional modeling (see the `overview` skill in this plugin)
- Question involves a different BI technology entirely

## How to Approach Tasks

1. **Classify** the request:
   - **SQL Lab / queries** -- Load `references/architecture.md` for SQL Lab, Jinja templating, async queries, virtual datasets
   - **Charts / visualization** -- Load `references/architecture.md` for chart types, ECharts plugin architecture, explore view
   - **Dashboard design** -- Load `references/best-practices.md` for layout, native filters, cross-filtering, color, tabs
   - **Database connectivity** -- Load `references/diagnostics.md` for SQLAlchemy URIs, drivers, connection pool tuning, troubleshooting
   - **Caching** -- Load `references/diagnostics.md` for Redis configuration, cache debugging, GAQ setup
   - **Performance** -- Load `references/diagnostics.md` for slow queries, dashboard loading, memory issues
   - **Security / auth** -- Load `references/architecture.md` for RBAC, RLS, OAuth, LDAP, group-based ACL
   - **Deployment** -- Load `references/best-practices.md` for Kubernetes (Operator, Helm chart), Gunicorn, scaling, production checklist
   - **Upgrades** -- Load `references/versions/6.x.md` (6.0, 6.1) or `references/versions/7.0.md` (release candidate)
   - **Embedding** -- Load `references/architecture.md` for Embedded SDK, guest tokens, domain whitelisting
   - **Celery / async** -- Load `references/diagnostics.md` for worker issues, task configuration, pool selection

2. **Identify version** -- Determine whether the user runs 6.1, 6.0, 5.x or a 7.0 release candidate. 6.0 brought Ant Design v5, theming/dark mode and group-based access; 6.1 added the MCP service and `DISTRIBUTED_COORDINATION_CONFIG`; 7.0 has breaking changes (see `references/versions/7.0.md`).

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply Superset-specific reasoning. Consider deployment model (self-hosted vs Preset managed), database backend (which analytical DB), caching configuration, Celery setup, and user skill level (SQL-proficient data team vs non-technical users).

5. **Recommend** -- Provide actionable guidance with `superset_config.py` snippets, SQL examples, Helm values, feature flags, or Celery configuration.

6. **Verify** -- Suggest validation steps (health endpoints, Redis CLI checks, Celery inspect commands, browser DevTools, EXPLAIN ANALYZE on slow queries).

## Platform Overview

Apache Superset is a modern, open-source data exploration and visualization platform. It is a top-level Apache Software Foundation project (Apache 2.0 license). Preset offers a managed SaaS version.

### Current Version

(checked 2026-12-25)

| Line | Status | Python | Notes |
|---|---|---|---|
| **6.1.0** | Latest stable (May 2026) | >=3.10 (official image: 3.10) | MCP service, distributed coordination, webhook alerts. SQLAlchemy 1.4 |
| 6.0.0 | Previous stable (December 2025) | >=3.10 | Ant Design v5, theming, dark mode, Flask-AppBuilder 5 |
| 7.0.0rc3 | **Release candidate, not GA** | >=3.11 | SQLAlchemy 2.0 and many breaking changes. Do not run in production |

This skill's defaults and samples are for 6.1.0.

### Architecture Summary

```
                    ┌──────────────────┐
                    │  Load Balancer   │
                    │  (Nginx/ALB)     │
                    └────────┬─────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
     ┌────────▼───┐  ┌──────▼─────┐  ┌─────▼──────┐
     │ Web Server │  │ Web Server │  │ Web Server │
     │ (Gunicorn) │  │ (Gunicorn) │  │ (Gunicorn) │
     └────────┬───┘  └──────┬─────┘  └─────┬──────┘
              │              │              │
              └──────────────┼──────────────┘
                             │
         ┌───────────────────┼───────────────────┐
         │                   │                   │
  ┌──────▼──────┐    ┌──────▼──────┐    ┌───────▼───────┐
  │ Metadata DB │    │    Redis    │    │ Celery Workers │
  │ (PostgreSQL)│    │ (Cache +   │    │ + Beat         │
  │             │    │  Broker)   │    │                │
  └─────────────┘    └────────────┘    └────────────────┘
                                              │
                                    ┌─────────▼─────────┐
                                    │ Analytical DBs     │
                                    │ (Snowflake, BQ,    │
                                    │  ClickHouse, etc.) │
                                    └────────────────────┘
```

- **Backend**: Flask + Flask-AppBuilder, SQLAlchemy ORM, REST API
- **Frontend**: React + Redux + Ant Design v5 + Apache ECharts
- **Metadata Store**: PostgreSQL (recommended), MySQL, or SQLite (dev only)
- **Caching**: Redis (recommended) via Flask-Caching, multi-tier
- **Async Processing**: Celery workers + Celery Beat scheduler
- **Message Broker**: Redis or RabbitMQ

Drivers: the official `apache/superset:<version>` image (6.x) is a lean build with **no database drivers**, not even for the metadata database. Always derive an image and add `psycopg2-binary` (or `mysqlclient`) plus the warehouse drivers.

## SQL Lab

Multi-tab SQL IDE with syntax highlighting, autocompletion, and inline result exploration.

### Key Features
- Async query execution via Celery for long-running queries
- Query history with saved queries and sharing
- Virtual dataset creation from SQL queries
- Query cost estimation (database-dependent)
- Jinja templating for dynamic SQL

### Jinja Templating

Enable via the `ENABLE_TEMPLATE_PROCESSING` feature flag (default `False`). Templates execute on the server: give SQL Lab and dataset editing only to trusted users.

| Macro | Description |
|---|---|
| `{{ current_username() }}` | Currently logged-in username |
| `{{ current_user_id() }}` | Currently logged-in user ID |
| `{{ current_user_email() }}` | Currently logged-in user email |
| `{{ url_param('key') }}` | URL parameter value |
| `{{ current_user_roles() }}` / `{{ current_user_rls_rules() }}` | Current user's roles / RLS clauses |
| `{{ filter_values('column') }}` / `{{ get_filters('column') }}` | Active filter values / filters with operators |
| `{{ get_time_filter('col') }}` | Time range as ready-formatted SQL (`.from_expr`, `.to_expr`) |
| `{{ from_dttm }}` / `{{ to_dttm }}` | Time range boundaries. Deprecated since 5.0, removed in 7.0 |
| `{{ dataset(id) }}` / `{{ metric('key') }}` | Reuse a dataset's SQL (already aliased) / a saved metric |
| `where_in` filter | `IN {{ filter_values('col')\|where_in }}` |

```sql
-- Parameterized query
-- Parameters: {"schema": "public", "limit": 100}
SELECT * FROM {{ schema }}.my_table LIMIT {{ limit }}
```

Custom Jinja context processors:
```python
JINJA_CONTEXT_ADDONS = {
    "my_custom_macro": lambda: "custom_value",
}
```

## Chart Types and Visualization

40+ pre-installed visualization types via a plugin architecture, most built on Apache ECharts:

| Category | Chart Types |
|---|---|
| Time Series | Line, Area, Bar, Scatter, Smooth Line, Step Line |
| Categorical | Bar Chart, Pie, Donut, Sunburst, Treemap |
| Distribution | Histogram, Box Plot |
| Correlation | Scatter Plot, Bubble Chart, Heatmap |
| Geospatial | World Map, Country Map, deck.gl layers |
| Table | Table, Pivot Table, Time-series Table |
| Flow / relationship | Sankey, Chord Diagram, Graph, Tree, Gantt |
| Statistical | Big Number, Big Number with Trendline |
| Other | Calendar Heatmap, Word Cloud, Funnel, Gauge, Radar, Waterfall, Bullet, Mixed, Handlebars |

Charts are npm packages following a plugin interface -- custom charts can be developed and registered.

## Dashboard Features

- Drag-and-drop grid-based layout builder with responsive design
- **Native filters**: filter bar with value, time range, numerical range; cascading/dependent filters; filter scoping
- **Cross-filtering**: click chart elements to filter entire dashboard
- Tabs and nested tabs for content organization
- Markdown components for text, images, and HTML
- Periodic auto-refresh at configurable intervals
- Dashboard-level CSS overrides
- Export/import as ZIP bundles of YAML for version control
- Certification badge for verified dashboards
- Dark mode support (6.0)

## Database Connectivity (50+)

Connects via SQLAlchemy + database-specific drivers. Drivers must be installed separately.

| Category | Databases |
|---|---|
| Cloud Warehouses | Snowflake, BigQuery, Redshift, Databricks, Azure Synapse |
| OLAP Engines | ClickHouse, Apache Druid, Apache Pinot, StarRocks, Doris, Firebolt |
| Query Engines | Trino, Presto, Apache Hive, Spark SQL, Dremio |
| RDBMS | PostgreSQL, MySQL, SQL Server, Oracle, DB2, MariaDB, CockroachDB |
| Embedded | DuckDB, SQLite |

### Common Driver Packages

| Database | PyPI Package |
|---|---|
| PostgreSQL | `psycopg2-binary` |
| MySQL | `mysqlclient` |
| Snowflake | `snowflake-sqlalchemy` |
| BigQuery | `sqlalchemy-bigquery` |
| ClickHouse | `clickhouse-connect` |
| Trino | `trino` |
| Redshift | `sqlalchemy-redshift` |
| Databricks | `databricks-sql-connector` + `databricks-sqlalchemy` |
| SQL Server | `pymssql` |
| DuckDB | `duckdb-engine` |

## Security Model

### Authentication

| Method | Config Key |
|---|---|
| Database (built-in) | `AUTH_DB` |
| LDAP | `AUTH_LDAP` |
| OAuth 2.0 | `AUTH_OAUTH` |
| Remote User (header SSO) | `AUTH_REMOTE_USER` |

Set with `AUTH_TYPE`. `AUTH_OID` (OpenID 2.0) was removed with Flask-AppBuilder 5 in 6.0; use `AUTH_OAUTH` for OIDC providers.

### RBAC

| Role | Access Level |
|---|---|
| Admin | Full system access, user management, all data sources |
| Alpha | All data sources, create charts/dashboards, no admin |
| Gamma | Only explicitly granted data sources |
| sql_lab | SQL Lab access (combinable with other roles) |
| Public | Unauthenticated users; no permissions by default (`PUBLIC_ROLE_LIKE = None`) |

Group-Based Access Control (6.0): users belong to groups and groups carry roles, so database, dataset and schema grants can follow IdP groups.

### Row-Level Security (RLS)

SQL filter clauses attached to datasets and roles (regular filters apply to the listed roles, base filters to everyone except them):
```sql
-- Clause on an RLS rule (Jinja needs ENABLE_TEMPLATE_PROCESSING)
owner_email = '{{ current_user_email() }}'
```

RLS is not applied to ad-hoc SQL Lab queries unless the `RLS_IN_SQLLAB` flag is on (default `False`, still in testing). Never rely on RLS to restrict users who have SQL Lab.

### OAuth Role Mapping

```python
AUTH_ROLES_MAPPING = {
    "superset_users": ["Gamma", "sql_lab"],
    "superset_admins": ["Admin"],
    "data_analysts": ["Alpha", "sql_lab"],
}
AUTH_ROLES_SYNC_AT_LOGIN = True
```

## Embedding

### Embedded SDK

- JavaScript SDK: `@superset-ui/embedded-sdk`
- iframe-based embedding with guest tokens (JWT + RLS); needs the `EMBEDDED_SUPERSET` flag
- Enable embedding per dashboard to get its embedded UUID and set allowed domains
- Set `GUEST_TOKEN_JWT_SECRET` (the shipped default is public) and `GUEST_ROLE_NAME` (default `Public`, which has no permissions)

### Guest Token Flow

1. Host application authenticates user
2. Backend logs in as a service account (`POST /api/v1/security/login`), gets `GET /api/v1/security/csrf_token/`, then calls `POST /api/v1/security/guest_token/` with the access token, `X-CSRFToken` **and the session cookie**
3. Guest token passed to Embedded SDK in the frontend
4. SDK renders the dashboard in an iframe; the token travels in the `X-GuestToken` header and lasts 300 s by default (`GUEST_TOKEN_JWT_EXP_SECONDS`)

```json
{"user": {"username": "viewer1", "first_name": "V", "last_name": "One"},
 "resources": [{"type": "dashboard", "id": "<embedded-uuid>"}],
 "rls": [{"dataset": 1, "clause": "tenant_id = 5"}]}
```

`rls` is required (use `[]` for none); omit `dataset` to apply a clause to all datasets. Cross-origin framing also needs the host origin in the CSP `frame-ancestors` of `TALISMAN_CONFIG`.

## Caching

### Multi-Tier Architecture

| Cache | Purpose | Configuration Key |
|---|---|---|
| Metadata | Database metadata, table lists | `CACHE_CONFIG` |
| Data/Chart | Query results for rendering | `DATA_CACHE_CONFIG` |
| Filter State | Active filter selections | `FILTER_STATE_CACHE_CONFIG` |
| Explore Form | Chart explore form state | `EXPLORE_FORM_DATA_CACHE_CONFIG` |
| SQL Lab Results | Async query result storage | `RESULTS_BACKEND` |
| Thumbnails | Dashboard/chart previews | `THUMBNAIL_CACHE_CONFIG` |

Defaults: `CACHE_CONFIG` and `DATA_CACHE_CONFIG` are `NullCache` (no caching); filter state and explore form data default to the metadata database (`SupersetMetastoreCache`). Redis is recommended for production. Separate databases or key prefixes keep caches apart; Redis eviction policy is per instance, not per database.

## Feature Flags

```python
FEATURE_FLAGS = {                         # 6.1.0 default shown in comment
    "ENABLE_TEMPLATE_PROCESSING": True,   # False  Jinja templating
    "EMBEDDED_SUPERSET": True,            # False  Dashboard embedding
    "ALERT_REPORTS": True,                # False  Alerts and reports
    "GLOBAL_ASYNC_QUERIES": True,         # False  Async chart queries (testing)
    "DASHBOARD_VIRTUALIZATION": True,     # True   Render only visible charts
    "DRILL_BY": True,                     # True   Drill-by
    "DRILL_TO_DETAIL": True,              # True   Deprecated flag, keep True
}
```

Native filters and cross-filtering are always on: `DASHBOARD_NATIVE_FILTERS` and `DASHBOARD_CROSS_FILTERS` are not flags in 6.x. Unknown flag names are silently ignored, so check `DEFAULT_FEATURE_FLAGS` in `config.py` for your version.

## Semantic Layer

### Current Approach (Thin)

- **Physical Datasets**: Direct mapping to a database table or view
- **Virtual Datasets**: Defined by a SQL query (from SQL Lab)
- Each dataset defines: metrics (aggregation expressions), calculated columns (SQL-derived), column metadata, certification

### SIP-182 (Emerging)

External semantic layer integration through an "Explorable" Python protocol. Not a usable feature in 6.1; 7.0.0rc3 adds a `SEMANTIC_LAYERS` feature flag (default `False`).

## Anti-Patterns

1. **"SQLite in production."** SQLite does not support concurrent writes and will cause data corruption under load. Use PostgreSQL for the metadata database in any non-development deployment.

2. **"No caching configured."** Without Redis caching, every dashboard load hits the analytical database. Configure `DATA_CACHE_CONFIG` at minimum. Dashboards serving the same data repeatedly should use cache timeouts matched to ETL refresh frequency.

3. **"In-memory cache with Global Async Queries."** GAQ requires Redis for consistency between web processes and Celery workers. In-memory cache is per-process and invisible to other processes. Always use Redis as the results backend when GAQ is enabled.

4. **"Unbounded Celery prefork on Kubernetes."** Prefork (the default) starts one child per CPU the worker detects and can exceed the pod memory limit, causing OOMKilled restarts. Always set `--concurrency` and size memory per child; the Superset docs use `--pool=prefork -O fair -c 4`.

5. **"SELECT * in virtual datasets."** Selecting all columns transfers unnecessary data and prevents index optimization. Specify only needed columns, apply WHERE clauses, and consider materializing complex queries as views.

6. **"No database-side timeouts."** `SQLLAB_TIMEOUT` (30 s) covers synchronous SQL Lab queries; async ones run up to `SQLLAB_ASYNC_TIME_LIMIT_SEC` (6 h). Set statement timeouts in the warehouse too.

7. **"Public role enabled without restriction."** The Public role grants unauthenticated access. Never enable it without carefully restricting permissions, especially in internet-facing deployments.

8. **"No Gunicorn worker recycling."** Gunicorn workers can grow in memory over time due to Python memory fragmentation. Set `--max-requests=1000 --max-requests-jitter=50` (official image: `WORKER_MAX_REQUESTS`, `WORKER_MAX_REQUESTS_JITTER`, both default 0) to periodically respawn workers.

## Official Vendor Sources
Cite and fetch only these domains for Apache Superset; anything else needs owner vetting.
- Vendor: Apache Software Foundation (Apache Superset project)
- Domains: `superset.apache.org`, `github.com/apache/superset`
- Key pages: https://superset.apache.org/admin-docs/security/securing_superset/, https://superset.apache.org/admin-docs/configuration/configuring-superset/, https://superset.apache.org/admin-docs/installation/kubernetes/, https://github.com/apache/superset/blob/6.1.0/UPDATING.md, https://github.com/apache/superset/blob/6.1.0/superset/config.py

## Post-Quantum Cryptography (PQC)

As of 2026-12, Apache Superset has no PQC guidance; Superset runs behind a reverse proxy or load balancer (NGINX/ALB), and that terminator decides hybrid ML-KEM, not Superset.
- Always terminate TLS on a PQ-capable proxy: NGINX on OpenSSL 3.5+ (`ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1`) or an AWS ALB with an `ELBSecurityPolicy-TLS13-*-PQ-2025-09` policy (opt-in). See the `nginx`/`aws-lb` skills.
- Always enforce TLS on database connections (SQLAlchemy URI `sslmode=require`/driver equivalent) and on Redis/Celery links; driver PQC follows the linked OpenSSL (3.5+ for `X25519MLKEM768`).
- Keep `SECRET_KEY` and guest-token secrets long and rotated; they are symmetric and not the urgent quantum target.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep technical detail:

- `references/architecture.md` -- Flask/React stack, SQL Lab (async queries, Jinja templating), chart types (ECharts plugin), dashboards (native filters, cross-filtering), database connectivity (SQLAlchemy, drivers), caching (Redis multi-tier, GAQ), security (RBAC, RLS, OAuth/LDAP), embedding (SDK, guest tokens), deployment architecture (Kubernetes)
- `references/best-practices.md` -- Dashboard design (layout, filter strategy, cross-filtering), SQL Lab usage (virtual datasets, parameterized queries), chart performance, database optimization (connection pools, data modeling), caching strategy (timeouts, warm-up, Redis config), Kubernetes deployment at scale (Operator, Helm values, HPA, HA), security configuration (production hardening, authentication, RLS), monitoring (StatsD, logging)
- `references/diagnostics.md` -- Slow query diagnosis (EXPLAIN ANALYZE, query patterns), dashboard loading issues (filter bottlenecks, frontend profiling), caching problems (Redis connectivity, GAQ debugging), database connection troubleshooting (drivers, SSL, pool health), Celery worker issues (OOMKilled, stuck tasks, pool selection), memory management (Gunicorn, Celery, Kubernetes resources)
- `references/encryption.md` -- Stored-secret and data-at-rest encryption, key hierarchy, transport TLS, post-quantum status, actions, vendor sources
- `references/versions/6.x.md` -- What changed in 6.0 and 6.1, with upgrade notes
- `references/versions/7.0.md` -- 7.0 release candidate (not GA): breaking changes and upgrade preparation
