# Serving Dashboards, Notebooks and Apps from DuckDB

How to connect tools to DuckDB, keep dashboards available while data refreshes, and support more than one reader.

## The Rule Behind Most BI Problems

> Source: https://duckdb.org/docs/2.0/connect/concurrency.html
> Source: https://duckdb.org/docs/2.0/troubleshooting.html

A database file can be open in **one read-write process, or in many read-only processes, but not both**. A BI server, a notebook kernel and a CLI session are separate processes. Threads and connections inside one process share the file freely.

| Symptom | Cause | Fix |
|---|---|---|
| "Could not set lock on file" | Another process holds the file | Close that process, or open everything read-only |
| The refresh job fails only while the BI tool runs | The BI tool has the file open | Build a new file and swap it |
| Dashboard shows old data after a swap | The tool still has the previous file open | Reconnect or restart the data source. The Grafana plugin reloads changed files by itself |
| The tool cannot open a file that works in the CLI | The tool bundles an older DuckDB | Create the file with an older `STORAGE_VERSION`, or upgrade the connector |
| Tables from yesterday's Parquet are missing in the tool | Views use relative paths | Use absolute paths or object-store URLs in every view |

## Refresh Patterns

### Build and swap (default)

```sql
-- Run by the refresh job, in its own process
ATTACH 'sales_new.duckdb' AS build (STORAGE_VERSION 'v1.5.0');   -- drop the option once every reader is on 2.0
CREATE TABLE build.mart_daily_sales AS
    SELECT order_date, region, sum(amount) AS revenue
    FROM read_parquet('/data/sales/*.parquet') GROUP BY ALL ORDER BY order_date;
CHECKPOINT build;
DETACH build;
```

Then rename `sales_new.duckdb` over `sales.duckdb` on the same file system and reconnect the BI tool. On Windows an open file cannot be replaced: stop the data source first, or alternate between two file names.

- Always `DETACH` before the swap, so that no separate `.wal` file is left behind.
- Validate row counts in the new file before swapping. Keep the previous file for rollback.

### View catalog over Parquet

> Source: https://duckdb.org/docs/2.0/guides/network_cloud_storage/duckdb_views_only.html

```sql
ATTACH 'catalog.duckdb' AS catalog;
CREATE VIEW catalog.sales AS
    SELECT * FROM read_parquet('s3://bucket/sales/year=*/*.parquet', hive_partitioning = true);
DETACH catalog;

-- Consumers
ATTACH 'https://example.com/catalog.duckdb' AS catalog (READ_ONLY);
```

- The file stays small, data is always current, and nobody holds a lock on the data.
- Every consumer needs credentials for the underlying files as well as the catalog.
- Each dashboard load reads remote data again, so use this for exploration and light dashboards. Use build-and-swap for heavy ones.

### Read and write at the same time

> Source: https://duckdb.org/quack/faq
> Source: https://duckdb.org/docs/2.0/quack/overview.html

- **Quack** (2.0+; first beta in 1.5.3): one DuckDB process owns the file and serves other DuckDB clients over HTTP. DuckDB says it is not production-ready and may change. **1.5 and 2.0 Quack are not wire-compatible** according to the Metabase driver's documentation, so run the same major version on both ends.
- Only tools that embed a DuckDB client can use it. The Metabase driver accepts a `quack:` address in its database file field.
- **DuckLake** with a PostgreSQL catalog supports several concurrent writers and keeps snapshots. Prefer it when data is large, shared or must be queried as of an earlier time.
- Server setup, tokens and TLS belong to the `duckdb` skill in the database plugin.

## Limits for a BI Process

```sql
SET memory_limit = '8GB';            -- leave room for the BI tool itself
SET threads = 4;
SET temp_directory = '/fast/disk/duckdb_tmp';
SET max_execution_time = 60000;      -- 2.0+: stop queries after 60 seconds
SET operator_memory_limit = '2GB';   -- 2.0+: cap one query's sorts and hash tables
SET TimeZone = 'UTC';                -- same daily totals on every machine
```

- Put these in the tool's initial SQL, or in the program that opens the connection.
- **Reuse connections.** Cached data and metadata are lost when the last connection closes, so a tool that reconnects for every tile starts cold every time.
- Any user who can write free SQL in the tool can read every file the BI process can read. Restrict native SQL to trusted users, or lock external access as described in the database plugin's skill.

## Tool Setup

### Tableau

> Source: https://duckdb.org/docs/2.0/guides/data_viewers/tableau.html
> Source: https://github.com/motherduckdb/duckdb-tableau-connector

1. Copy the DuckDB JDBC JAR to the Tableau drivers folder. Keep only one version there.
2. Copy the signed `.taco` connector to the `Connectors` folder and restart Tableau.
3. Connect with "DuckDB by MotherDuck" and pick the file, or use an in-memory database with initial SQL that creates views.
4. Select your database, not `system` or `temp`: DuckDB uses `database.schema.table` names.

