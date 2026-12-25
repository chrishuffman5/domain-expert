# Fabric Data Warehouse and SQL Analytics Endpoint

As of 2026-12-24. The Warehouse is read-write T-SQL. The SQL analytics endpoint over a lakehouse or mirrored item is read-only for tables.

## T-SQL surface

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/tsql-surface-area

| Area | Supported | Not supported |
|---|---|---|
| Table DDL/DML | Warehouse only | Any table DDL/DML on the SQL analytics endpoint |
| Programmability | Views, functions, procedures (both items) | Triggers, synonyms, `PREDICT` |
| Query | CTEs, `QUALIFY`, `GROUP BY ALL`, `ORDER BY ALL`; nested CTEs (preview) | Recursive queries, `FOR XML`, `FOR JSON` except as last operator, vector search |
| Write | `MERGE`, `TRUNCATE`, identity columns | `SET ROWCOUNT`, `BULK LOAD` (bcp is preview) |
| Objects | `#temp` tables, `sp_rename` for columns | Materialized views, `##` global temp tables, names containing `/` or `\` |
| Session and admin | | `SET TRANSACTION ISOLATION LEVEL`, `CREATE USER`, `sp_showspaceused`, manual multi-column statistics |

- Do not use an unsupported statement even if it appears to succeed.
- Do not combine system objects and user tables in one query. The vendor lists "Queries targeting system and user tables" as unsupported.
- `ALTER TABLE` supports adding a nullable column, `DROP COLUMN`, and adding or dropping unenforced `PRIMARY KEY`, `UNIQUE` and `FOREIGN KEY`. `ALTER COLUMN` is preview.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/limitations

- A connection cannot span source and target items in different regions.

## Data types

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/data-types

- Persistable: `bit`, `smallint`, `int`, `bigint`, `decimal`, `float`, `real`, `date`, `time` (precision 6 or lower), `datetime2` (6 or lower), `char`, `varchar` (`max` up to 16 MB), `varbinary` (up to 16 MB), `uniqueidentifier`.
- Not persistable: `money`, `smallmoney`, `datetime`, `smalldatetime`, `datetimeoffset`, `nchar`, `nvarchar`, `text`, `ntext`, `image`, `tinyint`, `geography`, `geometry`, `json`, `xml`, CLR types, `vector`.
- `uniqueidentifier` is stored as binary in Delta, so Spark and lakehouse readers see binary.
- Always state precision and scale. Bare `decimal` means `decimal(18,0)` and drops fractions.
- Endpoint mapping: Delta `STRING` becomes `varchar(8000)` on a lakehouse endpoint and `varchar(max)` on a mirrored item. Collation is `Latin1_General_100_BIN2_UTF8`. Unlisted Delta types do not appear as columns.

## Constraints

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/table-constraints

```sql
ALTER TABLE dbo.DimCustomer
    ADD CONSTRAINT PK_DimCustomer PRIMARY KEY NONCLUSTERED (CustomerId) NOT ENFORCED;
```

- `PRIMARY KEY` and `UNIQUE` require `NONCLUSTERED NOT ENFORCED`; `FOREIGN KEY` requires `NOT ENFORCED`.
- Add constraints only through `ALTER TABLE`, not inside `CREATE TABLE`. Default constraints do not exist, so set values in the load.
- Git integration has limitations when you add table constraints or columns. Test the round trip before relying on it.

## Temp tables

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/temp-tables

- The default `#temp` table is non-distributed (MDF-backed) and cannot be altered.
- `WITH (DISTRIBUTION = ROUND_ROBIN)` creates a Parquet-backed distributed temp table. The vendor recommends this form.

## Transactions and isolation

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/transactions

- Snapshot isolation only; attempts to change it are ignored.
- Locking and conflict detection are at table level. The first committer wins.

| Concurrent work on one table | Outcome |
|---|---|
| `INSERT` with `INSERT` | Rarely conflicts; new files only |
| `UPDATE` or `DELETE` with `UPDATE` or `DELETE` | Conflicts, even on different rows |
| `MERGE` with any write | Can conflict, even if the `MERGE` only appends |
| DDL with `SELECT` | DDL holds `Sch-M`; readers block, including `sys.tables` and `sys.objects` |

