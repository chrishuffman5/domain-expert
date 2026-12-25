# Analytical Performance on DuckDB

Read this when a query or dashboard is slow, when choosing a data layout, or when a job runs out of memory. Engine internals and the full settings list are in the `duckdb` skill of the database plugin.

## Work in This Order

1. **Measure.** `EXPLAIN ANALYZE` the exact query the tool sends, not a simplified copy.
2. **Read less.** Fewer columns, better filters, better layout.
3. **Compute less.** Marts, narrower keys, earlier aggregation.
4. **Then tune** memory, threads and I/O.

Most slow dashboards are fixed by steps 2 and 3.

## Read the Plan

> Source: https://duckdb.org/docs/2.0/guides/meta/explain_analyze.html

| What you see | Meaning | Action |
|---|---|---|
| A table scan produces far more rows than the next filter keeps | The filter did not reach the scan or cannot skip row groups | Filter on the bare column; sort or partition by it |
| Estimated rows differ from actual rows by orders of magnitude | Poor join order, common on Parquet | Load into tables, which keep distinct-count statistics |
| A join outputs far more rows than its inputs | Fan-out on a non-unique key | Aggregate or deduplicate before joining |
| A nested loop join | No equality condition | Add an equality key, or use `ASOF JOIN` |
| Many requests and few bytes on remote scans | Small files or small row groups | Compact the files |

Operator times are CPU time summed over threads, so they can exceed the elapsed time.

## Native Tables or Parquet

> Source: https://duckdb.org/docs/2.0/guides/performance/file_formats.html

| Workload | Choose |
|---|---|
| One-off exploration; scan, filter, aggregate | Parquet in place |
| Dashboards that repeat queries; many joins | DuckDB tables |
| Shared with Spark, Trino or other engines | Parquet through Iceberg, Delta or DuckLake |
| Gzip-compressed Parquet read often | Load it, or rewrite with Snappy or Zstd |

Loading takes about as much disk space as the Parquet files.

## Parquet Layout

> Source: https://duckdb.org/docs/2.0/data/parquet/tips.html

```sql
COPY (SELECT * FROM fact_sales ORDER BY order_date)
TO 'fact_sales.parquet' (FORMAT parquet, COMPRESSION zstd, ROW_GROUP_SIZE 122_880);

-- 2.0+: sort inside each partition while writing
COPY (SELECT *, year(order_date) AS year FROM fact_sales)
TO 'lake' (FORMAT parquet, PARTITION_BY (year), ORDER_BY (order_date));

-- Inspect what a file actually contains
SELECT row_group_id, any_value(row_group_num_rows) AS row_count, any_value(compression) AS codec
FROM parquet_metadata('fact_sales.parquet') GROUP BY row_group_id ORDER BY row_group_id;
```

- Row groups of 100,000 to 1 million rows. In DuckDB's test, groups of 2,048 rows were about 3.7x slower.
- Files of 100 MB to 10 GB each, and at least as many row groups in total as threads.
- **Sort by the main filter column.** This makes min/max ranges narrow, so whole row groups are skipped.
- Partition only by low-cardinality columns that queries filter on, such as year or region. Partitioning by customer or timestamp creates thousands of tiny files.

## Faster Aggregation

> Source: https://duckdb.org/docs/2.0/guides/performance/schema.html
> Source: https://duckdb.org/2026/10/02/dimension-tables.html

- **Group by integers, not long strings.** Strings over 12 bytes are hashed and compared in full for every row. Move them to a dimension table and join the label back after aggregating.
- Use the narrowest key type that fits: `UTINYINT` up to 255 values, `USMALLINT` up to 65,535.
- Aggregate before joining when the join only adds labels.
- Persistent tables are compressed and in-memory tables are not, so an on-disk database can be faster than `:memory:`. Use `ATTACH ':memory:' AS mem (COMPRESS)` if data must stay in memory.

### Incremental marts

```sql
BEGIN;
DELETE FROM mart_daily_sales WHERE order_date >= DATE '2026-12-01';
INSERT INTO mart_daily_sales BY NAME
    SELECT order_date, region, channel, count(*) AS orders, sum(amount) AS revenue
    FROM fact_sales WHERE order_date >= DATE '2026-12-01' GROUP BY ALL;
COMMIT;
```

- Size the window to cover late-arriving data, and schedule a full rebuild to correct drift.
- On 2.0 any error inside the transaction aborts it. Issue `ROLLBACK` before retrying.

## Memory and Spilling

> Source: https://duckdb.org/docs/2.0/guides/performance/how_to_tune_workloads.html
> Source: https://duckdb.org/docs/2.0/guides/performance/environment.html

- Plan for 1 to 4 GB of memory per thread: the low end for aggregation, the high end for joins.
- Joins, sorts, grouping and windows spill to `temp_directory`. Put it on a local SSD with free space.
- These do not spill well: `string_agg`, aggregates with an inner `ORDER BY`, and several large blocking operators in one query. Break such queries into steps with `CREATE TEMP TABLE`.
- `SET preserve_insertion_order = false` lowers memory for large exports and imports that do not need the original order.
- Lower `threads` before lowering `memory_limit`.

## Remote Data

> Source: https://duckdb.org/docs/2.0/data/io.html

- **2.0 reads Parquet, plain CSV and DuckDB files asynchronously.** Never raise `threads` to speed these up. If the network is not saturated, try `SET async_threads = 48; SET read_ahead_depth = 64;`.
- JSON and compressed CSV still read synchronously. For these, `threads` at 2 to 5 times the core count can help.
- Remote data is cached in memory for the life of the database instance. Object stores often mark private files as not cacheable, so DuckDB reads them again on every query. Google Cloud Storage does this. `SET enable_external_file_cache = true;` set explicitly reuses the cache anyway. Only do this when all connections share the same credentials.
- For a dashboard over remote files, copy the needed slice into a local table on a schedule. No cache setting beats that.

## Many Small Queries

- DuckDB is built for fewer, larger queries. For dashboards with many viewers, cache results in the BI tool and serve from marts.
- Prepared statements help when the same small query runs repeatedly with different parameters.
- Keep one long-lived connection or a small pool.

## Sources

- https://duckdb.org/docs/2.0/guides/performance/file_formats.html
- https://duckdb.org/docs/2.0/guides/performance/schema.html
- https://duckdb.org/docs/2.0/guides/performance/how_to_tune_workloads.html
- https://duckdb.org/docs/2.0/guides/performance/environment.html
- https://duckdb.org/docs/2.0/guides/meta/explain_analyze.html
- https://duckdb.org/docs/2.0/data/parquet/tips.html
- https://duckdb.org/docs/2.0/data/io.html
- https://duckdb.org/2026/10/02/dimension-tables.html

Fetched: 2026-12-25. SQL examples were run on DuckDB 2.0.1; benchmark figures are DuckDB's own.
