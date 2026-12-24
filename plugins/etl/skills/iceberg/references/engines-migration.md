# Engine Support and Migration

Support changes with every release. All statements here are as of **2026-12-24**. Re-check https://iceberg.apache.org/status/ before committing to a design.

## Capability by library
> Source: https://iceberg.apache.org/status/ ; https://trino.io/docs/current/connector/iceberg.html

| | Java 1.12.0 (Spark, Flink) | Trino (current docs) | PyIceberg 0.12.0 |
|---|---|---|---|
| v1, v2 | Yes | Yes | Yes |
| v3 read | Yes | Experimental | Metadata, initial defaults and DVs |
| v3 write | Yes | Experimental; updates and deletes write DVs | **No appends, DVs or row lineage** |
| v3 metadata write | Yes | Experimental | Only through a REST catalog whose server writes v3. Not SQL, Glue or Hive catalogs |
| Encrypted tables | Read and write | Read only (AWS, Azure, GCP KMS) | No |
| Multi-argument transforms | No | No | No |

Rust 0.11.0, Go 0.8.0 and C++ 0.4.0 do not support encrypted tables. PyIceberg does not support ORC.

For Snowflake, Databricks, BigQuery, Redshift, DuckDB or Fabric, use that product's skill and its vendor docs. This corpus did not assess them.

## Maintained runtimes for Iceberg 1.12.0
> Source: https://iceberg.apache.org/multi-engine-support/

| Engine | Supported | Last release for older versions |
|---|---|---|
| Spark | 3.5, 4.0, 4.1 | 3.4: 1.11.0 |
| Flink | 1.20, 2.2, 2.3 | 2.0 and 2.1: 1.11.0 |
| Hive 2 and 3 runtime | None | 1.6.1 |
| Java | 11 not supported since 1.11.0 | |

Jar names are `iceberg-spark-runtime-<spark>_<scala>` and `iceberg-flink-runtime-<flink>`.

## Flink
> Source: https://iceberg.apache.org/docs/latest/flink/ ; https://iceberg.apache.org/docs/latest/flink-writes/

```sql
CREATE CATALOG prod WITH ('type'='iceberg','catalog-type'='rest','uri'='https://catalog.example.com/api');
```

- Flink SQL **cannot change partitioning** of an existing table. Do that in Spark or the Java API.
- Sinks are exactly-once with aligned checkpoints. **Unaligned checkpointing throws.**
- Upsert needs a v2+ table and a primary key or identifier fields. Partition source columns must be among the equality fields. Upsert and overwrite are mutually exclusive.
- Commits can fail while checkpoints succeed. Alert on `elapsedSecondsSinceLastSuccessfulCommit`, not on checkpoint health.
- Range distribution is experimental.

## Kafka Connect sink
> Source: https://iceberg.apache.org/docs/latest/kafka-connect/ ; https://iceberg.apache.org/releases/

- Exactly-once with Kafka 2.5+. Coordination uses the `control-iceberg` topic.
- `iceberg.control.commit.interval-ms` is 300000, so data is up to 5 minutes behind by default. `iceberg.control.commit.timeout-ms` is 30000.
- `iceberg.tables.auto-create-enabled` and `iceberg.tables.evolve-schema-enabled` are off by default.
- Use 1.12.0 or later: earlier versions could swallow commit failures.

## Trino
> Source: https://trino.io/docs/current/connector/iceberg.html ; https://trino.io/docs/current/release/release-483.html ; https://trino.io/docs/current/release/release-484.html

- Catalogs: Hive Metastore, Glue, JDBC, REST, Nessie, Snowflake. `iceberg.rest-catalog.security` defaults to `NONE`.
- `iceberg.security` is `ALLOW_ALL`, `SYSTEM`, `READ_ONLY` or `FILE`.
- v3 tables: no `add_files` or `add_files_from_table`, and no user column named `_row_id` or like the other lineage columns.

