---
name: duckdb
description: "DuckDB as the engine of a data pipeline: loading CSV, JSON, Excel, Parquet and database tables, handling bad rows and changing schemas, cleaning and transforming in SQL, writing partitioned Parquet or Iceberg, Delta and DuckLake tables, upserts and history tables, safe reruns and backfills, dbt-duckdb projects, and scheduled or CI jobs. Use when someone wants to build, fix, schedule or speed up an ETL job with DuckDB, convert files, or move a Spark, pandas or warehouse job onto one machine. Do NOT use for DuckDB engine administration (upgrades, storage format, extensions, server setup, general SQL syntax): use the `duckdb` skill in the database plugin. Do NOT use for ad-hoc analysis, dashboards or BI tools on DuckDB: use the `duckdb` skill in the analytics plugin. Do NOT use for choosing between dbt, Spark and DuckDB with no engine picked: use this plugin's `transformation` skill."
license: MIT
---

# DuckDB for ETL

DuckDB runs a whole pipeline step inside one process: it reads files and databases, transforms with SQL, and writes files, tables or lakehouse formats. There is no server to run, so the job owns what a warehouse normally gives you: rerun safety, file publication, locking and secrets. This skill covers that part.

**Baseline: DuckDB 2.0 LTS, latest patch 2.0.1 (2026-11-20), and dbt-duckdb 1.12.0 (2026-12-14).** Items marked 2.0+ do not work on 1.x. Never build pipelines on 2.0.0: it could miss rows with `NULL` values when filtering tables in files written by 1.x, which 2.0.1 fixes.

## Routing

| Request | Go to |
|---|---|
| Read CSV, JSON, Excel, Parquet or a database; bad rows; changing schemas; only new files | `references/ingestion.md` |
| Partitioned output, reruns, backfills, `MERGE`, history tables, Iceberg, Delta, DuckLake | `references/loading.md` |
| dbt project on DuckDB, dbt in CI, external models | `references/dbt-duckdb.md` |
| Scheduling, exit codes, memory, containers, credentials, locks | `references/operations.md` |
| Encryption of staging files, connections and outputs; post-quantum status | `references/encryption.md` |
| Upgrades, storage versions, extension install, Quack server | `duckdb` skill, database plugin |
| Analytical SQL, dashboards, BI connections | `duckdb` skill, analytics plugin |
| dbt vs Spark vs DuckDB | `transformation` skill |
| Iceberg table design, maintenance and catalogs | `iceberg` skill |

## Traps That Lose or Duplicate Data

Each was reproduced on DuckDB 2.0.1. Check for them first in any review of a DuckDB pipeline.

| Trap | What happens | Do instead |
|---|---|---|
| `COPY ... (PARTITION_BY ..., OVERWRITE)` for one day | Deletes **every** partition under the target folder, not only the ones being written | Write into that partition's own folder, or use a table format |
| `OVERWRITE` when the query fails midway | The old files are already gone and nothing replaces them | Write to a new folder, validate, then switch readers |
| `OVERWRITE_OR_IGNORE` on a rerun | Replaces files with the same name and leaves all others, so old rows survive | Clear the partition first |
| `APPEND` on a retry | Writes the rows again under new file names | Make the partition the unit of replacement |
| `duckdb db < job.sql` | Keeps running after an error, so later statements work on incomplete data | `duckdb -bail db -f job.sql` |
| Catching an error, then calling `COMMIT` | `COMMIT` reports success but the transaction was rolled back | Let the error end the run, or call `ROLLBACK` and re-raise |
| `MERGE` with duplicate source keys | Matched rows get an arbitrary version; unmatched duplicates are all inserted | Deduplicate the source with `QUALIFY` |
| Reading many files with different columns | Columns that the first file lacks are dropped without an error | `union_by_name = true` |
| Letting CSV types be detected in production | `01/02/2026` became 1 February; a value past the sample fails the load | Declare `columns` or `types`, plus `dateformat` |

## First Decisions

