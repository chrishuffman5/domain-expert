# Apache Superset Platform Architecture

## Core Architecture Components

### Backend: Flask Application

Superset's backend is a Python application built on **Flask** and **Flask-AppBuilder (FAB)**. FAB provides the foundational application framework including authentication, user management, permissions, and roles.

Key backend components:

- **Flask Application Server**: Serves the API layer and handles business logic
- **SQLAlchemy ORM**: Provides database abstraction for both the metadata store and connected analytical databases
- **Marshmallow**: Handles serialization/deserialization of API data
- **Flask-Caching**: Manages multi-tier caching for queries, charts, and metadata
- **Flask-Migrate (Alembic)**: Manages metadata database schema migrations

The backend exposes a comprehensive REST API that the React frontend consumes.

### Frontend: React Application

The frontend is a single-page application (SPA) built with:

- **React**: Core UI framework
- **Redux**: State management
- **Ant Design (v5 as of 6.0)**: UI component library
- **Apache ECharts**: Primary charting library (deck.gl remains for geospatial layers)
- **Webpack**: Module bundling and build system

The frontend is compiled as static assets and served by the Flask backend or a reverse proxy (Nginx).

### Metadata Database

Superset requires a metadata database to store dashboard/chart definitions, database connection configurations, user accounts/roles/permissions, saved queries, annotation layers, and CSS templates.

Supported: **PostgreSQL** (recommended for production), **MySQL**, and **SQLite** (development only -- no concurrent writes).

## SQL Lab

SQL Lab is Superset's integrated SQL IDE providing:

- **Multi-tab query editor** with syntax highlighting and autocompletion
- **Query execution** against any connected database
- **Query history** with saved queries and sharing
- **Result preview** with inline data exploration
- **Async query execution** via Celery for long-running queries
- **Query cost estimation** (supported databases)
- **Virtual dataset creation** from SQL queries
- **Parameter support** via Jinja templating (`ENABLE_TEMPLATE_PROCESSING`)

SQL Lab supports both synchronous and asynchronous query modes. When async is enabled, queries are dispatched to Celery workers and results are stored in a configurable results backend.

### Jinja Templating

Superset supports **Jinja2 templating** in SQL queries, enabling dynamic and parameterized SQL. Must be enabled via the `ENABLE_TEMPLATE_PROCESSING` feature flag.

**Built-in Macros:**

| Macro | Description |
|---|---|
| `{{ current_username() }}` | Currently logged-in username |
| `{{ current_user_id() }}` | Currently logged-in user ID |
| `{{ current_user_email() }}` | Currently logged-in user email |
| `{{ url_param('key') }}` | URL parameter value |
| `{{ current_user_roles() }}` | Current user's role names |
| `{{ current_user_rls_rules() }}` | RLS clauses applying to the current user |
| `{{ cache_key_wrapper('value') }}` | Add a value to the query cache key |
| `{{ filter_values('column') }}` | Active filter values for a column |
| `{{ get_filters('column') }}` | Active filters with operators |
| `{{ get_time_filter('col') }}` | Time range as SQL expressions (`.from_expr`, `.to_expr`; do not quote) |
| `{{ dataset(id) }}` | SQL of a dataset, already wrapped and aliased |
| `{{ metric('key', dataset_id) }}` | SQL of a saved metric |
| `{{ from_dttm }}` / `{{ to_dttm }}` | Time range bounds. Deprecated since 5.0 (use `get_time_filter`), removed in 7.0 |
| `{{ columns }}`, `{{ metrics }}`, `{{ groupby }}` | Requested columns/metrics in virtual datasets (`groupby` deprecated) |

`from_dttm`, `to_dttm`, `columns` and similar exist only when a chart or dashboard supplies them; in plain SQL Lab they are undefined and the query fails.

**Parameter Support:**

```sql
-- Parameters: {"schema": "public", "limit": 100}
SELECT * FROM {{ schema }}.my_table LIMIT {{ limit }}
```

**Custom Jinja Context:**

```python
JINJA_CONTEXT_ADDONS = {
    "my_custom_macro": lambda: "custom_value",
}
```

## Chart Types and Visualization

Superset ships with **40+ pre-installed visualization types** via a plugin architecture. The primary charting engine is **Apache ECharts**.

### Chart Categories

