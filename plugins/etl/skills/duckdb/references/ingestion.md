# Ingestion with DuckDB

Read this when a job reads files or databases: declaring types, keeping bad rows, handling changing schemas, and loading only what is new. Baseline: DuckDB 2.0.1.

## Contents
- CSV
- Rejected rows
- Several files and changing schemas
- Loading only new files
- JSON
- Excel
- Databases
- Object storage

## CSV

Two safe approaches. Pick one per feed and use it everywhere.

```sql
-- A. Strict: the contract is in the SQL, and a surprise stops the job
CREATE OR REPLACE TABLE raw_sales AS
SELECT * FROM read_csv('landing/sales_*.csv',
    header = true, delim = ',', dateformat = '%d/%m/%Y',
    columns = {'code': 'VARCHAR', 'sold_on': 'DATE', 'amount': 'DECIMAL(12,2)'});

-- B. Land as text, then cast with checks
CREATE OR REPLACE TABLE landed_sales AS
SELECT * FROM read_csv('landing/sales_*.csv', header = true, all_varchar = true, filename = true);

SELECT code,
       strptime(sold_on, '%d/%m/%Y')::DATE           AS sold_on,
       replace(amount, ',', '')::DECIMAL(12,2)       AS amount
FROM landed_sales;
```

- **Detection is for exploration.** It reads a sample (20,480 rows by default), so a column of numbers with `N/A` on row 30,000 is typed `BIGINT` and fails late. `sample_size = -1` reads everything first, which costs a second pass and turns the column into `VARCHAR`.
- **Ambiguous dates are guessed.** `01/02/2026` was read as 1 February in a test. Always give `dateformat`.
- `types = {'code': 'VARCHAR'}` overrides single columns and leaves the rest detected.
- `COPY tbl FROM 'file.csv'` uses the table's column types and skips type detection.
- Compressed CSV cannot be read in parallel the way plain CSV can. Ask for Parquet, or several smaller files.

## Rejected Rows

`store_rejects = true` skips lines that do not parse and records them in two temporary tables.

```sql
CREATE OR REPLACE TABLE raw_people AS
SELECT * FROM read_csv('people.csv', header = true,
    columns = {'id': 'INTEGER', 'age': 'INTEGER'}, store_rejects = true);

CREATE TABLE IF NOT EXISTS rejects_log
    (run_id VARCHAR, file_path VARCHAR, line UBIGINT, column_name VARCHAR, error_type VARCHAR, csv_line VARCHAR);

INSERT INTO rejects_log
SELECT '2026-12-25', s.file_path, e.line, e.column_name, e.error_type::VARCHAR, e.csv_line
FROM reject_errors e JOIN reject_scans s USING (scan_id, file_id);
```

- **Copy the rejects into a permanent table in the same connection.** The two tables are temporary and disappear with it.
- **They accumulate.** A second scan in the same connection adds rows with a new `scan_id`. Drop both tables, or filter on `scan_id`, before counting.
- **Only columns that are read get checked.** `SELECT count(*)` on a file with a bad value counted the bad line as valid and recorded no reject. Validate on the full load, not on a count.
- One line with two errors makes two rows. Count `DISTINCT (file_id, line)` for a line count.
- `ignore_errors = true` skips the same lines and records nothing. Never use it in a pipeline.
- `rejects_limit` caps the number of recorded lines, and `rejects_line_size_limit` (2.0+) caps the stored text at 10,000 characters by default. Rejected lines can hold personal data, so give the log the same protection as the source.

## Several Files and Changing Schemas

By default the first file sets the schema:

| A later file has | Default result | With `union_by_name = true` |
|---|---|---|
| An extra column | The column is **dropped silently** | Added, `NULL` for the other files |
| A missing column | Error: schema mismatch | Filled with `NULL` |