1. **Does the work fit one machine?** Judge by the bytes one step reads and the size of its largest join or sort, not by total data size. Joins, sorts, aggregations and windows spill to disk. Test the heaviest step on the real machine before committing.
2. **What is the unit of rerun?** Choose a day, a file or a batch ID before writing SQL. Every load must be able to replace exactly that unit.
3. **Where does the output live?**
   - One consumer and one writer: a `.duckdb` file.
   - Other engines read it and it is only added to or replaced per partition: Parquet.
   - Updates, deletes, concurrent writers or atomic publication: DuckLake or Iceberg. Delta for appends only.
4. **SQL scripts or dbt?** A few statements: SQL files and a small runner. Many dependent models, tests and documentation: dbt-duckdb.
5. **Who else opens the database file?** Only one process can hold it for writing, and while it does no other process can open it, even read-only.

## A Pipeline Skeleton

Keep raw data unchanged, check it, then publish. Each stage can be rerun alone.

```sql
-- 1. Extract: declared types, rejected lines kept, source file recorded
CREATE OR REPLACE TABLE raw_orders AS
SELECT * FROM read_csv('landing/orders_*.csv',
    columns = {'order_id': 'BIGINT', 'customer_id': 'BIGINT', 'order_date': 'DATE',
               'amount': 'DECIMAL(12,2)', 'updated_at': 'TIMESTAMP'},
    header = true, dateformat = '%Y-%m-%d', filename = true, store_rejects = true);

-- 2. Transform: one row per key, latest version wins
CREATE OR REPLACE TABLE stg_orders AS
SELECT * EXCLUDE (filename), filename AS source_file
FROM raw_orders
QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY updated_at DESC, filename DESC) = 1;

-- 3. Check: error() stops the script and gives a non-zero exit code
SELECT CASE WHEN count(*) = 0 THEN error('stg_orders is empty') END FROM stg_orders;
SELECT CASE WHEN count(*) > 0 THEN error('orders without a customer: ' || count(*)) END
FROM stg_orders WHERE customer_id IS NULL;
SELECT CASE WHEN count(*) > 100 THEN error('too many rejected lines: ' || count(*)) END
FROM reject_errors;

-- 4. Load: all or nothing
CREATE TABLE IF NOT EXISTS orders AS FROM stg_orders LIMIT 0;
BEGIN;
DELETE FROM orders WHERE order_date IN (SELECT DISTINCT order_date FROM stg_orders);
INSERT INTO orders BY NAME FROM stg_orders;
COMMIT;
```

- **The delete-then-insert step is only right when the extract holds complete days.** If the source sends changed rows only, use the `MERGE` below.
- **Run checks before the load transaction.** Any error inside an explicit transaction aborts all of it on 2.0.
- **A transaction can write to one attached database only.** Stage in the target database, or accept separate commits.
- **`COPY` output is not part of the transaction.** A rollback does not remove files already written.

## Reading Sources

```sql
SELECT * FROM read_parquet('in/**/*.parquet', union_by_name = true, filename = true);
SELECT * FROM read_json('in/events.jsonl', format = 'newline_delimited',
                        columns = {'id': 'BIGINT', 'payload': 'JSON'});
SELECT * FROM read_csv('in/*.csv', all_varchar = true);      -- land as text, cast later
SELECT * FROM read_csv('in/late_*.csv', allow_empty = true);  -- 2.0+: no files is not an error
```

| Source | Use | Watch for |
|---|---|---|
| Parquet | `read_parquet` | Types come from the file; add `union_by_name` when schemas drift |
| CSV | `read_csv` with `columns` | Detection samples the start of the file only |
| JSON | `read_json` with `columns` | `ignore_errors` returns a bad line as a row of `NULL`s |
| Excel | `read_xlsx` (`excel` extension) | Numbers arrive as `DOUBLE`; name the `sheet` and `range` |
| PostgreSQL, MySQL, SQLite | `ATTACH ... (READ_ONLY)` | A large scan opens several connections to PostgreSQL |
| Other databases | `odbc` extension | Needs the vendor's ODBC driver |

Prefer attaching a database over exporting it. If the source system has a bulk export, export to Parquet. Never insert row by row in a loop for more than about 100,000 rows.

