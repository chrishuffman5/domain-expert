---
name: duckdb
description: "DuckDB as an analytics engine: writing and speeding up analytical SQL (cohorts, funnels, retention, time series, rollups, percentiles), star schemas and pre-aggregated marts, querying Parquet and lakehouse data in place, serving BI tools, notebooks and in-browser dashboards, and deciding when DuckDB can replace a cloud warehouse. Use when someone wants to analyze files or tables with DuckDB, connect Tableau, Power BI, Superset, Metabase or Grafana to it, fix a slow or locked DuckDB-backed dashboard, or size it for an analyst team. Do NOT use for DuckDB engine administration (upgrades, storage format, extensions, server setup, security): use the `duckdb` skill in the database plugin. Do NOT use for choosing between BI tools, even when the data is in DuckDB: use this plugin's `overview` skill. Do NOT use for ingestion or transformation pipelines and dbt-duckdb: use the `duckdb` skill in the etl plugin."
license: MIT
---

# DuckDB as an Analytics Engine

DuckDB is a columnar, vectorized SQL engine built for analytical queries: scans, joins, aggregations and window functions over many rows and few columns. It runs inside a process (Python, a BI tool, a browser tab) instead of on a server, and it queries Parquet, CSV, JSON, data frames and lakehouse tables without loading them first.

**Baseline: DuckDB 2.0 LTS, latest patch 2.0.1 (2026-11-20).** Items marked 2.0+ do not work on 1.x. Never recommend 2.0.0 for analytics: it could miss rows with `NULL` values when filtering tables in files written by 1.x, which 2.0.1 fixes.

## Routing

| Request | Go to |
|---|---|
| Cohort, retention, funnel, sessions, time series, percentiles, rollups, top-N, sampling | `references/analytical-sql.md` |
| Connect a BI tool, notebook or browser app; file locks; refreshing data under live dashboards; many viewers | `references/bi-serving.md` |
| Slow query or dashboard, Parquet layout, marts, memory, remote reads | `references/performance.md` |
| Encryption of extracts and connections, post-quantum status | `references/encryption.md` |
| Upgrades, storage versions, extension install, Quack server administration, indexing internals | `duckdb` skill, database plugin |
| Ingestion jobs, dbt-duckdb, scheduled transformations | `duckdb` skill, etl plugin |
| Which BI tool to buy or deploy | `overview` skill, this plugin |

## First Decisions

Settle these before writing SQL or connecting a tool. They decide whether the result is fast and whether it stays available.

1. **Where does the data live?** Query Parquet in place for exploration and for scan, filter and aggregate work. Load into DuckDB tables when the same data is queried repeatedly or joined heavily: DuckDB's own TPC-H SF30 test ran 1.1x to 4.1x slower (2.8x median) on default Parquet files than on a DuckDB database.
2. **Who writes, and who reads?** One process may open a database file read-write, or many processes may open it read-only. Never both at once. See "Serving Many Readers".
3. **What grain do dashboards need?** Never point a dashboard at raw events if every tile shows daily totals. Build a mart at the dashboard's grain.
4. **How exact must the answer be?** Use approximate distinct counts and quantiles for exploration on very large data. Use exact functions for finance, billing and anything reconciled against another system.

## When DuckDB Fits

| Question | DuckDB fits | Choose something else |
|---|---|---|
| Can one machine do the work? | Yes, including data larger than memory, because joins, sorts, aggregations and windows spill to disk | The work needs many machines. DuckDB does not distribute queries itself; Quack does not either |
| How large is the stored data? | Native files scale to a few terabytes; Parquet, DuckLake or Iceberg on object storage goes further | A single hot table far beyond one machine's scan rate |
| How many concurrent queries? | A few analysts, or many viewers on small pre-aggregated marts | Hundreds of users issuing small queries at once: running many small queries concurrently is not a DuckDB design goal |
| How many writers? | One process, or several through Quack or DuckLake | Continuous writes from many applications |
| What governance is required? | File, bucket and BI-tool permissions are enough | Per-user roles, row policies and audit inside the engine |

- **Never quote a fixed size limit such as "200 GB".** Bytes scanned per query, memory per thread and concurrency decide it. Test the heaviest real query on the target machine.
- **Scale-out options are early.** Amazon Athena powered by DuckDB is in preview, with general availability planned for 2027. DuckDB Scales (horizontal scale-out beyond 100 TB) is available only inside Athena, with an open-source release planned for the first half of 2027. MotherDuck is a managed cloud warehouse built on DuckDB.
- **GPU option:** the `sirius` extension (2.0.1+, Linux with a supported NVIDIA GPU) runs supported queries on the GPU and falls back to the CPU for the rest.

## Explore First