| Category | Chart Types |
|---|---|
| **Time Series** | Line, Area, Bar, Scatter, Smooth Line, Step Line |
| **Categorical** | Bar Chart, Pie, Donut, Sunburst, Treemap |
| **Distribution** | Histogram, Box Plot |
| **Correlation** | Scatter Plot, Bubble Chart, Heatmap |
| **Geospatial** | World Map, Country Map, deck.gl layers (Arc, Hex, Path, Polygon, Scatter, Grid, Heatmap, Contour) |
| **Table** | Table, Pivot Table, Time-series Table |
| **Flow / relationship** | Sankey, Chord Diagram, Graph, Tree, Gantt |
| **Composition** | Treemap, Sunburst, Partition |
| **Statistical** | Big Number, Big Number with Trendline |
| **Text/Markup** | Handlebars (Markdown is a dashboard component, not a chart) |
| **Other** | Calendar Heatmap, Word Cloud, Funnel, Gauge, Radar, Waterfall, Bullet, Mixed Timeseries |

### Plugin Architecture

Charts are implemented as **npm packages** following a plugin interface:
- Custom chart development and registration
- Third-party visualization plugins
- Theme-level ECharts overrides, global or per chart type (`echartsOptionsOverrides`, `echartsOptionsOverridesByChartType`, 6.0+)

## Dashboards

Dashboards are composed of charts/slices, filters, tabs, markdown, dividers, and headers.

### Features

- **Drag-and-drop layout builder** with responsive grid
- **Native filters** with cascading, dependent, and time-range filters
- **Cross-filtering**: Click on a chart element to filter the entire dashboard
- **Periodic refresh**: Auto-refresh at configurable intervals
- **Dashboard-level caching** with warm-up support
- **Embedding**: Embed in external applications via iframe with guest tokens
- **Export/Import**: ZIP bundles of YAML (UI, API, `superset export-dashboards` / `import-dashboards`)
- **Dark mode support** (6.0): Full dark theme across all visualizations
- **Tabs and nested tabs** for content organization
- **Markdown components** for text, images, and HTML
- **Dashboard-level CSS overrides**

### Native Filters

- Dashboard-level filter bar with persistent state
- Filter types: value, time range, time column, time grain, numerical range
- Cascading/dependent filters (filter B depends on filter A selection)
- Cross-filtering: click on chart elements to filter the entire dashboard
- Pre-filter data with SQL expressions
- Scope control: apply filters to specific charts or tabs

## Database Connectivity

Superset connects to analytical databases via **SQLAlchemy** (1.4 in 6.x) and database-specific drivers. The 6.x release image ships no drivers, so add them in a derived image.

### Supported Databases (50+)

| Category | Databases |
|---|---|
| **Cloud Warehouses** | Snowflake, BigQuery, Redshift, Databricks, Azure Synapse |
| **OLAP/Analytical** | ClickHouse, Apache Druid, Apache Pinot, StarRocks, Doris, Firebolt |
| **SQL Engines** | Trino, Presto, Apache Hive, Spark SQL, Dremio |
| **RDBMS** | PostgreSQL, MySQL, SQL Server, Oracle, DB2, MariaDB, CockroachDB |
| **Embedded** | DuckDB, SQLite |
| **Search/NoSQL** | Elasticsearch, Apache Kylin |
| **Files / sheets** | Google Sheets (via Shillelagh); CSV, Excel and columnar files are uploaded into a database |

### Connection Configuration

Each database connection is configured with:
- SQLAlchemy URI (connection string): `dialect+driver://user:password@host:port/database`
- Optional SSH tunnel parameters (`SSH_TUNNELING` flag, default `False`)
- Schema-level permissions
- Query cost estimation settings
- Async query support toggle
- Engine parameters (`engine_params.connect_args` in Extra). Superset opens analytical connections with SQLAlchemy `NullPool`, so `pool_size`, `max_overflow` and `pool_timeout` are rejected
- Impersonation configuration

### Common Driver Packages

| Database | PyPI Package |
|---|---|
| PostgreSQL | `psycopg2-binary` or `psycopg2` |
| MySQL | `mysqlclient` or `PyMySQL` |
| Snowflake | `snowflake-sqlalchemy` |
| BigQuery | `sqlalchemy-bigquery` |
| ClickHouse | `clickhouse-connect` |
| Trino | `trino` |
| Presto | `pyhive` |
| Redshift | `sqlalchemy-redshift` |
| Databricks | `databricks-sql-connector` + `databricks-sqlalchemy` |
| SQL Server | `pymssql` |
| Oracle | `cx_Oracle` (the 6.x `oracle` extra) |
| DuckDB | `duckdb-engine` |

## Caching Layer

Superset implements a **multi-tier caching architecture** using Flask-Caching.

### Cache Types

| Cache | Purpose | Configuration Key |
|---|---|---|
| **Metadata Cache** | Database metadata, table lists, schema info | `CACHE_CONFIG` |
| **Data/Chart Cache** | Query results for chart rendering | `DATA_CACHE_CONFIG` |
| **Dashboard Filter State** | Active filter selections | `FILTER_STATE_CACHE_CONFIG` |
| **Explore Form Data** | Chart explore form state | `EXPLORE_FORM_DATA_CACHE_CONFIG` |
| **SQL Lab Results** | Async query result storage | `RESULTS_BACKEND` |
| **Thumbnail Cache** | Dashboard/chart preview thumbnails | `THUMBNAIL_CACHE_CONFIG` |