## Transforming

```sql
-- Bad values become a quarantine table instead of a failed job or silent NULLs
CREATE OR REPLACE TABLE quarantine AS
SELECT * FROM landed
WHERE try_cast(id AS BIGINT) IS NULL
   OR (amount IS NOT NULL AND try_cast(replace(amount, ',', '') AS DECIMAL(12,2)) IS NULL);

-- Combine sources whose columns differ
SELECT * FROM shop_a UNION ALL BY NAME SELECT * FROM shop_b;
```

- **`TRY_CAST` hides problems unless you count them.** Pair each one with a quarantine table or a check on new `NULL`s.
- **Set `TimeZone` explicitly.** Otherwise the machine's zone decides how `TIMESTAMPTZ` values convert to dates, and a laptop and a CI runner disagree.
- **Split a heavy statement with several joins and windows into temporary tables.** Several memory-hungry operators in one query are the common cause of out-of-memory errors.
- Analytical patterns such as sessions, gap filling and rollups are in the analytics plugin's `duckdb` skill.

## Upserts

```sql
MERGE INTO orders AS t
USING (
    SELECT * FROM stg_orders
    QUALIFY row_number() OVER (PARTITION BY order_id ORDER BY updated_at DESC) = 1
) AS s
USING (order_id)
WHEN MATCHED AND s.updated_at > t.updated_at THEN UPDATE
WHEN NOT MATCHED THEN INSERT BY NAME
RETURNING merge_action, order_id;
```

- **Always deduplicate the source.** 2.0.1 applies every match without an error, and 2.0.0 raised one, so a job tested on 2.0.0 can go quiet on 2.0.1.
- **Always guard updates with a version or timestamp column** so a late, older file cannot overwrite newer data.
- `WHEN NOT MATCHED BY SOURCE THEN DELETE` is safe only when the source is a full snapshot. With a partial extract it deletes everything that was not in the extract.

## Writing Files

```sql
-- Whole dataset to a new folder for this run
COPY orders TO 'out/orders_run_20261225'
    (FORMAT parquet, COMPRESSION zstd, PARTITION_BY (order_date), ORDER_BY (customer_id), RETURN_FILES);

-- Replace one partition only: target its folder and leave the partition column out
COPY (SELECT * EXCLUDE (order_date) FROM orders WHERE order_date = DATE '2026-01-02')
TO 'out/orders/order_date=2026-01-02'
    (FORMAT parquet, COMPRESSION zstd, PER_THREAD_OUTPUT, OVERWRITE);
```

- **Partition by what reruns replace and readers filter on**, usually a date. Aim for at least 100 MB per partition.
- **Create the parent folder first.** `COPY` creates the last folder of a local path, not the ones above it.
- **`OVERWRITE` is not supported on object storage.** Write each run under a new prefix, or use a table format. `references/loading.md` has the patterns.
- `ORDER_BY` and `PARTITION_PATH` are 2.0+.
- A single-file `COPY` to a local disk is safe to rerun: a failed write left the old file in place.

## Running Jobs

```bash
duckdb -no-init -bail warehouse.duckdb -f transform.sql
```

- **`-no-init` keeps a developer's `~/.duckdbrc` from changing the job.** `getenv('RUN_DATE')` reads parameters from the environment, in the CLI only.
- **Give one job at a time the database file.** Set the orchestrator's concurrency for that file to 1, or give each task its own file and publish Parquet between tasks.
- **Set `memory_limit`, `threads` and `temp_directory` in containers.** Leave room for the rest of the process, and plan 1 to 4 GB of memory per thread.
- **Pin the DuckDB version** in the image and use the same version for every process that opens the file. DuckDB 1.x cannot read files that 2.0 creates unless you set `storage_compatibility_version`.

## dbt-duckdb

```yaml
demo:
  target: dev
  outputs:
    dev:
      type: duckdb
      path: dev.duckdb
      threads: 4
      external_root: out        # create this folder before the first run
      settings:
        memory_limit: 4GB
        TimeZone: UTC
```