```sql
SUMMARIZE sales;                                   -- min, max, approximate distinct, quartiles, null %
DESCRIBE SELECT * FROM 'sales/*.parquet';          -- schema without reading the data
FROM sales LIMIT 10;
SELECT count(*), min(order_date), max(order_date), count(DISTINCT customer_id) FROM sales;

-- Work on a repeatable sample while drafting, then remove the clause
SELECT region, avg(amount) FROM sales GROUP BY region USING SAMPLE reservoir(1000 ROWS) REPEATABLE (42);
```

- Always check the grain first: `SELECT count(*), count(DISTINCT order_id) FROM sales`. A mismatch means duplicates or a different grain than assumed.
- `USING SAMPLE` is written after `GROUP BY` but is applied before `WHERE` and `GROUP BY`. Never report totals from a sample.

## Core Analytical Patterns

These cover most analyst questions. `references/analytical-sql.md` has retention, funnels, sessions, gap filling, statistics and semi-structured events.

```sql
-- Several measures in one scan
SELECT region,
       count(*)                                        AS orders,
       sum(amount)                                     AS revenue,
       sum(amount) FILTER (WHERE channel = 'web')      AS web_revenue,
       count(DISTINCT customer_id)                     AS customers,
       quantile_cont(amount, [0.5, 0.95])              AS p50_p95
FROM sales
GROUP BY ALL
ORDER BY ALL;

-- Totals and subtotals, labelled safely
SELECT CASE WHEN grouping(region) = 1 THEN 'All regions' ELSE region END     AS region_label,
       CASE WHEN grouping(channel) = 1 THEN 'All channels' ELSE channel END  AS channel_label,
       sum(amount) AS revenue
FROM sales
GROUP BY ROLLUP (region, channel);

-- Growth and a rolling 7-day average that tolerates missing days
WITH daily AS (
    SELECT order_date, sum(amount) AS revenue FROM sales GROUP BY order_date
)
SELECT order_date, revenue,
       revenue - lag(revenue) OVER (ORDER BY order_date) AS change,
       avg(revenue) OVER (ORDER BY order_date
                          RANGE BETWEEN INTERVAL 6 DAYS PRECEDING AND CURRENT ROW) AS avg_7d
FROM daily
ORDER BY order_date;

-- Latest row per key, without a subquery
SELECT * FROM sales
QUALIFY row_number() OVER (PARTITION BY customer_id ORDER BY order_date DESC, order_id DESC) = 1;

-- Top 3 products per region, without a window
SELECT region, arg_max(product, revenue, 3) AS top_products
FROM (SELECT region, product, sum(amount) AS revenue FROM sales GROUP BY ALL)
GROUP BY region;

-- Crosstab
PIVOT sales ON channel USING sum(amount) GROUP BY region ORDER BY region;
```

- **Use `RANGE` with an interval for calendar windows.** `ROWS 6 PRECEDING` counts rows, so a missing day silently stretches the window.
- **Label subtotal rows with `grouping()`**, never by testing for `NULL`: a real `NULL` region looks identical to a subtotal.
- **`GROUP BY ALL` does not combine with `ROLLUP`, `CUBE` or `GROUPING SETS`.** List the columns.
- **Never average averages or sum distinct counts across groups.** Store the numerator and denominator, or recompute from the base grain.
- **Lambdas use `lambda x : ...` on 2.0.** The older `x -> ...` form is disabled by default.

## Model for Analytics

Prefer a star schema over one wide table of strings: narrow facts with integer keys, plus small dimensions.

```sql
CREATE OR REPLACE TABLE dim_product AS
SELECT row_number() OVER (ORDER BY product)::USMALLINT AS product_key, product
FROM (SELECT DISTINCT product FROM sales WHERE product IS NOT NULL);

CREATE OR REPLACE TABLE fact_sales AS
SELECT s.* EXCLUDE (product), d.product_key
FROM sales s LEFT JOIN dim_product d USING (product)
ORDER BY order_date;

-- Aggregate on the key, then join the label back at the end
WITH by_key AS (
    SELECT product_key, sum(amount) AS revenue FROM fact_sales GROUP BY product_key
)
SELECT product, revenue FROM by_key JOIN dim_product USING (product_key) ORDER BY revenue DESC;
```

- **Sort facts by the most common filter column**, usually the date. DuckDB keeps min/max values per row group and skips the groups that cannot match.
- **Store dates as `DATE` or `TIMESTAMP`, never as text.** DuckDB's own test on 554 million rows was about 10x faster with a timestamp type.
- **Do not add primary keys or indexes to speed up dashboards.** They do not help joins, aggregations or sorts, and they slow loading. Add them only for integrity.
- Use `ENUM` for short, fixed value lists.

### Marts for dashboards