- Errors 24556 and 24706 are update conflicts. Retry with exponential backoff.
- DDL allowed in transactions: `CREATE`, `DROP`, `TRUNCATE`, `CTAS`, `sp_rename`, `ALTER`.
- Cross-warehouse transactions work within one workspace. Distributed, named and marked transactions and savepoints do not.
- To reduce conflicts, stage with `INSERT` into separate tables, then run one writer per target table.

## Statistics

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/statistics

| Object | Origin |
|---|---|
| `_WA_Sys_*` | Histogram, created synchronously at query time |
| `ACE-AverageColumnLength_*` | Automatic average column length |
| `ACE-Cardinality` | Automatic table cardinality |
| Your own name | Manual, single-column histogram |

- The automatic refresh threshold is the SQL Server 2016 one. Incremental and proactive refresh supplement it; proactive refresh is on by default.
- Inspect with `sys.stats`, `sys.stats_columns`, `STATS_DATE` and `DBCC SHOW_STATISTICS`.
- There is no multi-column alternative. When correlated predicates give bad estimates, materialize an intermediate result with `CTAS` instead of hunting for a statistic to create.
- After rolling back a large `INSERT` that was read in the transaction, update statistics.

## Load and layout

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/guidelines-warehouse-performance

- Prefer `COPY INTO`; `BULK INSERT` maps to it. Use many files of 100 MB to 1 GB. Load different tables in parallel.
- Batch trickle writes. Each small `INSERT`, `UPDATE` or `DELETE` writes its own Parquet file.
- Use the narrowest `varchar(n)`, integers instead of `decimal` where possible, matching join types and `NOT NULL`. Avoid `SELECT *`.
- Compaction and checkpoints are automatic. Compaction preemption (since October 2025) reduces conflicts with user writes, but one remains possible when an explicit transaction runs `INSERT` before `UPDATE`, `DELETE` or `MERGE`.
- Spark timestamps written before Spark 3.5.0 have no row-group statistics, so range predicates cannot prune. Rewrite those tables.
- `spark.databricks.delta.stats.collect=true` on Spark writes improves cardinality estimates.
- Capture plans with `SHOWPLAN_XML` in SSMS. Test `OPTION (FORCE DISTRIBUTED PLAN)` when you see a "non-scalable operation" warning.

## Data clustering (preview)

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/data-clustering

```sql
CREATE TABLE dbo.FactSales_c
WITH (CLUSTER BY (SoldAt, CustomerId))
AS SELECT SaleId, CustomerId, SoldAt, Amount FROM dbo.FactSales;
```

- Use 1 to 4 columns. Order does not matter, unlike a B-tree key.
- Choose mid- or high-cardinality columns from `WHERE` clauses. Equality joins do not benefit.
- Only the first 32 characters of a string count. `decimal` with precision above 18 gets no pushdown.
- Metadata is in `sys.index_columns`.

## V-Order

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/v-order

On by default. Disabling it affects the whole warehouse and is irreversible. Do it only in a separate write-heavy staging warehouse.

## Caching

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/caching

In-memory and SSD caches are automatic. There is no manual clear, so compare remote-scan counters instead of trying to force a cold run.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/result-set-caching

Result set caching is on by default for warehouses and SQL endpoints, with item-level and query-level controls (`SET RESULT_SET_CACHING ON|OFF`). Non-default session `SET` options disqualify a query, so drivers with different options can show different hit rates.

## Connectivity

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/connectivity

- TDS over TCP 1433 with Entra authentication only. Firewalls must classify it as MSSQL, not HTTPS.
- Idle connections close after 15 minutes, and open transactions roll back. The value is fixed.
- The limit is 2,048 user sessions per workspace, shared by all its warehouses and endpoints. Size connection pools for the workspace total.

## Workload management

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/workload-management

Resources split 50/50 between `SELECT` and non-`SELECT` pools by default. Admins can define custom SQL pools. For stronger isolation, expose the tables by shortcut in another workspace and query them there.

