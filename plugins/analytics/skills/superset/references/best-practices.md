# Apache Superset Best Practices

## Dashboard Design

### Layout and Organization

- **Limit charts per dashboard**: As a rule of thumb keep dashboards to 15-25 charts; very large dashboards render slowly and fire many queries.
- **Use tabs for large dashboards**: Split related content into tabs rather than creating extremely long scrollable dashboards. Charts in inactive tabs do not render until the tab is selected.
- **Design for the audience**: Executive dashboards should emphasize Big Number and trend visualizations; analyst dashboards can include more detailed tables and complex charts.
- **Use consistent color schemes**: Apply consistent color palettes across related charts. Leverage Superset 6.0's theming system for organization-wide consistency.
- **Add context with Markdown**: Include titles, descriptions, and contextual notes using Markdown components to help users interpret data correctly.
- **Set meaningful default filters**: Configure default filter values so dashboards load with useful data immediately rather than showing empty states.

### Filter Strategy

- **Use native filters**: They provide cascading and scoping. The legacy filter box chart no longer exists.
- **Scope filters appropriately**: Not every filter needs to affect every chart. Use filter scoping to target specific charts or tabs.
- **Implement cascading filters**: When filter values depend on other selections (country -> state -> city), configure dependent filters to reduce irrelevant options.
- **Pre-filter large datasets**: Use SQL pre-filters on filter components to limit the values shown to users.

### Cross-Filtering

- **Enable cross-filtering judiciously**: Cross-filtering is powerful but can cause cascading query execution. Enable it on dashboards where users benefit from interactive exploration.
- **Design chart interactions**: Place charts users will click on (bar charts, pie charts) near related detail charts that will respond to the filter.

## SQL Lab Usage

### Query Writing

- **Select only needed columns**: Avoid `SELECT *`. Specify columns explicitly to reduce data transfer and improve performance.
- **Use EXPLAIN ANALYZE**: Inspect query plans to identify performance issues before creating charts.
- **Leverage Jinja templating**: Use `{{ current_username() }}`, `{{ url_param() }}`, and `{{ filter_values() }}` for dynamic, parameterized queries.
- **Define parameters in SQL Lab**: Use the Parameters menu to define JSON parameters referenced in Jinja templates for reusable queries.

### Virtual Datasets

- **Prefer physical datasets when possible**: Physical datasets are faster because they can leverage table-level metadata and indexing.
- **Optimize virtual dataset SQL**: When virtual datasets are necessary, ensure the underlying SQL is performant. Add appropriate WHERE clauses and aggregations.
- **Materialize complex queries**: For frequently accessed virtual datasets with complex SQL, consider materializing as physical tables or views in the data warehouse.
- **Document virtual datasets**: Add descriptions to calculated columns and metrics to help other users understand the business logic.

### Query Management

- **Save frequently used queries**: Use the "Save As" feature to create a library of reusable queries.
- **Name saved queries consistently**: Tagging (`TAGGING_SYSTEM`) is still a development flag in 6.1; it is on by default in 7.0.
- **Clean up query history**: Schedule the `prune_query` Celery beat task with `kwargs: {"retention_period_days": 180}`.

## Chart Performance

### Query Optimization

- **Add indexes on filter and group-by columns**: Ensure your analytical database has appropriate indexes for columns commonly used in WHERE clauses and GROUP BY operations.
- **Pre-aggregate data**: For dashboards showing high-level metrics, create summary tables rather than aggregating raw data at query time.
- **Limit result sets**: Set reasonable row limits on charts. Most visualizations do not benefit from more than a few thousand data points.
- **Use time partitioning**: Partition large tables by date and ensure time range filters align with partition boundaries.
- **Avoid expensive JOINs in chart queries**: Complex multi-table joins should be handled in ETL/ELT pipelines or materialized views, not in chart definitions.

### Visualization Selection

- **Choose appropriate chart types for data volume**: Time-series charts handle many data points well; pivot tables with thousands of cells will be slow to render.
- **Use Big Number for KPIs**: Big Number visualizations are the fastest to render and most impactful for key metrics.
- **Limit pie/donut chart segments**: Cap at 7-10 segments; group smaller values into "Other".
- **Use Table chart sparingly**: Tables with many columns and rows are expensive to render. Paginate results and limit visible columns.

### Client-Side Performance

- **Enable dashboard virtualization**: The `DASHBOARD_VIRTUALIZATION` feature flag enables virtual scrolling, only rendering visible charts.
- **Lazy-load charts in tabs**: Charts in inactive tabs are not rendered until the tab is activated, reducing initial load time.
- **Minimize custom CSS**: Excessive custom CSS can cause layout recalculations and slow rendering.

## Database Optimization

### Metadata Database

- **Use PostgreSQL for production**: PostgreSQL is the recommended metadata database. MySQL is supported but PostgreSQL generally performs better with Superset's query patterns.
- **Never use SQLite in production**: SQLite does not support concurrent writes and will cause data corruption under load.
- **Regular VACUUM and ANALYZE**: Run PostgreSQL maintenance to keep metadata queries fast.
- **Monitor metadata DB size**: Query logs and cached data can cause the metadata database to grow significantly. Configure appropriate retention policies.

