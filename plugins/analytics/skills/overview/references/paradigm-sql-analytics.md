# Paradigm: SQL-Native Analytics

When and why to choose SQL-first analytics tools. Covers DuckDB, Apache Superset, and Metabase.

## What Defines SQL-Native Analytics

SQL-native analytics tools put SQL at the center of the workflow. Users write or generate SQL queries against databases, warehouses, or files, and the tool handles visualization, sharing, and basic governance. There is no proprietary semantic layer or modeling language -- the SQL query IS the analysis.

Key characteristics:
- **SQL-first** -- The primary interface is a SQL editor or a point-and-click abstraction that generates SQL
- **Lightweight deployment** -- Minimal infrastructure compared to enterprise BI (often a single container or embedded library)
- **Open-source** -- Apache 2.0, AGPL, or MIT licensing; no per-user fees for core functionality
- **Database-agnostic** -- Connect to many databases through SQLAlchemy dialects (Superset) or built-in and partner drivers (Metabase)
- **Data-team oriented** -- Designed for analysts and engineers who are comfortable with SQL, not business users who need drag-and-drop

## Choose SQL-Native Analytics When

- **The team writes SQL fluently** -- Data engineers, analytics engineers, and data analysts who think in SQL. The tool should accelerate their workflow, not replace it with a proprietary abstraction.
- **Budget constrains licensing** -- Zero per-user licensing cost for open-source tools. The cost is operational (hosting, maintenance, upgrades) rather than per-seat.
- **The use case is ad-hoc exploration** -- "Let me query this and see what's there" before building a formal dashboard. SQL Lab (Superset) and Questions (Metabase) excel at rapid exploration.
- **Embedding is a product requirement** -- Metabase and Superset both offer embedding APIs for white-label analytics inside SaaS products, at a fraction of Power BI Embedded or Tableau Embedded cost.
- **The data stack is modern and SQL-based** -- dbt + Snowflake/BigQuery/Redshift + a SQL-native BI tool is a cohesive, SQL-everywhere architecture.

## Avoid SQL-Native Analytics When

- **Business users need self-service** -- Non-technical users cannot write SQL. Enterprise BI tools with drag-and-drop interfaces (Power BI, Tableau) serve this audience better.
- **Governed metrics are a hard requirement** -- Semantic layers here are light: Superset defines metrics per dataset, Metabase has models, metrics and a curated Library (paid plans). For strict governance use the dbt Semantic Layer upstream, or a tool with a full semantic layer (Looker, Power BI).
- **Enterprise security integration is needed** -- Open-source Superset includes OAuth, LDAP, role-based access and row-level security. Open-source Metabase has LDAP and Google sign-in only; SAML/JWT/SCIM, row and column security and auditing need Pro or Enterprise.
- **Thousands of concurrent dashboard viewers** -- SQL-native tools query the database on every dashboard load (limited caching). Enterprise BI tools with in-memory models handle concurrent reads more efficiently.

## Technology Comparison Within This Paradigm

| Feature | DuckDB | Apache Superset | Metabase |
|---|---|---|---|
| **Category** | Embedded query engine | Full BI platform (dashboards + SQL Lab) | Simple BI platform (questions + dashboards) |
| **Query interface** | CLI, Python, R, JDBC, ODBC | SQL Lab (browser-based SQL editor) | Question builder (point-and-click) + SQL mode |
| **Visualization** | None built-in (use with Jupyter, Observable, BI tools) | ECharts-based charts, dashboard builder | Built-in charts plus custom visualizations, dashboard builder |
| **Data sources** | Parquet, CSV, JSON, SQLite, PostgreSQL, MySQL, S3 | Databases with a SQLAlchemy dialect (install the driver yourself) | Databases with a Metabase driver (official, partner or community) |
| **Semantic layer** | None (raw SQL) | Metrics and calculated columns per dataset | Models, metrics, segments, measures (Data Studio) |
| **Caching** | No query result cache; keeps file data in memory | Configurable cache (Redis-backed) | Query results cached in the application database |
| **Embedding** | N/A (library, not a server) | Embedded SDK with guest tokens (open source) | Guest embeds (all plans); SSO embedding (Pro/Enterprise) |
| **Authentication** | N/A | OAuth/OIDC, LDAP, database auth | LDAP and Google (all plans); SAML, JWT, SCIM (Pro/Enterprise) |
| **Deployment** | pip install / library import (zero infrastructure) | Docker, Kubernetes (operator; the Helm chart is deprecated), Preset (managed) | Docker, JAR file, Metabase Cloud (managed) |
| **Licensing** | MIT | Apache 2.0 | AGPL / Commercial (Pro, Enterprise) |
| **Best for** | Local analytics, Parquet/CSV analysis, data science pipelines | Technical teams needing full-featured open-source BI | Small teams wanting simple BI with minimal setup |

## Common Patterns

### DuckDB: In-Process Analytics Engine