## Monitoring

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/query-insights

`queryinsights` views keep 30 days: `exec_requests_history`, `exec_sessions_history`, `long_running_queries`, `frequently_run_queries`, `sql_pool_insights`, `external_api_call_stats`. Export them if you need longer baselines.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/monitor-using-dmv

- Live state: `sys.dm_exec_connections`, `sys.dm_exec_sessions`, `sys.dm_exec_requests`, `sys.dm_tran_locks`.
- Non-admins see only their own sessions and requests, and not `dm_exec_connections`. An empty result can be a permission effect.
- Only a workspace Admin can run `KILL <session_id>`.

```sql
SELECT request_session_id, resource_type, request_mode, request_status
FROM sys.dm_tran_locks
WHERE request_mode = 'Sch-M' OR request_status = 'WAIT';
```

## Troubleshooting

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/troubleshoot-fabric-data-warehouse

- Transient connection errors: confirm the capacity is running, wait 5 to 10 minutes, and open a new connection.
- tempdb out of space: update statistics, narrow `GROUP BY` and `ORDER BY`, lower concurrency.
- A long query fails while returning rows: write it to a table with `CTAS`. If that succeeds, the problem is the client or front end.
- For support, collect workspace ID, statement ID, distributed request ID, error text and time.

## SQL analytics endpoint sync

> Source: https://learn.microsoft.com/en-us/fabric/data-engineering/sql-analytics-endpoint-performance

- One background sync instance serves each workspace. Many lakehouses, partitions or small files increase lag.
- Aim for partitions of about 1 GB or more. Avoid high-cardinality partition columns.
- Use auto compaction or scheduled `OPTIMIZE`. Spark Runtime 2.0 and later adapts target file size between 128 MB and 1 GB.
- `sys.sp_get_table_health_metrics` identifies tables that need maintenance.

## Retention and restore

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/data-retention

Retention is 1 to 120 days, default 30. It bounds time travel (`FOR TIMESTAMP AS OF`), clones, restore points and snapshots. Raising it does not recover removed versions, and the clock runs while the capacity is paused.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/restore-in-place

- System restore points are taken every 8 hours while active, so RPO is up to 8 hours. None are taken while paused or before a drop.
- Create a user-defined restore point before a pause, migration or large change.
- Restore-in-place **overwrites** the current warehouse.

## Sources

- https://learn.microsoft.com/en-us/fabric/data-warehouse/tsql-surface-area
- https://learn.microsoft.com/en-us/fabric/data-warehouse/limitations
- https://learn.microsoft.com/en-us/fabric/data-warehouse/data-types
- https://learn.microsoft.com/en-us/fabric/data-warehouse/table-constraints
- https://learn.microsoft.com/en-us/fabric/data-warehouse/temp-tables
- https://learn.microsoft.com/en-us/fabric/data-warehouse/transactions
- https://learn.microsoft.com/en-us/fabric/data-warehouse/statistics
- https://learn.microsoft.com/en-us/fabric/data-warehouse/guidelines-warehouse-performance
- https://learn.microsoft.com/en-us/fabric/data-warehouse/data-clustering
- https://learn.microsoft.com/en-us/fabric/data-warehouse/v-order
- https://learn.microsoft.com/en-us/fabric/data-warehouse/caching
- https://learn.microsoft.com/en-us/fabric/data-warehouse/result-set-caching
- https://learn.microsoft.com/en-us/fabric/data-warehouse/connectivity
- https://learn.microsoft.com/en-us/fabric/data-warehouse/workload-management
- https://learn.microsoft.com/en-us/fabric/data-warehouse/query-insights
- https://learn.microsoft.com/en-us/fabric/data-warehouse/monitor-using-dmv
- https://learn.microsoft.com/en-us/fabric/data-warehouse/troubleshoot-fabric-data-warehouse
- https://learn.microsoft.com/en-us/fabric/data-engineering/sql-analytics-endpoint-performance
- https://learn.microsoft.com/en-us/fabric/data-warehouse/data-retention
- https://learn.microsoft.com/en-us/fabric/data-warehouse/restore-in-place

Fetched: 2026-12-24
