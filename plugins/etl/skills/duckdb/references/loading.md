# Loading, Reruns and Lakehouse Targets

Read this when a job writes: replacing partitions, publishing files safely, upserts, history tables, and writing Iceberg, Delta or DuckLake. Baseline: DuckDB 2.0.1.

## Contents
- Choose a load pattern
- Partitioned Parquet: what each option does
- Publishing files safely
- Replace a slice of a table
- Upserts with MERGE
- History tables (SCD type 2)
- Lakehouse targets
- File layout

## Choose a Load Pattern

| Source delivers | Pattern | Rerun safe because |
|---|---|---|
| Everything, every time | `CREATE OR REPLACE TABLE` | The table is replaced in one step |
| Complete days or batches | Delete the slice and insert it, in one transaction | The slice is replaced |
| Changed rows with a key | `MERGE` on a deduplicated source | The key decides, and the timestamp guard ignores old rows |
| Events that never change | Insert plus a file ledger in one transaction | A known file is skipped |
| Current state, and history is needed | SCD type 2 | Only changed rows open a new version |

## Partitioned Parquet: What Each Option Does

Results of loading one day into a folder that already holds three days:

| Option | Other days | Same day | Verdict |
|---|---|---|---|
| none | Kept | Error: directory is not empty | Safe, first load only |
| `OVERWRITE` | **Deleted** | Replaced | Full reloads only, and see the failure case below |
| `OVERWRITE_OR_IGNORE` | Kept | Same file names replaced, **other old files remain** | Wrong totals when the file count or names change |
| `APPEND` | Kept | **Rows added again** | Only for data that was never loaded before |
| Write to `day=.../` with `OVERWRITE` | Kept | Replaced | Correct on a local disk |

- **`OVERWRITE` deletes before it writes.** When a query failed midway in a test, the folder was left with no files at all.
- **An empty result writes no partition.** If a source correctly returns zero rows for a day, `OVERWRITE_OR_IGNORE` leaves the old day in place. Delete the partition explicitly.
- `OVERWRITE` is not supported on object storage.
- `PER_THREAD_OUTPUT` cannot be combined with `PARTITION_BY`.

## Publishing Files Safely

Readers must never see half a result. Write somewhere new, check it, then switch.

```sql
-- 1. Write this run to its own folder
COPY orders TO 'out/orders_run_20261225'
    (FORMAT parquet, COMPRESSION zstd, PARTITION_BY (order_date), RETURN_FILES);

-- 2. Check what was written, not what was meant to be written
SELECT CASE WHEN (SELECT count(*) FROM 'out/orders_run_20261225/**/*.parquet')
              <> (SELECT count(*) FROM orders)
       THEN error('row count mismatch in published files') END;
```

3. Switch readers: rename the folder on a local disk, or update a view or pointer file that names the current run.
4. Delete old runs after the longest reader has finished.

On object storage there is no atomic folder rename. Use the pointer approach, or a table format, which solves the same problem properly.

`RETURN_FILES` lists the files written and `RETURN_STATS` adds row counts and column statistics. Store them with the run for later audits.

## Replace a Slice of a Table

```sql
BEGIN;
DELETE FROM orders WHERE order_date = DATE '2026-01-02';
INSERT INTO orders BY NAME SELECT * FROM stg_orders WHERE order_date = DATE '2026-01-02';
COMMIT;
```

- Readers in the same process see the old slice until `COMMIT`.
- Derive the slice from the run's parameter, not from the staged data. If the source returns no rows for the day, a slice taken from the staged data deletes nothing.
- Deleting and inserting the same primary keys in one transaction works on 2.0.1.

## Upserts with MERGE

The basic form is in `SKILL.md`. Tested behaviour on 2.0.1:

| Source has | Result |
|---|---|
| Two rows for an existing key | One of them wins, without an error and without a fixed order |
| Two rows for a new key, no primary key on the target | **Both are inserted** |
| Two rows for a new key, primary key on the target | Constraint error |

```sql
-- Source is a full snapshot: also remove what disappeared
MERGE INTO products AS t
USING stg_products AS s
USING (product_id)
WHEN MATCHED AND t.name IS DISTINCT FROM s.name THEN UPDATE
WHEN NOT MATCHED THEN INSERT BY NAME
WHEN NOT MATCHED BY SOURCE THEN DELETE
RETURNING merge_action, product_id;
```

- `IS DISTINCT FROM` treats `NULL` as a value. With `<>`, a change to or from `NULL` is missed.
- Save the counts per `merge_action`. A sudden rise in deletes is the first sign of a truncated snapshot, so check the snapshot's row count before merging.

## History Tables (SCD Type 2)