DuckDB is not a BI tool -- it is an embedded columnar query engine. Its role in the analytics stack is as the query layer beneath a visualization tool or notebook.

**Typical usage patterns:**
- Analyst runs DuckDB in a Jupyter notebook to query Parquet files on S3
- Data pipeline uses DuckDB to transform CSVs before loading into a warehouse
- CLI-based ad-hoc exploration: `duckdb -c "SELECT * FROM 'sales_2026.parquet' LIMIT 10"`
- Application embeds DuckDB for in-app analytics without a database server

**Cross-reference:** DuckDB's core engine coverage lives in the database plugin's `duckdb` skill. This analytics plugin's `duckdb` skill focuses on DuckDB as a query engine for BI/analytical workloads; the database plugin covers DuckDB as a database technology (storage, extensions, SQL dialect).

### Superset: Full-Featured Open-Source BI

**Deployment architecture:**
- Web application (Flask + React) backed by a metadata database (PostgreSQL or MySQL)
- Celery workers for async queries and scheduled reports
- Redis for caching and Celery broker
- Connects to analytical databases via SQLAlchemy

**SQL Lab workflow:**
1. Write SQL in SQL Lab (browser-based editor with autocomplete, syntax highlighting)
2. Execute against connected database (BigQuery, Snowflake, PostgreSQL, ClickHouse, etc.)
3. Explore results, save as a dataset
4. Build visualizations from saved datasets
5. Assemble dashboards from visualizations
6. Share dashboards via URL or embedding

**Jinja templating in queries:**
```sql
{% set tf = get_time_filter('sale_date') %}
SELECT *
FROM sales
WHERE 1 = 1
  {% if tf.from_expr %} AND sale_date >= {{ tf.from_expr }} {% endif %}
  {% if tf.to_expr %} AND sale_date < {{ tf.to_expr }} {% endif %}
  {% if filter_values('region') %}
  AND region IN {{ filter_values('region') | where_in }}
  {% endif %}
```

**Limitations to know:**
- Metrics are defined per dataset, not shared across datasets. Conflicting metric definitions across dashboards are common without team discipline.
- Visualization options are good but not as rich as Tableau or Power BI.
- Role-based access and row-level security are included, but row-level rules do not apply in SQL Lab by default.
- Operational overhead: requires PostgreSQL/MySQL, Redis, Celery, and the web app itself.

### Metabase: Simple BI for Everyone

**Deployment architecture:**
- Single JAR file or Docker container backed by H2 (embedded) or PostgreSQL/MySQL (production)
- No additional services required for basic use (no Redis, no Celery)
- Managed option: Metabase Cloud

**Question-based workflow:**
1. Create a "question" via the visual query builder (no SQL required) or native SQL
2. Questions produce results that can be visualized as charts
3. Group questions into dashboards with filters and interactivity
4. Share dashboards via URL, email subscriptions, or embedding

**Embedding pattern:**
```javascript
// Server-side: sign a guest embed token
const token = jwt.sign(
  {
    resource: { dashboard: 42 },
    params: { customer_id: currentUser.customerId },
    exp: Math.round(Date.now() / 1000) + (10 * 60) // 10 min expiry
  },
  METABASE_SECRET_KEY
);
// Page: load ${METABASE_SITE_URL}/app/embed.js, then render
//   <metabase-dashboard token="${token}"></metabase-dashboard>
```
The older static iframe (`/embed/dashboard/<token>`) still works but is deprecated in favor of guest embeds. See the `metabase` skill for the page configuration.

**Limitations to know:**
- The visual query builder covers 80% of use cases but struggles with complex analytics (window functions, CTEs, multi-step transformations).
- Governance features (auditing, content verification, row and column security) require Pro or Enterprise.
- Not designed for datasets exceeding the connected database's capabilities -- no in-memory engine or caching layer beyond basic result caching.

### Connecting to Data Warehouses

All SQL-native tools share a common pattern: connect to the warehouse, query it directly, and visualize results. Performance depends entirely on the warehouse.

| Warehouse | Connection Method | Optimization Tips |
|---|---|---|
| Snowflake | snowflake-sqlalchemy (Superset), built-in driver (Metabase) | Use a dedicated XS/S warehouse for BI queries; set statement timeout; leverage result caching |
| BigQuery | sqlalchemy-bigquery (Superset), built-in driver (Metabase) | Set maximum bytes billed per query to prevent cost explosions; use BI Engine for sub-second response |
| Redshift | sqlalchemy-redshift (Superset), built-in driver (Metabase) | Use Redshift Serverless for intermittent BI workloads; ensure distribution keys align with BI query patterns |
| PostgreSQL | psycopg2 / JDBC | Create materialized views for common dashboard queries; use pg_stat_statements to identify slow BI queries |
| ClickHouse | clickhouse-connect (Superset), JDBC (Metabase) | BI queries map well to ClickHouse's columnar model; use `FINAL` keyword carefully on ReplacingMergeTree |