### Analytical Database Configuration

- **Use OLAP-optimized databases**: Columnar databases (ClickHouse, Snowflake, BigQuery, StarRocks) are ideal for Superset's analytical query patterns.
- **Do not try to pool in the database Extra**: Superset uses `NullPool` for analytical connections and rejects `pool_size`, `max_overflow` and `pool_timeout`. If connection setup is costly, put a pooler (e.g. PgBouncer) in front of the database.
- **Enable query cost estimation**: `ESTIMATE_QUERY_COST` flag plus `cost_estimate_enabled` on the database (Presto, PostgreSQL, BigQuery).
- **Set query timeouts**: Configure `SQLLAB_TIMEOUT` and database-level timeouts to prevent runaway queries.

```python
# Database connection "Extra" (driver arguments only)
{"engine_params": {"connect_args": {"connect_timeout": 10}}}

# superset_config.py: pool for the METADATA database only
SQLALCHEMY_ENGINE_OPTIONS = {"pool_size": 10, "max_overflow": 20, "pool_pre_ping": True}
```

### Data Modeling for Superset

- **Denormalize where practical**: Star schema or flat tables perform better than highly normalized schemas for analytical queries.
- **Create summary/rollup tables**: Pre-compute common aggregations for dashboard-level metrics.
- **Use materialized views**: For complex joins or transformations queried frequently.
- **Implement clustering/sorting**: Organize data by commonly filtered columns (date, tenant_id) to minimize scan volume.

## Caching Strategy

### Cache Configuration

```python
# Redis-based caching (recommended for production)
CACHE_CONFIG = {
    "CACHE_TYPE": "RedisCache",
    "CACHE_DEFAULT_TIMEOUT": 300,      # 5 minutes
    "CACHE_KEY_PREFIX": "superset_",
    "CACHE_REDIS_URL": "redis://redis:6379/0",
}

DATA_CACHE_CONFIG = {
    "CACHE_TYPE": "RedisCache",
    "CACHE_DEFAULT_TIMEOUT": 3600,     # 1 hour for data cache
    "CACHE_KEY_PREFIX": "superset_data_",
    "CACHE_REDIS_URL": "redis://redis:6379/1",
}

FILTER_STATE_CACHE_CONFIG = {
    "CACHE_TYPE": "RedisCache",
    "CACHE_DEFAULT_TIMEOUT": 600,
    "CACHE_KEY_PREFIX": "superset_filter_",
    "CACHE_REDIS_URL": "redis://redis:6379/2",
}
```

### Cache Timeout Strategy

| Data Type | Recommended Timeout | Rationale |
|---|---|---|
| Real-time dashboards | 30-60 seconds | Frequent refresh needed |
| Operational dashboards | 5-15 minutes | Balance freshness and performance |
| Analytical dashboards | 1-4 hours | Data refreshed on ETL schedule |
| Static reports | 12-24 hours | Data changes infrequently |
| Metadata cache | 5-10 minutes | Schema/table list changes rarely |

### Cache Best Practices

- **Use separate Redis databases or key prefixes** per cache type; eviction policy is per Redis instance, so use separate instances if caches and the broker need different policies
- **Monitor cache hit rates**: Low hit rates indicate timeouts are too short or query patterns are too diverse
- **Set Redis maxmemory policy**: Use `allkeys-lru` on a cache-only instance; not on one that also holds the Celery broker or SQL Lab results
- **Do not use in-memory cache with GAQ**: Global Async Queries requires Redis for cache consistency between web processes and Celery workers
- **Configure RESULTS_BACKEND separately**: SQL Lab async results need a persistent backend (Redis, S3, or filesystem), not just an in-memory cache

## Deployment at Scale with Kubernetes

### Operator and Helm Chart

(checked 2026-12-25) Use the Apache Superset Kubernetes Operator for new deployments; the Helm chart is deprecated. See https://superset.apache.org/admin-docs/installation/kubernetes/. The values below are for existing Helm installs.

```yaml
# values.yaml key configurations (existing Helm installs)
image:
  repository: registry.example.com/superset   # your image with drivers added
  tag: "6.1.0"
supersetNode:
  replicas:
    replicaCount: 3            # Multiple web server replicas
  resources:
    requests:
      cpu: "500m"
      memory: "1Gi"
    limits:
      cpu: "2"
      memory: "4Gi"

supersetWorker:
  replicas:
    replicaCount: 4            # Celery workers
  resources:
    requests:
      cpu: "500m"
      memory: "2Gi"
    limits:
      cpu: "2"
      memory: "8Gi"

supersetCeleryBeat:
  enabled: true                # Off by default; needed for alerts/reports

supersetWebsockets:
  enabled: false               # Only for GAQ with the ws transport
```

Change the chart's default `admin`/`admin` user (`init.adminUser`) and set `SECRET_KEY` before first install.

### Scaling Guidelines

