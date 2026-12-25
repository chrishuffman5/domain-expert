# Running DuckDB Jobs

Read this when scheduling a DuckDB job, or when one fails with lock, memory, credential or version errors. Baseline: DuckDB 2.0.1.

## Contents
- Command line runner
- Python runner
- Orchestrators
- Locks and concurrency
- Memory and disk
- Containers
- Credentials
- Troubleshooting

## Command Line Runner

```bash
export RUN_DATE=2026-12-25
duckdb -no-init -bail warehouse.duckdb -f transform.sql
```

| Invocation | After an error (tested on 2.0.1) | Exit code |
|---|---|---|
| `duckdb db -f job.sql` | Stops | 1 |
| `duckdb db -c "..."` | Stops | 1 |
| `duckdb db < job.sql` | **Runs the remaining statements** | 1 |
| `duckdb -bail db < job.sql` | Stops | 1 |

- **Always pass `-bail`,** so that a later change from `-f` to standard input stays safe.
- **Statements before the error stay committed** unless they are inside `BEGIN` and `COMMIT`.
- Read parameters with `getenv('RUN_DATE')`. It exists in the CLI only; pass parameters through the API in Python.
- The CLI switches to a compact output for AI agents when it finds an agent's environment variable. Pass `-csv` or `-json` when another program reads the output.

## Python Runner

```python
import duckdb

def run(db: str, run_date: str) -> None:
    config = {"memory_limit": "8GB", "threads": 4, "temp_directory": "/scratch/duckdb"}
    with duckdb.connect(db, config=config) as con:
        con.execute("SET TimeZone = 'UTC'")
        con.execute("BEGIN")
        try:
            con.execute("DELETE FROM orders WHERE order_date = ?", [run_date])
            con.execute("INSERT INTO orders BY NAME SELECT * FROM stg_orders WHERE order_date = ?", [run_date])
            con.execute("COMMIT")
        except Exception:
            con.execute("ROLLBACK")
            raise
```

- **Always re-raise.** After an error on 2.0 the transaction is lost, and a later `COMMIT` returns normally although nothing was saved.
- Pass values as parameters. Identifiers and file names built from input need an allowlist.
- Use one connection per thread (`con.cursor()`), not one shared connection.
- Query pandas, Polars and Arrow data by variable name. Return Arrow batches for results that do not fit in memory.
- The 2.0 Python client needs Python 3.11 or later.

## Orchestrators

DuckDB runs inside the task, so the worker needs the memory, disk and network that the job needs. This applies to any orchestrator.

- **Limit concurrency to 1 for each database file.** Use the orchestrator's pool, queue or concurrency setting.
- **Do not share a `.duckdb` file between workers on different machines.** Pass Parquet or a table format between tasks.
- **One task per rerun unit**, with the run date as a parameter. Never use the current date inside the SQL, or backfills load the wrong day.
- Retry on lock, network and conflict errors. Do not retry on conversion or constraint errors.
- Log rows read, rejected, inserted, updated and deleted for each run.
- Airflow detail is in the `airflow` skill.

## Locks and Concurrency

- One process can open a file for writing. While it does, **every other process fails, read-only ones too**.
- Several processes can open the file at the same time when all use `access_mode = 'READ_ONLY'`.
- Inside one process, threads can append at the same time. Two that update the same rows get a conflict error, and the loser has to run again.
- Never put a database file that is being written on NFS or SMB.

When several processes have to write, choose one of these:

| Option | Fits |
|---|---|
| Each job writes Parquet, and one job loads it | Most batch pipelines |
| DuckLake with a PostgreSQL catalog | Many writers, shared storage |
| Quack server | Clients that need one live database. The FAQ still calls it beta |

To refresh a file that others read, build a new file and swap it in by rename. The analytics plugin's `duckdb` skill describes this in its `bi-serving.md`.

## Memory and Disk

