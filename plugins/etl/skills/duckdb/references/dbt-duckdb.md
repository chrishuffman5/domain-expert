# dbt-duckdb

Read this when a dbt project runs on DuckDB: profile setup, file sources, external models, incremental strategies, DuckLake targets and CI. General dbt modelling is in the `dbt-core` skill. Baseline: dbt-duckdb 1.12.0 (2026-12-14), dbt Core 1.12, DuckDB 2.0.1.

## Contents
- Which adapter is installed
- Profile
- Sources that are files
- External models
- Incremental models
- DuckLake and other catalogs
- Python models and plugins
- CI
- Troubleshooting

## Which Adapter Is Installed

| | dbt Core v1 + `dbt-duckdb` | dbt v2 |
|---|---|---|
| Adapter | Python package from `github.com/duckdb/dbt-duckdb` | Built in |
| Extensions such as `httpfs` | Work through the profile | Not with the bundled driver; a separately installed DuckDB driver is needed |
| Plugins | Yes | No |
| Feature gaps | None | Some `dbt-duckdb` features are missing |

- **Run `dbt --version` first.** dbt v2 is now the default for new installations, so a tutorial for `dbt-duckdb` may not match what is installed.
- Everything below is about `dbt-duckdb` on dbt Core v1. Version 1.12 supports DuckDB 1.4.4 and later, and dropped Python 3.10.
- dbt Cloud does not offer DuckDB. Schedule these projects yourself.

## Profile

```yaml
demo:
  target: dev
  outputs:
    dev:
      type: duckdb
      path: dev.duckdb
      threads: 4
      external_root: out
      extensions: [httpfs]
      settings:
        memory_limit: 4GB
        TimeZone: UTC
      config_options:
        storage_compatibility_version: v1.5.0   # only if DuckDB 1.x must read the file
      secrets:
        - type: s3
          provider: credential_chain
          region: eu-west-1
          scope: s3://my-bucket
      retries:
        connect_attempts: 5
        query_attempts: 3
    ci:
      type: duckdb                              # no path: in-memory
      external_root: out_ci
```

- **`config_options` are passed when the database is opened; `settings` are applied after.** A new file has the 2.0 storage format unless the option above is set.
- **`threads` is the number of models built at the same time**, and each model already uses all of DuckDB's threads. Lower it first when a run is out of memory.
- `connect_attempts` waits for another process to release the file. It is not a replacement for scheduling one run at a time.
- On 2.0.1, use exact bucket names in `scope`. Name prefixes no longer match.
- The profile's `database` comes from the file name. `path: /tmp/a/dbfile.duckdb` gives the database `dbfile`, so renaming the file changes every fully qualified name.

## Sources That Are Files

```yaml
sources:
  - name: raw
    config:
      external_location: "data/{name}.parquet"
    tables:
      - name: orders
        columns:
          - name: id
            data_tests: [unique, not_null]
      - name: flights
        config:
          external_location: "read_csv('data/flights.csv', types = {'FlightDate': 'DATE'})"
          formatter: oldstyle
```

- `{{ source('raw', 'orders') }}` compiles to the file path or function call.
- **Set `formatter: oldstyle` when the call contains braces.** The default formatter reads `{'FlightDate': ...}` as a placeholder and fails with a `KeyError`. One such source that a model uses stopped every `dbt run`, also for unrelated models. With `oldstyle`, write a literal `%` as `%%`, for example in `dateformat = '%%Y-%%m-%%d'`.
- Tests on sources read the files directly, so bad input is caught before any model is built.
- Declare types in the `read_csv` call. Every trap in `ingestion.md` also applies here.

## External Models

```sql
{{ config(materialized='external', location='out/daily_orders.parquet') }}
select order_date, count(*) as orders from {{ ref('stg_orders') }} group by all
```

- **Create `external_root` before the first run.** A partitioned model failed with `Failed to create directory` when its parent folder did not exist.
- **External models cannot be incremental.** Each run writes the complete query result.
- **Partitioned output behaves like `COPY`.** With `options={'partition_by': 'd'}` the second run failed because the folder was not empty. Adding `'overwrite_or_ignore': true` kept the partitions that were not selected, and it also keeps stale files inside a partition. `'overwrite': true` removes all partitions. Read the option table in `loading.md` before choosing.
- **An empty result can appear as one row of `NULL`s** when the output is CSV, JSON or partitioned Parquet: the adapter writes it to keep the columns. Readers other than dbt have to filter it out.
- With an in-memory target, a partial run cannot see external models built by an earlier run. Add this to `dbt_project.yml`:

```yaml
on-run-start:
  - "{{ register_upstream_external_models() }}"
```

## Incremental Models

| Strategy | Use for | Tested behaviour with duplicate source keys |
|---|---|---|
| `merge` | Changed rows with a key | An existing key kept one arbitrary version; **new duplicates were both inserted** |
| `delete+insert` | Replacing all rows of a key | **All duplicates were inserted** |
| `append` | Events that never change | Every row is inserted, also on a rerun |
| `microbatch` | Time windows with `event_time` | Replaces the window; `unique_key` is not supported |

```sql
{{ config(materialized='incremental', incremental_strategy='merge', unique_key='order_id') }}
select * from {{ ref('stg_orders') }}
{% if is_incremental() %}
where updated_at >= (select max(updated_at) - interval 3 days from {{ this }})
{% endif %}
qualify row_number() over (partition by order_id order by updated_at desc) = 1
```

- **`unique_key` does not enforce anything.** Deduplicate in the model and add a `unique` test. Neither strategy raised an error on duplicates.
- Always overlap the watermark, as above. A strict `>` loses rows that arrive late.
- `microbatch` helps most on partitioned targets such as DuckLake. On DuckDB tables more parallel batches can be slower.
- `indexes` with `unique: True` makes DuckDB reject duplicates. With `on_schema_change: sync_all_columns`, dropping or retyping an indexed column needs `--full-refresh`.

## DuckLake and Other Catalogs

```yaml
    lake:
      type: duckdb
      path: "ducklake:lake.ducklake"
```

```sql
{{ config(materialized='incremental', incremental_strategy='delete+insert', unique_key='event_day',
          partitioned_by=['event_day'], sorted_by=['event_time']) }}
```

- `partitioned_by` and `sorted_by` apply to DuckLake only and are ignored with a warning elsewhere.
- Partitioning changes affect new data only. Run `--full-refresh` to rewrite the rest.
- Other databases go under `attach:` with an `alias`, then `database: <alias>` on the model. Catalogs that cannot rename tables or use transactions are configured with `capabilities`; Iceberg already defaults to no transactions, so a failed model can leave partial changes there.

## Python Models and Plugins

- Python models run inside the dbt process. `dbt.ref()` returns a DuckDB relation, and calling `.df()` on it loads everything into memory. Use `record_batch()` and return a `RecordBatchReader` for large tables.
- Built-in plugins read Excel, Google Sheets and SQLAlchemy sources, and register external models in AWS Glue. Glue registration handles one partition per run and does not discover others.

## CI

```bash
pip install "dbt-duckdb==1.12.0" "duckdb==2.0.1"
mkdir -p out_ci
dbt build --profiles-dir . --target ci
```

- Test with small fixtures that include the hard cases: duplicates, late rows, empty days and `NULL` keys.
- **Passing on DuckDB does not prove that a model works on another warehouse.** Functions, integer division, timestamp zones and `float` precision differ. Set `TimeZone: UTC` and the `duckdb_float_as_double` flag to reduce that, and keep one test run on the real warehouse.
- `dbt build` returns a non-zero exit code when a model or test fails. Upload `target/run_results.json` as an artifact.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `Could not set lock on file` | Another process has the file open: an IDE, a notebook, another run | Close it, or give each user and CI job its own `path` |
| `Directory "..." is not empty` | Second run of a partitioned external model | Choose an overwrite option on purpose |
| `Failed to create directory` | Parent of `location` is missing | Create it before `dbt run` |
| `Table with name ... does not exist` with `--select` on an in-memory target | Upstream models were not built in this process | `--select +model`, or a file target |
| `KeyError` on a source with `types = {...}` | Default string formatter | `formatter: oldstyle` |
| Out of memory | Several large models at once | Lower `threads`, set `memory_limit`, split the model |
| DuckDB 1.x tool cannot open the file | 2.0 storage format | `storage_compatibility_version` in `config_options`, then rebuild the file |

## Sources

- https://github.com/duckdb/dbt-duckdb (README and CHANGELOG, version 1.12.0)
- https://docs.getdbt.com/docs/local/connect-data-platform/duckdb-setup
- https://docs.getdbt.com/reference/resource-configs/duckdb-configs
- https://duckdb.org/2026/11/24/sproutme-faster-pipeline-testing.html

Fetched: 2026-12-25 (docs.getdbt.com pages read from their source repository, github.com/dbt-labs/docs.getdbt.com). File sources, external models, `merge` and `delete+insert` were run with dbt Core 1.12.8, dbt-duckdb 1.12.0 and DuckDB 2.0.1. DuckLake targets, S3, plugins and dbt v2 were not run.