```sql
CREATE OR REPLACE TABLE mart_daily_sales AS
SELECT order_date, region, channel,
       count(*) AS orders, sum(amount) AS revenue
FROM fact_sales
GROUP BY ALL
ORDER BY order_date;
```

- DuckDB has no materialized views. A mart is a table that a job rebuilds; a plain view recomputes on every read.
- Keep additive measures (counts and sums) in marts and compute ratios in the BI tool or in a view.
- Rebuild a recent window instead of the whole table when history is stable: delete and re-insert those dates in one transaction. See `references/performance.md`.

## Query Files and Lakehouse Tables in Place

```sql
-- Name only the columns and partitions you need
SELECT region, sum(amount) AS revenue
FROM read_parquet('s3://bucket/sales/year=*/month=*/*.parquet', hive_partitioning = true)
WHERE year = 2026 AND month = 12
GROUP BY region;

-- Join a file, a table and a data frame in one statement
SELECT t.region, sum(s.amount) FROM 'sales.parquet' s JOIN targets t USING (region) GROUP BY ALL;
```

- **Publish a catalog instead of file paths.** A database file that holds only views over Parquet stays small and gives analysts stable names. They attach it read-only from object storage, and you can move files without breaking their queries.
- DuckDB reads and writes DuckLake, Iceberg, Delta and Lance through core extensions. Delta has no updates, deletes or upserts. Choose DuckLake or Iceberg when several engines or writers share the tables.
- Attach PostgreSQL or MySQL to join live operational rows with files, but copy large tables across first when a dashboard repeats the query.

## Serving Many Readers

| Situation | Pattern |
|---|---|
| Analysts on their own machines | Each opens a local copy, or attaches a shared file or view catalog read-only |
| One BI server, data refreshed by a job | Job writes a new file, then swaps it in; the BI tool opens it read-only |
| BI server and writer must work at the same time | Quack: one DuckDB process owns the file and others connect to it. Still beta, so pin versions and keep a fallback |
| Several writers on shared, large or versioned data | DuckLake with a PostgreSQL catalog |
| Interactive dashboard in the browser | DuckDB-Wasm over small Parquet files; no server |
| Many users on heavy ad hoc queries | A server warehouse, or a managed DuckDB service |

- **"Could not set lock on file" means a second process has the file open**, often a CLI session, notebook or desktop UI left running. Close it, or make every process read-only. Never delete the file or its `.wal` to clear the lock: the WAL can hold committed data.
- **Never let a refresh job write to the file a BI tool has open.** Build the new file beside it and swap.
- Give the BI process explicit limits so that one query cannot exhaust the host. `references/bi-serving.md` has the settings.

## Connecting BI Tools

| Tool | Connect with | Maintained by |
|---|---|---|
| **Tableau** | DuckDB JDBC driver plus the DuckDB connector (`.taco`), which DuckDB's docs strongly recommend over the generic PostgreSQL dialect | Driver: DuckDB. Connector: MotherDuck |
| **Power BI, Excel** | DuckDB ODBC driver plus the DuckDB Power Query connector (`.mez`) | Driver: DuckDB. Connector: MotherDuck |
| **Superset** | `duckdb-engine` Python package, URI `duckdb:////path/to/file.db` | Documented by Apache Superset |
| **Metabase** | DuckDB driver JAR in the plugins directory (community driver) | MotherDuck |
| **Grafana** | DuckDB data source plugin (unsigned; needs an Ubuntu-based Grafana image) | MotherDuck |
| **Rill** | Built in | Rill |
| **Notebooks** | Python, R or Node client directly on data frames and files | DuckDB |

- **Match versions.** A tool that bundles DuckDB 1.x cannot open a file created by 2.0. Check with `SELECT version()` from inside the tool, and create shared files with `ATTACH 'f.duckdb' (STORAGE_VERSION 'v1.5.0')` until every reader is on 2.0. Name the oldest DuckDB version that must read the file.
- Several of these connectors need signature checks relaxed (Tableau developer flag for unsigned builds, Power BI "allow any extension", Grafana unsigned plugins). Tell the user before recommending it: it is a security decision, not a setup detail.
- Setup steps, limits and refresh patterns: `references/bi-serving.md`.

## Fast Checks for a Slow Query

1. Run `EXPLAIN ANALYZE`. Find the operator with the most time, and compare estimated with actual row counts.
2. Check that the filter reached the scan. Functions or casts on the filter column usually prevent row-group skipping: write `ts >= DATE '2026-12-01'`, not `strftime(ts, '%Y-%m') = '2026-12'`.
3. Replace `SELECT *` with the columns used. Columnar reads cost per column.
4. Repeated or join-heavy query on Parquet: load it into a table.
5. Remote files: compare requests and bytes in the `EXPLAIN ANALYZE` output. Many tiny files or row groups are the usual cause. On 2.0 never raise `threads` for this; tune `async_threads`.
6. Out of memory: lower `threads` before `memory_limit`, set a fast `temp_directory`, and split a query that stacks several large joins, sorts and windows.