- **`dbt-duckdb` belongs to dbt Core v1.** dbt v2 has its own built-in DuckDB adapter with a smaller feature set, so check which one is installed before giving advice.
- **`external` models cannot be incremental.** Each run writes the whole result to its location.
- **The default `external` options fail on the second partitioned run** because the folder is not empty.
- Read `references/dbt-duckdb.md` for sources, incremental strategies, DuckLake targets and CI.

## Moving a Job Off Spark or pandas

| Keep Spark | DuckDB is a good candidate |
|---|---|
| One step must shuffle more than one machine can spill to local disk | The step fits one machine with fast local disk |
| Losing a machine midway must not restart the step | Restarting the step is acceptable |
| Continuous streaming | Scheduled batches or micro-batches |
| Heavy custom Scala or Python per row | Logic that fits SQL, with small Python steps |

1. Move one job, not the platform. Pick one that is mostly SQL over Parquet.
2. Run both side by side and compare row counts, sums and a hash per partition.
3. Compare cost with the real machine size, including the disk needed for spilling.
4. Watch for differences: sort order of `NULL`s, division by zero and time zone defaults can differ between engines.

DuckDB does not distribute one query over several machines. The analytics plugin's `duckdb` skill covers the early scale-out options.

## Review Checklist

- [ ] Rerunning the same unit twice gives the same row counts
- [ ] A failure at any statement leaves the previous output readable
- [ ] CSV and JSON types are declared, and rejected rows are counted
- [ ] Source keys are deduplicated before `MERGE`
- [ ] No partitioned `OVERWRITE` against a folder that holds other partitions
- [ ] The runner stops at the first error and returns a non-zero exit code
- [ ] Credentials come from a provider chain or the environment, not from the SQL
- [ ] DuckDB and extension versions are pinned

## Official Vendor Sources
Cite and fetch only these domains for DuckDB; anything else needs owner vetting.
- Vendor: DuckDB project (DuckDB Foundation / DuckDB Labs). For dbt itself: dbt Labs.
- Domains: `duckdb.org`, `ducklake.select`, `github.com/duckdb`, `docs.getdbt.com`
- Key pages: https://duckdb.org/docs/2.0/sql/statements/copy.html, https://duckdb.org/docs/2.0/data/partitioning/partitioned_writes.html, https://duckdb.org/docs/2.0/data/csv/reading_faulty_csv_files.html, https://duckdb.org/docs/2.0/sql/statements/merge_into.html, https://github.com/duckdb/dbt-duckdb

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, DuckDB's docs make no PQC statement (secrets manager, ATTACH encryption and Quack security pages checked). In a pipeline the exposure is `httpfs`/cloud-storage reads and writes (S3, GCS, Azure) and attached remote databases: whatever TLS stack those extensions use decides PQC, and the files themselves sit in object storage under the provider's (symmetric) encryption.

- **Always verify the object-store endpoint and the client side** (`openssl s_client -tls1_3 -groups X25519MLKEM768`) rather than assuming; keep secrets in `CREATE SECRET` with a provider chain, not in pipeline code.
- For engine-level TLS and extension detail see the `duckdb` skill in the database plugin.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Sources

- https://duckdb.org/2026/11/20/announcing-duckdb-201.html
- https://duckdb.org/docs/2.0/sql/statements/copy.html
- https://duckdb.org/docs/2.0/data/partitioning/partitioned_writes.html
- https://duckdb.org/docs/2.0/data/csv/reading_faulty_csv_files.html
- https://duckdb.org/docs/2.0/data/multiple_files/combining_schemas.html
- https://duckdb.org/docs/2.0/sql/statements/merge_into.html
- https://duckdb.org/docs/2.0/connect/concurrency.html
- https://duckdb.org/docs/2.0/guides/performance/environment.html
- https://github.com/duckdb/dbt-duckdb
- https://docs.getdbt.com/docs/local/connect-data-platform/duckdb-setup

Fetched: 2026-12-25 (duckdb.org pages read from their source repository, github.com/duckdb/duckdb-web). SQL examples and the trap table were run on DuckDB 2.0.1.