```sql
-- Detect drift before loading
SELECT name, count(DISTINCT file_name) AS files
FROM parquet_schema('in/*.parquet')
WHERE num_children IS NULL
GROUP BY name
ORDER BY files;

-- Load into a fixed table: missing columns become NULL, unknown columns stop the job
INSERT INTO target BY NAME
SELECT * FROM read_parquet('in/*.parquet', union_by_name = true);
```

- `INSERT ... BY NAME` fails on a column the table does not have. That is a useful alarm: add the column on purpose.
- `union_by_name` has to look at every file before it starts, which is slow over thousands of small remote files.
- Folders such as `day=2026-01-02` are detected as partition columns. Set `hive_types = {'day': 'DATE'}` when the type matters, and filter on them so that other files are not opened.
- `read_parquet('folder')` reads the folder and all its subfolders.

## Loading Only New Files

Keep a ledger in the target database and update it in the same transaction as the data. Then a crash can never load a file twice or skip one.

```sql
CREATE TABLE IF NOT EXISTS loaded_files (file VARCHAR PRIMARY KEY, loaded_at TIMESTAMPTZ DEFAULT now());

SET VARIABLE new_files = (
    SELECT coalesce(list(file ORDER BY file), [])
    FROM glob('landing/orders_*.csv')
    WHERE file NOT IN (SELECT file FROM loaded_files)
);
```

```python
import duckdb

con = duckdb.connect("warehouse.duckdb")
new_files = [r[0] for r in con.execute("""
    SELECT file FROM glob('landing/orders_*.csv')
    WHERE file NOT IN (SELECT file FROM loaded_files) ORDER BY file
""").fetchall()]

if new_files:                       # an empty list is an error in read_csv
    con.execute("BEGIN")
    try:
        con.execute("INSERT INTO orders_raw BY NAME "
                    "SELECT * FROM read_csv(?, union_by_name = true, filename = 'source_file')", [new_files])
        con.executemany("INSERT INTO loaded_files (file) VALUES (?)", [[f] for f in new_files])
        con.execute("COMMIT")
    except Exception:
        con.execute("ROLLBACK")
        raise
```

- **Producers must publish complete files.** A glob also picks up a file that is still being written. Ask producers to write under another name or folder and rename at the end.
- A file name alone does not notice a corrected file sent under the same name. Store the size or a hash if that happens.
- For tables with a reliable update timestamp, use a watermark instead: read `max(updated_at)` from the target, subtract an overlap for late rows, and `MERGE` the result.

## JSON

```sql
-- Known shape: declare it
SELECT * FROM read_json('events.jsonl', format = 'newline_delimited',
    columns = {'id': 'BIGINT', 'ts': 'TIMESTAMP', 'user': 'STRUCT(id BIGINT, country VARCHAR)'});

-- JSON stored as text in a column: infer, adjust, then convert once
SET VARIABLE shape = (
    SELECT json_merge_patch(json_group_structure(payload::JSON), '{"ts": "TIMESTAMP"}')
    FROM api_events
);
CREATE OR REPLACE TABLE events_typed AS
SELECT id, unnest(json_transform(payload, getvariable('shape'))) FROM api_events;
```

- **`ignore_errors = true` does not drop a malformed line. It returned a row of `NULL`s in a test.** Filter on a required key and count what was removed.
- `json_transform` turns a value it cannot convert into `NULL`. `json_transform_strict` raises an error, and also does so when a key is missing.
- Store the inferred shape with the pipeline code. Inferring it on every run lets the source change your table.
- For documents with changing keys, keep the raw document as `VARIANT` (2.0+) and extract only the agreed fields. The database plugin's `duckdb` skill covers `VARIANT`.
- JSON and compressed CSV still use one request per thread on object storage. Raising `threads` to 2 to 5 times the core count can help for those formats only.

## Excel

```sql
INSTALL AND LOAD excel;
SELECT * FROM read_xlsx('budget.xlsx', sheet = 'Plan', range = 'A3:F200', header = true, all_varchar = true);
```