Details and layout rules: `references/performance.md`.

## Common Pitfalls

1. **Fan-out joins.** Joining two fact tables on a shared key multiplies rows and inflates sums. Aggregate each to the common grain first, then join.
2. **`LEFT JOIN` turned into an inner join** by a `WHERE` on the right-hand table. Put that condition in `ON`.
3. **Time zones.** `TIMESTAMP` has no zone; `TIMESTAMPTZ` buckets by the session time zone. Set `TimeZone` explicitly so that daily totals agree across machines.
4. **`avg` over a day with no rows** is missing, not zero. Join to a date spine before averaging.
5. **Integer division.** `/` returns a fraction and `//` truncates. On 2.0, `// 0` raises an error, and `/ 0` returns `inf` or `nan`: use `nullif(denominator, 0)` for ratios.
6. **Exact `median` or `quantile_cont` across many groups** keeps values in memory. Use `approx_quantile` for exploration, and upgrade to 2.0.1, which fixes an out-of-memory case in these aggregates.
7. **`UPDATE ... FROM` or `MERGE` with duplicate source keys** gives a non-deterministic result without an error on 2.0.1. Deduplicate with `QUALIFY` first.
8. **Results without `ORDER BY`** have no guaranteed order, and neither does `LIMIT` without it.
9. **Treating Quack as production-stable.** DuckDB still calls it beta.

## Official Vendor Sources
Cite and fetch only these domains for DuckDB; anything else needs owner vetting.
- Vendor: DuckDB Foundation / DuckDB Labs. BI connectors: MotherDuck (their publisher)
- Domains: `duckdb.org`, `github.com/duckdb`, `ducklake.select`, `github.com/motherduckdb`; for their own tools, `superset.apache.org` and `github.com/rilldata`
- Key pages: https://duckdb.org/docs/2.0/guides/performance/overview.html, https://duckdb.org/docs/2.0/guides/data_viewers/tableau.html, https://duckdb.org/docs/2.0/connect/concurrency.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, DuckDB has no PQC documentation; remote reads over `httpfs` (S3/GCS/Azure/HTTPS) use whatever TLS library the DuckDB build links (bundled OpenSSL in the httpfs extension [UNVERIFIED]), so hybrid ML-KEM depends on that library's version.
- Always treat the object-store leg as the harvest-now-decrypt-later exposure for remote Parquet: keep `s3_use_ssl` on and prefer endpoints that already accept hybrid ML-KEM (AWS S3/KMS endpoints per the AWS SDK PQ TLS guide; googleapis.com).
- Never assume the BI tool's own TLS covers DuckDB's outbound fetches; they are a separate client handshake.
- For engine-level TLS, extensions and the Quack remote protocol, see the `duckdb` skill in the database plugin.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://duckdb.org/2026/11/20/announcing-duckdb-201.html
- https://duckdb.org/2026/12/01/duckdb-scales.html
- https://duckdb.org/2026/11/10/ducks-in-a-column.html
- https://duckdb.org/2026/10/02/dimension-tables.html
- https://duckdb.org/docs/2.0/guides/performance/schema.html
- https://duckdb.org/docs/2.0/guides/performance/file_formats.html
- https://duckdb.org/docs/2.0/guides/performance/how_to_tune_workloads.html
- https://duckdb.org/docs/2.0/guides/network_cloud_storage/duckdb_views_only.html
- https://duckdb.org/docs/2.0/guides/data_viewers/tableau.html
- https://duckdb.org/docs/2.0/connect/concurrency.html
- https://duckdb.org/docs/2.0/lakehouse_formats.html
- https://duckdb.org/docs/2.0/core_extensions/sirius.html
- https://duckdb.org/docs/2.0/sql/query_syntax/grouping_sets.html
- https://duckdb.org/docs/2.0/sql/functions/window_functions.html
- https://duckdb.org/docs/2.0/sql/functions/aggregates.html
- https://duckdb.org/quack/faq
- https://github.com/motherduckdb/duckdb-tableau-connector
- https://github.com/motherduckdb/duckdb-power-query-connector
- https://github.com/motherduckdb/metabase_duckdb_driver
- https://github.com/motherduckdb/grafana-duckdb-datasource
- https://superset.apache.org/user-docs/databases/supported/duckdb
- https://github.com/rilldata/rill

Fetched: 2026-12-25 (duckdb.org pages read from their source repository, github.com/duckdb/duckdb-web). SQL examples were run on DuckDB 2.0.1.