| Component | Scaling Trigger | Recommendation |
|---|---|---|
| Web Servers | Concurrent users, API requests | 3+ replicas; scale on CPU/memory |
| Celery Workers | Async queries, reports, alerts | Scale based on queue depth; dedicated workers per task type |
| Redis | Cache size, connection count | Redis Cluster or managed Redis for HA |
| Metadata DB | Query volume, connection count | Managed PostgreSQL with read replicas |
| WebSocket Server | Concurrent async queries | Scale with web servers |

### Production Deployment Checklist

- Use a production WSGI server: Gunicorn with multiple workers (`-w 4 --threads 4 -k gthread`)
- Configure `SECRET_KEY`: strong and unique; Superset refuses to start in production with the default
- Set `GUEST_TOKEN_JWT_SECRET` and `GLOBAL_ASYNC_QUERIES_JWT_SECRET` if you use embedding or GAQ (defaults are public)
- Set `SUPERSET_WEBSERVER_TIMEOUT`: Match your longest expected query time
- Enable HTTPS: Terminate TLS at the load balancer or ingress controller
- Use external Redis and PostgreSQL: Do not use in-cluster single-instance databases for production
- Configure health checks: Liveness and readiness probes for all components
- Set resource limits: Define CPU and memory requests/limits for all pods
- Implement ingress: Nginx Ingress or cloud-native load balancers with session affinity
- Enable HPA: Horizontal Pod Autoscaler for web servers and workers

### High Availability

- **3+ web server replicas** behind a load balancer for fault tolerance
- **3+ Celery worker replicas** with task routing for priority management
- **Redis Sentinel or Redis Cluster** for cache and broker HA
- **PostgreSQL with streaming replication** or managed database with automatic failover
- **Multi-AZ deployment** for cloud environments

## Security Configuration

### Production Security Essentials

```python
# superset_config.py security settings

# Strong secret key (generate with: openssl rand -base64 42)
SECRET_KEY = "your-strong-secret-key-here"

# Behind a TLS-terminating proxy
ENABLE_PROXY_FIX = True

# Talisman is on by default in config.py with a CSP. To change it, copy the whole
# TALISMAN_CONFIG from config.py and edit; do not set content_security_policy to None.
TALISMAN_ENABLED = True

# Session security
SESSION_COOKIE_HTTPONLY = True
SESSION_COOKIE_SECURE = True
SESSION_COOKIE_SAMESITE = "Lax"

# CSRF protection
WTF_CSRF_ENABLED = True

# Public role gets no permissions (default)
PUBLIC_ROLE_LIKE = None
```

### Authentication Best Practices

- **Use OAuth/LDAP for production**: Integrate with your organization's IdP (Okta, Microsoft Entra ID, Keycloak, Google)
- **Enable `AUTH_ROLES_SYNC_AT_LOGIN`**: Automatically sync roles from LDAP/OAuth groups
- **Map external groups to Superset roles**: Use `AUTH_ROLES_MAPPING` for consistent access control
- **Implement MFA**: Rely on your IdP's MFA capabilities through OAuth/OIDC

### Row-Level Security

- **Define RLS rules for multi-tenant deployments**: Filter data based on user attributes
- **Test RLS rules thoroughly**: SQL Lab ignores them unless `RLS_IN_SQLLAB` is enabled (testing)
- **Use Jinja macros in RLS**: `{{ current_username() }}` and `{{ current_user_id() }}` for user-scoped data access (needs `ENABLE_TEMPLATE_PROCESSING`)
- **Combine with dataset-level permissions**: Gamma role + dataset grants + RLS for defense in depth

### Database Connection Security

- **Use environment variables for credentials**: Never hardcode database passwords in `superset_config.py`
- **Enable SSH tunneling** for databases not directly accessible
- **Restrict SQL Lab access**: Only grant `sql_lab` role to users who need raw SQL access
- **Keep `PREVENT_UNSAFE_DB_CONNECTIONS = True`** (the default): blocks SQLite and Shillelagh connections that can read server files
- **Configure per-database permissions**: Use schema-level and table-level access grants

## Monitoring and Observability

### Key Metrics to Monitor

- Dashboard load times (P50/P95/P99)
- Query execution times and timeout rates
- Cache hit rates
- Celery queue depth
- Worker memory usage
- API 5xx error rates
- Active users and concurrency

### StatsD Integration

```python
from superset.stats_logger import StatsdStatsLogger
STATS_LOGGER = StatsdStatsLogger(
    host="statsd",
    port=8125,
    prefix="superset"
)
```

Add the `statsd` package to your image; the release image lacks it and startup fails without it.

Examples of metrics emitted (with the `superset.` prefix):
- `superset.ChartDataRestApi.data.success` / `.warning` / `.error` / `.time`: per REST endpoint
- `superset.loaded_from_cache` / `superset.loaded_from_source`: cache effectiveness
- `superset.sqllab.query.time_pending` / `.time_executing_query`: SQL Lab async latency
- `superset.health`: health check hits

### Logging Configuration

```python
ENABLE_TIME_ROTATE = True
TIME_ROTATE_LOG_LEVEL = "INFO"
```