| Release | Matters because |
|---|---|
| 484 (2026-10-15) | **Fixes wrong results** with equality deletes on nested keys and `bucket` joins on decimals, and duplicate rows on TASK retry. Fixes metadata loss on failed CREATE with HMS or Glue, and VARIANT Parquet that other engines misread. Breaking: vended credentials need the native file system; REST `GOOGLE` auth needs a JSON key property |
| 483 (2026-07-17) | Reads encrypted Parquet. Guards `OPTIMIZE` against corruption from NULLs in NOT NULL columns. Breaking: `s3.auth-type=IAM_ROLE` is required with `s3.iam-role` |

## PyIceberg
> Source: https://py.iceberg.apache.org/configuration/ ; https://py.iceberg.apache.org/api/

- Install with the extras you need: `pip install "pyiceberg[s3fs,hive]"`.
- Catalogs: REST, SQL, Hive, Glue, DynamoDB, BigQuery Metastore. In-memory is not for production.
- Contention is retried with backoff. A real data conflict raises `ValidationException`: re-read and redo the operation.

## Migrate from Hive or raw Parquet
> Source: https://iceberg.apache.org/docs/latest/table-migration/ ; https://iceberg.apache.org/docs/latest/hive-migration/ ; https://iceberg.apache.org/docs/latest/spark-procedures/

Only Parquet, ORC and Avro can migrate in place.

| Method | Source table | Shares files | Use for |
|---|---|---|---|
| CTAS or INSERT | Untouched | No | Safest. Also lets you change partitioning and layout |
| `snapshot('db.src','db.dest')` | Untouched | **Yes** | Testing only. Never run cleanup on it |
| `migrate('db.t')` | Locked, renamed to `<t>_BACKUP_` | **Yes** | In-place cutover |
| `add_files` | Untouched | **Yes** | Adding partitions or files to an existing Iceberg table |

In-place cutover:
1. Test on a `snapshot` table with every reader.
2. **Stop all writers** to the source, and all retention or vacuum jobs on it.
3. Run `CALL cat.system.migrate('db.t')`. Leave `drop_backup` at false.
4. Validate row counts and queries.
5. Remove the backup's catalog entry only. Its files are now the Iceberg table's files.

`add_files` **does not validate the schema**: a type mismatch appears later as wrong or failing reads. Keep `check_duplicate_files` true. Added files belong to the Iceberg table and `expire_snapshots` can delete them. 1.12.0 adds `ignore_missing_files`.

`register_table` attaches an existing `metadata.json` to a catalog. Use it for recovery or for moving between catalogs. Take the newest metadata file: registering an older one drops later commits from view. Remove the entry from the old catalog.

## Migrate from Delta Lake
> Source: https://iceberg.apache.org/docs/latest/delta-lake-migration/

- Only a **Snapshot** action exists (Java, module `iceberg-delta-lake`, not in the engine runtimes). It needs Delta Standalone 0.6.0.
- It supports only `minReaderVersion` 1 and `minWriterVersion` 2. Check the Delta protocol first; tables above that cannot use it. Copy with CTAS instead.
- The result shares files with the Delta table. `expire_snapshots` cannot run on it, and Delta `DELETE` or `VACUUM` on the source breaks it. Treat it as a test table.
- Catching up later Delta commits (Add Transaction) is still under development. For a live cutover, copy and then load changes.
- Jar links in that doc point to 1.2.1. Use artifacts for your own Iceberg version.

## Sources
- https://iceberg.apache.org/status/
- https://iceberg.apache.org/multi-engine-support/
- https://iceberg.apache.org/releases/
- https://iceberg.apache.org/docs/latest/flink/
- https://iceberg.apache.org/docs/latest/flink-writes/
- https://iceberg.apache.org/docs/latest/kafka-connect/
- https://iceberg.apache.org/docs/latest/table-migration/
- https://iceberg.apache.org/docs/latest/hive-migration/
- https://iceberg.apache.org/docs/latest/spark-procedures/
- https://iceberg.apache.org/docs/latest/delta-lake-migration/
- https://trino.io/docs/current/connector/iceberg.html
- https://trino.io/docs/current/release/release-483.html
- https://trino.io/docs/current/release/release-484.html
- https://py.iceberg.apache.org/configuration/
- https://py.iceberg.apache.org/api/

Fetched: 2026-12-24