- Numbers become `DOUBLE`, identifiers included. Use `all_varchar = true` and cast.
- Without a `range`, reading stops at the first empty row.
- `ignore_errors = true` replaces cells that do not fit the type with `NULL` and gives no list of them.

## Databases

```sql
CREATE SECRET pg_source (TYPE postgres, HOST 'db.internal', PORT 5432, DATABASE 'shop',
                         USER 'etl_reader', PASSWORD 'from_your_secret_store');
ATTACH '' AS shop (TYPE postgres, SECRET pg_source, READ_ONLY);

CREATE OR REPLACE TABLE stg_customers AS
SELECT id, email, updated_at FROM shop.public.customers
WHERE updated_at >= TIMESTAMP '2026-12-24 00:00:00';

-- Let PostgreSQL do a selective or index-driven part
SELECT * FROM postgres_query('shop', 'SELECT id, status FROM orders WHERE id > 100000');
```

- **Never put the password in the `ATTACH` string.** It can appear in full in a connection error.
- **Always attach a source `READ_ONLY`.** The same attachment can otherwise update and drop its tables.
- **Protect the source.** One table scan can open as many connections as DuckDB has threads, up to `pg_connection_limit`. Lower that setting, and read from a replica when there is one.
- Queries that touch a single attached PostgreSQL database run entirely in PostgreSQL on 2.0.1. That is good for selective filters and bad for a large aggregate on a busy server. Set `pg_enable_remote_pushdown = false` before attaching to compute in DuckDB.
- PostgreSQL `NUMERIC` without a precision arrives as `DOUBLE`. Set `pg_numeric_as_varchar = true` and cast when the exact value matters.
- `postgres_attach` was removed in 2.0. Use `ATTACH`.
- Writing to PostgreSQL works with `INSERT` or `COPY pg.tbl FROM 'file.parquet'`. DuckDB and PostgreSQL cannot be changed in one transaction, so load a staging table there and finish with SQL on the PostgreSQL side.

## Object Storage

```sql
CREATE OR REPLACE SECRET lake (TYPE s3, PROVIDER credential_chain, REGION 'eu-west-1', SCOPE 's3://my-bucket/landing/');
```

- A secret with `credential_chain` fetches new credentials when the old ones expire, so long jobs do not need their own refresh.
- **Scopes match whole names on 2.0.1.** `s3://my-` no longer covers `s3://my-bucket`. Give the bucket, or a path below it.
- Select only the columns you need and filter on partition columns. DuckDB downloads only those parts of a Parquet file.
- Many small files cost more than their size suggests. Compact them once into files of 100 MB or more, then read those.

## Sources

- https://duckdb.org/docs/2.0/guides/performance/import.html
- https://duckdb.org/docs/2.0/data/csv/tips.html
- https://duckdb.org/docs/2.0/data/csv/reading_faulty_csv_files.html
- https://duckdb.org/docs/2.0/data/multiple_files/overview.html
- https://duckdb.org/docs/2.0/data/multiple_files/combining_schemas.html
- https://duckdb.org/docs/2.0/data/partitioning/hive_partitioning.html
- https://duckdb.org/docs/2.0/data/json/loading_json.html
- https://duckdb.org/2026/10/16/json-to-typed-columns.html
- https://duckdb.org/docs/2.0/core_extensions/excel.html
- https://duckdb.org/docs/2.0/core_extensions/postgres/overview.html
- https://duckdb.org/docs/2.0/core_extensions/postgres/settings.html
- https://duckdb.org/docs/2.0/core_extensions/aws/credential_chain.html
- https://duckdb.org/2026/11/20/announcing-duckdb-201.html

Fetched: 2026-12-25 (read from the documentation's source repository, github.com/duckdb/duckdb-web). File examples were run on DuckDB 2.0.1 and Excel on 2.0.0; the PostgreSQL and S3 examples were not run against live systems.