- The generic "Other Databases (JDBC)" route with the PostgreSQL dialect works for simple cases but lacks functions such as `median` and `percentile`.
- DuckDB's guide starts Tableau with signature checks disabled, but the connector repository now publishes a signed file. Use the signed file and keep the check on.
- On Tableau Server, data must be on the server or in a bucket the server can reach.

### Power BI and Excel

> Source: https://github.com/motherduckdb/duckdb-power-query-connector

1. Install the DuckDB ODBC driver for Windows and run `odbc_install.exe`.
2. Put the `.mez` connector in `Documents\Power BI Desktop\Custom Connectors`.
3. Allow custom connectors under Options, Security, Data Extensions. This lowers a security setting, so get approval first.
4. Get Data, choose DuckDB, enter the file path, and set Read Only to `true`. For a local file, enter `localtoken` as the token.

- Power BI Service needs an on-premises data gateway, and the connector labels this experimental.
- Default to Import mode on top of a mart. The connector's documentation describes loading tables; test DirectQuery on your own model before promising it.

### Superset

> Source: https://superset.apache.org/user-docs/databases/supported/duckdb

Install `duckdb-engine` in the Superset environment and use `duckdb:////absolute/path/file.db` (four slashes). Web server and worker processes each open the file, so open it read-only.

### Metabase

> Source: https://github.com/motherduckdb/metabase_duckdb_driver

Put `duckdb.metabase-driver.jar` in the plugins directory and restart. The driver version is the bundled DuckDB version plus one digit, so 1.5.6.0 cannot read files created by DuckDB 2.0. For DuckLake, always set an absolute `DATA_PATH`.

### Grafana

> Source: https://github.com/motherduckdb/grafana-duckdb-datasource

The plugin is unsigned, needs Grafana 10.4 or later, and does not run on Alpine images: use `grafana/grafana:latest-ubuntu`. Use the time macros so that panels follow the dashboard range:

```text
SELECT time_bucket($__interval, ts) AS time, avg(value) AS value
FROM metrics WHERE $__timeFilter(ts) GROUP BY 1 ORDER BY 1
```

### Notebooks and Python

> Source: https://duckdb.org/docs/2.0/guides/python/sql_on_pandas.html
> Source: https://duckdb.org/docs/2.0/guides/python/export_arrow.html

```python
import duckdb

con = duckdb.connect("sales.duckdb", read_only=True)   # never block the refresh job
top = con.sql("SELECT region, sum(amount) AS revenue FROM sales GROUP BY ALL").df()

# Query a pandas, Polars or Arrow object by its variable name
con.sql("SELECT * FROM top WHERE revenue > 1000").show()
arrow_table = con.execute("SELECT * FROM sales").to_arrow_table()
```

- Aggregate in DuckDB and fetch the small result. Never pull a whole table into pandas to group it there.
- Restart or close the kernel's connection when finished: an idle notebook holding a read-write connection is a common cause of lock errors.

### Browser dashboards with DuckDB-Wasm

> Source: https://duckdb.org/docs/2.0/clients/wasm/overview.html

- The full engine runs in the browser, so the data never needs a server and interactions avoid a round trip.
- Limits: one thread by default, and at most 4 GB of memory. Ship pre-aggregated Parquet, not raw events.
- Files must be served with CORS headers. Anyone who can load the page can download the files, so never rely on the page to hide rows.

### Built-in UI

> Source: https://duckdb.org/docs/2.0/core_extensions/ui.html

`duckdb -ui` opens a local notebook interface at `http://localhost:4213`. Queries stay on the machine unless the user signs in to MotherDuck. To explore a read-only database, start the UI on another file and attach the database with `READ_ONLY`.

## Sources

- https://duckdb.org/docs/2.0/connect/concurrency.html
- https://duckdb.org/docs/2.0/troubleshooting.html
- https://duckdb.org/docs/2.0/guides/network_cloud_storage/duckdb_views_only.html
- https://duckdb.org/docs/2.0/guides/data_viewers/tableau.html
- https://duckdb.org/docs/2.0/guides/python/sql_on_pandas.html
- https://duckdb.org/docs/2.0/guides/python/export_arrow.html
- https://duckdb.org/docs/2.0/clients/wasm/overview.html
- https://duckdb.org/docs/2.0/core_extensions/ui.html
- https://duckdb.org/docs/2.0/quack/overview.html
- https://duckdb.org/quack/faq
- https://github.com/motherduckdb/duckdb-tableau-connector
- https://github.com/motherduckdb/duckdb-power-query-connector
- https://github.com/motherduckdb/metabase_duckdb_driver
- https://github.com/motherduckdb/grafana-duckdb-datasource
- https://superset.apache.org/user-docs/databases/supported/duckdb

Fetched: 2026-12-25. Connector steps come from the publishers' documentation and were not run against live BI tools.