```sql
SET VARIABLE run_ts = TIMESTAMP '2026-02-01 00:00:00';

BEGIN;
-- Close versions that changed or disappeared
MERGE INTO dim_customer AS t
USING stg_customer AS s
ON t.customer_id = s.customer_id AND t.is_current
WHEN MATCHED AND t.name IS DISTINCT FROM s.name
    THEN UPDATE SET valid_to = getvariable('run_ts'), is_current = false
WHEN NOT MATCHED BY SOURCE AND t.is_current
    THEN UPDATE SET valid_to = getvariable('run_ts'), is_current = false;

-- Open a version for every key that has no current row
INSERT INTO dim_customer BY NAME
SELECT customer_id, name, getvariable('run_ts') AS valid_from, NULL::TIMESTAMP AS valid_to, true AS is_current
FROM stg_customer s
WHERE NOT EXISTS (FROM dim_customer d WHERE d.customer_id = s.customer_id AND d.is_current);
COMMIT;
```

- Leave out the `NOT MATCHED BY SOURCE` branch when the source sends only changes.
- Use the run's logical date, not `now()`, so that a rerun gives the same history.
- In a dbt project, use `dbt snapshot` instead.

## Lakehouse Targets

| | DuckLake | Iceberg | Delta |
|---|---|---|---|
| Insert | Yes | Yes, through a REST catalog | Yes |
| Update, delete, `MERGE` | Yes | Yes, merge-on-read only | **No** |
| Create tables | Yes | Yes | Yes (2.0+) |
| Several DuckDB writers | Yes, with PostgreSQL as the catalog | Yes, the catalog decides | A conflict fails at `COMMIT`; run it again |
| Choose it when | DuckDB does most of the work | Several engines share the tables | Spark or Databricks owns the table and DuckDB adds to it |

### DuckLake

```sql
ATTACH 'ducklake:metadata.ducklake' AS lake (DATA_PATH 'lake_files');
CREATE TABLE IF NOT EXISTS lake.events (id BIGINT, day DATE, value VARCHAR);
ALTER TABLE lake.events SET PARTITIONED BY (day);

BEGIN;
DELETE FROM lake.events WHERE day = DATE '2026-01-02';
INSERT INTO lake.events VALUES (1, DATE '2026-01-02', 'reloaded');
COMMIT;

FROM ducklake_snapshots('lake');
```

- This is the simplest way to get an atomic partition replace on object storage.
- The metadata file is a DuckDB database with the usual one-writer rule. Use PostgreSQL as the catalog when several processes write.
- `ALTER TABLE ... SET PARTITIONED BY` affects new data only.

### Iceberg

- **Writing needs an attached REST catalog.** A table read by path with `iceberg_scan` is read-only.
- Updates and deletes write positional deletes. They fail on a table whose `write.update.mode` or `write.delete.mode` is not `merge-on-read`, and copy-on-write is not supported.
- Deletes make later reads slower until the table is compacted. The `iceberg` skill covers maintenance.
- `COPY FROM DATABASE local_db TO iceberg_catalog` copies a whole database.

### Delta

```sql
ATTACH 's3://my-bucket/events' AS events (TYPE delta);
BEGIN;
CALL delta_set_transaction_version('events', 'nightly_events', 42::UBIGINT, 41::UBIGINT);
INSERT INTO events SELECT * FROM stg_events;
COMMIT;
```

- **Use `delta_set_transaction_version` for every scheduled append.** The commit succeeds only if the last recorded version is the one expected, so a retry cannot write the batch twice. The first run passes `NULL::UBIGINT` as the expected version.
- `UPDATE`, `DELETE`, `MERGE` and `CREATE OR REPLACE TABLE` are not supported.
- **A mistyped path attaches without an error** as an empty database. Check that the table can be read before the first insert.

## File Layout

- Aim for at least 100 MB per partition. Thousands of small partitions are slow to write and slower to read.
- Sort by the column readers filter on next (`ORDER_BY` in `COPY`, 2.0+), so that readers can skip row groups.
- Use `COMPRESSION zstd` for data that is kept. The default is `snappy`.
- Each partitioned write keeps up to 100 files open (`partitioned_write_max_open_files`). Lower it when a write with many partitions runs out of memory.
- `PARTITION_PATH` (2.0+) writes layouts such as `2026/01/02/` for consumers that cannot read `day=2026-01-02`. The column is then no longer recoverable from the path, so also set `WRITE_PARTITION_COLUMNS`.

## Sources

- https://duckdb.org/docs/2.0/sql/statements/copy.html
- https://duckdb.org/docs/2.0/data/partitioning/partitioned_writes.html
- https://duckdb.org/docs/2.0/sql/statements/merge_into.html
- https://duckdb.org/docs/2.0/sql/statements/transactions.html
- https://duckdb.org/docs/2.0/sql/statements/attach.html
- https://duckdb.org/docs/2.0/core_extensions/ducklake.html
- https://duckdb.org/docs/2.0/core_extensions/iceberg/writing_to_iceberg.html
- https://duckdb.org/docs/2.0/core_extensions/delta.html
- https://duckdb.org/docs/2.0/connect/concurrency.html
- https://duckdb.org/2026/11/20/announcing-duckdb-201.html

Fetched: 2026-12-25 (read from the documentation's source repository, github.com/duckdb/duckdb-web). The option table and `MERGE` results were observed on DuckDB 2.0.1 on a local disk, and DuckLake on 2.0.0. The Iceberg and Delta parts come from the documentation and were not run.