### Cache Backends

- **Redis** (recommended for production): Most common, supports distributed deployments
- **Memcached**: Alternative in-memory cache
- **FileSystem**: Local file-based caching
- **SupersetMetastoreCache**: Metadata database; default for filter state and explore form data
- **SimpleCache**: In-memory, single-process only (development)
- **S3**: For SQL Lab result storage (`RESULTS_BACKEND`, needs a cachelib-compatible S3 class)

### Cache Warm-Up

Superset supports scheduled cache warm-up to pre-populate dashboard caches, typically run via Celery beat:

```python
# Inside CeleryConfig; needs "superset.tasks.cache" in imports
beat_schedule = {
    "cache-warmup": {
        "task": "cache-warmup",
        "schedule": crontab(minute=0, hour=6),
        "kwargs": {
            "strategy_name": "top_n_dashboards",
            "top_n": 10,
            "since": "7 days ago",
        },
    },
}
```

## Async Queries with Celery

Superset uses **Celery** for asynchronous task processing.

### Components

- **Celery Workers**: Execute async tasks (queries, reports, alerts, thumbnails)
- **Celery Beat**: Cron-based task scheduler
- **Message Broker**: Redis or RabbitMQ
- **Results backends**: Celery `result_backend` for task state; `RESULTS_BACKEND` for SQL Lab result sets

### Task Types

- Async SQL Lab queries (long-running queries dispatched to workers)
- Report scheduling (dashboard/chart snapshots via email or Slack)
- Alert monitoring (SQL-based data alerts)
- Cache warm-up (periodic cache pre-population)
- Thumbnail generation (preview images)
- Log pruning (cleanup of query and access logs)

### Celery Configuration

```python
from celery.schedules import crontab

class CeleryConfig:
    broker_url = "redis://redis:6379/0"
    result_backend = "redis://redis:6379/1"
    imports = (
        "superset.sql_lab",
        "superset.tasks.scheduler",
        "superset.tasks.thumbnails",
        "superset.tasks.cache",
        "superset.tasks.slack",
    )
    task_annotations = {
        "sql_lab.get_sql_results": {"rate_limit": "100/s"},
    }
    beat_schedule = {
        "reports.scheduler": {
            "task": "reports.scheduler",
            "schedule": crontab(minute="*", hour="*"),
        },
        "reports.prune_log": {
            "task": "reports.prune_log",
            "schedule": crontab(minute=0, hour=0),
        },
    }

CELERY_CONFIG = CeleryConfig
```

Defining your own class replaces the built-in one (which uses SQLite as broker), so keep every import and schedule you need. Other built-in pruning tasks to schedule: `prune_query`, `prune_logs`, `prune_tasks`.

### Global Async Queries (GAQ)

GAQ enables async chart rendering on dashboards (not just SQL Lab). In 6.x:
- Requires Redis and Celery workers; still marked "testing"
- `GLOBAL_ASYNC_QUERIES_TRANSPORT` is `"polling"` by default; `"ws"` adds the `superset-websocket` Node server
- Set `GLOBAL_ASYNC_QUERIES_CACHE_BACKEND` (Redis) and a `GLOBAL_ASYNC_QUERIES_JWT_SECRET` of at least 32 bytes
- Enable via the `GLOBAL_ASYNC_QUERIES` feature flag

7.0 replaces this mechanism and removes these settings; see `versions/7.0.md`.

## Security Model

### Authentication Methods

| Method | Config Key | Description |
|---|---|---|
| Database | `AUTH_DB` | Built-in username/password (default) |
| LDAP | `AUTH_LDAP` | LDAP/Active Directory integration |
| OAuth 2.0 | `AUTH_OAUTH` | OAuth providers (Google, GitHub, Microsoft Entra ID, Okta, Keycloak) |
| Remote User | `AUTH_REMOTE_USER` | Header-based SSO (behind a proxy) |

OIDC providers are configured through `AUTH_OAUTH`; the old `AUTH_OID` type is gone since 6.0.

### RBAC

| Role | Access Level |
|---|---|
| **Admin** | Full system access, user management, all data sources |
| **Alpha** | All data sources, create charts/dashboards, no admin |
| **Gamma** | Only explicitly granted data sources |
| **sql_lab** | SQL Lab access (combinable with other roles) |
| **Public** | Unauthenticated users; no permissions by default |