| Setting | Default | Change it when |
|---|---|---|
| `memory_limit` | 80% of RAM | Other processes share the machine, or a container limit applies |
| `threads` | CPU cores | Less than 1 GB per thread is available. Join-heavy work wants 3 to 4 GB |
| `temp_directory` | Beside the database file, `.tmp` when in-memory | The default disk is small or slow |
| `max_temp_directory_size` | 90% of free disk | Spilling must not fill a shared disk |
| `preserve_insertion_order` | `true` | A load or export much larger than memory fails. Set `false` if order does not matter |

For an out-of-memory error, work in this order:

1. Set `preserve_insertion_order = false` for large loads and exports.
2. Lower `threads`. Fewer threads need less memory at once.
3. Split the statement: write the result of the biggest join to a table, then continue.
4. Check for `string_agg` and aggregates with an `ORDER BY` over large groups. They cannot spill to disk.
5. Lower `partitioned_write_max_open_files` for writes with many partitions.
6. Process one partition at a time.

`memory_limit` covers DuckDB's buffer manager, not everything the process allocates. Keep it below the container limit.

## Containers

- Set `memory_limit` and `threads` explicitly from the container's limits.
- Mount a local SSD volume and point `temp_directory` at it. A read-only root filesystem breaks spilling.
- **Install extensions while building the image** (`INSTALL httpfs; INSTALL postgres;`) and only `LOAD` them at run time. Otherwise each start downloads them, and an outage or a blocked host stops the job.
- Extensions belong to one exact DuckDB version. Rebuild the image when the version changes.
- In-memory databases suit jobs that read files and write files. There is no file to lock or clean up, and they still spill to disk.

## Credentials

```sql
CREATE SECRET lake (TYPE s3, PROVIDER credential_chain, REGION 'eu-west-1', SCOPE 's3://my-bucket');
SELECT name, type, provider, scope FROM duckdb_secrets();
```

- Use the machine's or pod's role through `credential_chain`. Static keys are the last resort, and then only from the orchestrator's secret store.
- **Never use `CREATE PERSISTENT SECRET` on a shared worker.** It is stored unencrypted on disk.
- Never log the full SQL of statements that create secrets or attach databases.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Could not set lock on file` | Another process has the file open; the message shows its PID | Limit concurrency, close the IDE or notebook |
| `Out of Memory Error` | See the list above | Same |
| Job "succeeded" but the table is unchanged | An error was caught before `COMMIT` | Re-raise errors |
| Row counts double after a retry | `APPEND`, or an insert without a ledger | Make the load replace its unit |
| Other days vanished from the output | Partitioned `OVERWRITE` | Restore from the source or bucket versioning, then see `loading.md` |
| Access denied from S3 after upgrading to 2.0.1 | Secret scope is a name prefix | Use the exact bucket name |
| `version number 69` error in another tool | It uses DuckDB 1.x | Upgrade it, or create the file with `storage_compatibility_version` |
| Dates off by one day between environments | Different session time zones | `SET TimeZone = 'UTC'` everywhere |

## Sources

- https://duckdb.org/docs/2.0/clients/cli/arguments.html
- https://duckdb.org/docs/2.0/clients/cli/agent_mode.html
- https://duckdb.org/docs/2.0/connect/concurrency.html
- https://duckdb.org/docs/2.0/sql/statements/transactions.html
- https://duckdb.org/docs/2.0/guides/performance/how_to_tune_workloads.html
- https://duckdb.org/docs/2.0/guides/performance/environment.html
- https://duckdb.org/docs/2.0/configuration/secrets_manager.html
- https://duckdb.org/docs/2.0/core_extensions/aws/credential_chain.html
- https://duckdb.org/docs/2.0/clients/python/overview.html

Fetched: 2026-12-25 (read from the documentation's source repository, github.com/duckdb/duckdb-web). Exit codes, locking and the `COMMIT` behaviour were observed on DuckDB 2.0.1 on Linux.