**Group-Based Access Control** (6.0): Assign roles to user groups; members inherit the roles' database, dataset and schema grants.

### Row-Level Security (RLS)

SQL filter clauses attached to datasets and roles to restrict data visibility:
```sql
owner_email = '{{ current_user_email() }}'
```

SQL Lab queries are only filtered with the `RLS_IN_SQLLAB` flag (default `False`, testing).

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

- JavaScript SDK (`@superset-ui/embedded-sdk`) for iframe-based embedding
- Guest tokens with configurable permissions and Row-Level Security
- Custom styling via CSS overrides
- Domain allow-list per dashboard (checked against the Referer of the embedded page); flag `EMBEDDED_SUPERSET`

### Embedding Architecture

```
+-------------------+     +------------------+     +------------------+
| Host Application  |---->| Superset Backend |---->| Guest Token      |
| (Your App)        |     | (Flask API)      |     | (JWT + RLS)      |
+-------------------+     +------------------+     +------------------+
        |                                                   |
        v                                                   v
+-------------------+                              +------------------+
| Embedded iframe   |<-----------------------------|  Superset        |
| (Superset SDK)    |                              |  Dashboard       |
+-------------------+                              +------------------+
```

### REST API

- Comprehensive REST API for programmatic access
- CRUD operations for dashboards, charts, datasets, databases
- Query execution API
- Thumbnail generation API
- Export/import via API

## Deployment Architecture (Production)

### Kubernetes Deployment

(checked 2026-12-25)

- The **Apache Superset Kubernetes Operator** is the officially supported path for new deployments. Its API is `v1alpha1` (kind `Superset`, group `superset.apache.org`), so CRDs may still change between releases.
- The **Helm chart** (`helm/superset`) is **deprecated**. Keep existing installs working and plan a migration.

Workloads in a full deployment:

1. **Web server** (Gunicorn): Flask app and API
2. **Celery worker(s)**: async tasks
3. **Celery Beat**: scheduler (Helm: off by default; needed for alerts/reports)
4. **WebSocket server** (Node.js): only for GAQ with `ws` transport (Helm: off by default)
5. **Init job**: `superset db upgrade`, `superset fab create-admin`, `superset init`

### Distributed Coordination (6.1)

- Configured with `DISTRIBUTED_COORDINATION_CONFIG` (default `None`)
- **Distributed locking via Redis**: Moves lock operations from metadata database to Redis
- **Real-time event notifications**: Pub/sub messaging for task abort and completion

## Semantic Layer

### Current Approach (Thin)

Two dataset types:
- **Physical Datasets**: Direct mapping to a database table or view
- **Virtual Datasets**: Defined by a SQL query (from SQL Lab)

Each dataset defines metrics (aggregation expressions), calculated columns (SQL-derived), column metadata (types, descriptions, groupability, filterability), and certification status.

### SIP-182 (Emerging)

- "Explorable" Python protocol for external semantic layer integration
- New connection class for semantic layers and data modeling systems
- Not usable in 6.1; 7.0.0rc3 has a `SEMANTIC_LAYERS` flag (default `False`)

## Superset 6.0 Key Features

### Design System Overhaul (Ant Design v5)
- Modern UI component refresh across the entire application
- Consistent design language and interaction patterns
- Improved accessibility and responsiveness

### Theming Architecture and Dark Mode
- Semantic token system replacing hardcoded colors
- Theme management UI: create, edit, import, export, apply
- System-wide or per-dashboard themes
- Dark theme via `THEME_DARK`; admins manage themes in the UI (`ENABLE_UI_THEME_ADMINISTRATION`, default `True`)

### URL Prefix Deployment
- Deploy at paths like `/analytics` with `SUPERSET_APP_ROOT` or `APPLICATION_ROOT`
- Critical for reverse proxy deployments and multi-tenant setups

### Hierarchical Folder System for Datasets
- Organize metrics and columns into logical groups within Explore view
- Behind the `DATASET_FOLDERS` flag (default `False`, still in development in 6.1)

### Group-Based Access Control
- Assign roles to user groups
- Group-based access for databases, datasources, and schemas
- Integrates with external identity providers (LDAP/OAuth group mappings)

## Alerting and Reporting

### Scheduled Reports
- Schedule dashboard or chart snapshots via email or Slack (flag `ALERT_REPORTS`, default `False`)
- Screenshots need a headless browser (Playwright or a webdriver), which the lean release image does not include
- Cron-based scheduling via Celery Beat
- PDF, PNG, or CSV attachment formats
- Owner and recipient management

### Data Alerts
- SQL-based alert conditions
- Threshold monitoring with configurable operators
- Notification channels: email, Slack, webhook (6.1, `ALERT_REPORT_WEBHOOK` flag)
- Alert history and log tracking
