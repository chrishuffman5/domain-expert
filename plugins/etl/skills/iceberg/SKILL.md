---
name: iceberg
description: "Apache Iceberg open table format (spec v1-v3; Java 1.12, PyIceberg 0.12): metadata tree, commit conflicts, isolation, copy-on-write vs merge-on-read, deletion vectors, hidden partitioning, branches and WAP, REST/Polaris/Glue/Hive/JDBC/Nessie catalogs, credential vending, maintenance, Hive and Delta migration, engine support, table encryption. WHEN: \"Iceberg\", \"PyIceberg\", \"Polaris\", \"expire_snapshots\", \"remove_orphan_files\", \"rewrite_data_files\", \"metadata.json\", \"format-version 3\", \"equality deletes\", \"Iceberg REST catalog\". Do NOT use for Spark job tuning (spark), Glue jobs (aws-glue), stream design (streaming), S3 buckets or S3 Tables (storage aws-s3), Delta Lake (database databricks), or a warehouse's own Iceberg tables (database snowflake, bigquery, redshift, duckdb)."
license: MIT
---

# Apache Iceberg

An Iceberg table is a tree of immutable files plus one mutable pointer, held by a catalog. Correctness depends on every writer and every maintenance job using that same pointer. Most data loss comes from jobs that delete files, not from queries.

Baseline: Iceberg Java 1.12.0 (2026-09-29), PyIceberg 0.12.0, format versions 1-3. Format v4 is in development and not adopted: do not plan on it. SQL below is Spark with the Iceberg extensions; `cat` is your catalog name.

## Routing

| Request | Load |
|---|---|
| Commit conflict, isolation level, sequence numbers, which delete applies to which row, locks | `references/commits-deletes.md` |
| Compaction, expiry, orphan files, streaming upsert upkeep, moving a table | `references/maintenance.md` |
| Choose, connect or harden a catalog; credential vending; Polaris advisories | `references/catalogs.md` |
| "Does engine X support Y", Hive or Delta migration | `references/engines-migration.md` |
| Table encryption, SSE, TLS, post-quantum | `references/encryption.md` |
| Upgrade a table to v3, row lineage, defaults, new types | `references/versions/spec-v3.md` |
| Upgrade the library | `references/versions/1.12.md`, `references/versions/1.11.md` |
| Assess an unknown table offline, preview expiry, check two copies for divergence | `scripts/inspect_metadata.py` |

## Data-Loss Hazards: Read Before Running Anything

| Action | How it destroys data | Rule |
|---|---|---|
| `remove_orphan_files` with a short `older_than` | Files of an **in-flight** commit are not referenced yet, so they look orphaned. Deleting them can corrupt the table | Keep the cutoff longer than the longest write. Default is 3 days. Never shorten it to free space |
| `remove_orphan_files` after a path change | Paths are compared as **strings**. A changed scheme or HDFS authority makes live files look orphaned | Run `dry_run => true` first. Map with `equal_schemes` / `equal_authorities`. Never answer a mismatch error with `prefix_mismatch_mode => 'DELETE'` |
| `expire_snapshots` | Permanently removes time travel and rollback to those snapshots, and deletes files no retained snapshot uses | Tag what audit or recovery needs **first**. `retain_last` defaults to 1, so an aggressive `older_than` can leave one snapshot |
| `expire_snapshots` after `add_files` | Files added in place become deletable by the Iceberg table. The original table loses them | Treat `add_files` as a transfer of ownership, or copy instead |
| Any cleanup on a table made by `snapshot` or a Delta snapshot | Files are shared with the source. `deleteReachableFiles` is irreversible and corrupts the other table | Never re-enable `gc.enabled` to make cleanup run on a shared-file table |
| Cleanup on the **source** after an in-place migration | Hive cleanup, Delta `DELETE` or `VACUUM` removes files the Iceberg table needs | Stop source jobs first. Do not purge the `_BACKUP_` table's files |
| One table registered in two catalogs | Each catalog swaps its own pointer, so commits never conflict: histories diverge, and cleanup through one deletes files only the other references | One writable catalog per table. Unregister before registering elsewhere |
| `format-version` upgrade | Writers and readers without support stop working. Iceberg rejects a downgrade (`Cannot downgrade v3 table to v2`) | One-way. Inventory every engine first (see Format Version) |
| Lock-free Hive commits set on only some writers | Two commit protocols on one pointer: documented risk of table corruption | Set the table property `engine.hive.lock-enabled`, which overrides the Hive conf `iceberg.engine.hive.lock-enabled` on every writer, after the prerequisites in `references/commits-deletes.md` |
| Hadoop (file-system) catalog on object storage | Commit relies on atomic rename. The spec calls it unsafe in object stores and local file systems. Deprecated, removed in v4 | Use a real catalog |
| Spark overwrite without validation | The `isolation-level` **write option** defaults to null: no conflict check, so concurrent commits can be silently overwritten | Use `MERGE INTO`, or set the validation options below |

The two-catalog and lost-overwrite rows are consequences of the commit protocol, not quoted warnings. The rest are documented warnings or defaults.

## Mental Model

```
catalog pointer -> vN metadata.json -> snapshot -> manifest list -> manifests -> data + delete files
                   schemas, specs,     (one per     partition       per-file
                   refs, properties     commit)     summaries       stats
```

- **A commit is one atomic pointer swap.** Data files are written first and invisible until then. Readers use the snapshot current when they loaded the table and take no locks.
- **Atomicity is per table.** The REST protocol has an optional multi-table commit endpoint, but engines commit table by table. Nessie branch-and-merge approximates a multi-table transaction.
- **Nothing is freed by a delete, overwrite or compaction.** Old files stay until every snapshot that references them expires.
- **Columns are field IDs.** Rename, reorder, add and drop are metadata-only, and a re-added name never exposes old data.
- **Paths in v1-v3 metadata are absolute.** Copying a table directory does not make a working copy. Use `rewrite_table_path`.
- A Spark catalog caches tables for 30 s (`cache.expiration-interval-ms`). Reads in another session can be that stale.

## Connect

```bash
spark-sql \
  --packages org.apache.iceberg:iceberg-spark-runtime-4.0_2.13:1.12.0 \
  --conf spark.sql.extensions=org.apache.iceberg.spark.extensions.IcebergSparkSessionExtensions \
  --conf spark.sql.catalog.cat=org.apache.iceberg.spark.SparkCatalog \
  --conf spark.sql.catalog.cat.type=rest \
  --conf spark.sql.catalog.cat.uri=https://catalog.example.com/api
```

- Match the runtime jar to the Spark **and** Scala version. Put only the runtime jar plus one cloud bundle (`iceberg-aws-bundle`, `-gcp-`, `-azure-`) on the classpath.
- Partition evolution, `WRITE ORDERED BY`, identifier fields and branch DDL need the extensions setting above. Without it they fail.
- `SparkSessionCatalog` wraps `spark_catalog` so Iceberg and non-Iceberg tables share one namespace. Use `SparkCatalog` otherwise.
- Setting precedence: read/write option, then session conf, then table property, then default. A table property you set may be overridden above it.
- Never put `credential` or `token` in `--conf` on the command line. Spark also shows catalog config in the UI Environment tab and event logs: make `spark.redaction.regex` cover them.

## Design a Table

```sql
CREATE TABLE cat.db.events (id BIGINT, ts TIMESTAMP, category STRING, qty INT, payload STRING)
USING iceberg
PARTITIONED BY (day(ts), bucket(16, id))
TBLPROPERTIES ('format-version'='2');

ALTER TABLE cat.db.events WRITE ORDERED BY category, id;
```

- **Partition with transforms, never derived columns.** Filter on `ts`; Iceberg derives the day and prunes. An extra `event_date` column brings back Hive's failure mode.
- Transforms: `identity`, `bucket[N]`, `truncate[W]`, `year`, `month`, `day`, `hour`, `void`. No `bucket` on float, double or boolean. Multi-argument transforms are in the v3 spec, but no library reads or writes them (status page, 2026-12-24).
- **Partition evolution is metadata-only.** Old files keep the old spec and are planned separately. To move them, compact with `output-spec-id`.
- Sort order changes also apply only to new writes.
- Allowed type widening: int to long, float to double, decimal to larger precision at the same scale. Not allowed: any change that alters a partition transform's result, and moving fields into or out of a struct.
- Column metrics are inferred for the first 100 columns only, as `truncate(16)`. In wide tables put filter columns first or set metrics explicitly; otherwise file pruning silently does nothing.

```sql
ALTER TABLE cat.db.events REPLACE PARTITION FIELD ts_day WITH hour(ts);   -- ts_day is day(ts)
ALTER TABLE cat.db.events ADD PARTITION FIELD truncate(4, category);
ALTER TABLE cat.db.events ALTER COLUMN qty TYPE bigint;
```

### Write layout

| Setting | Default | Notes |
|---|---|---|
| `write.distribution-mode` | Property unset; Spark uses `hash` since 1.2.0, `range` when the table has a sort order | `none` needs pre-sorted input or `fanout-enabled`. CTAS/RTAS ignore it before Spark 3.5 |
| `write.target-file-size-bytes` | 512 MB | A file cannot exceed one Spark task or cross partitions |
| `spark.sql.adaptive.advisoryPartitionSizeInBytes` | Spark's own | **A common cause of small files.** It is shuffle size, so set it larger than the target file size |
| `write.parquet.compression-codec` | `zstd` | |
| `write.object-storage.enabled` | `false` | |

## Commits and Isolation

Iceberg uses optimistic concurrency: write files, then swap the pointer if it has not moved. On a conflict the client reloads, **re-validates its assumptions**, and retries. Whether the retry can succeed depends on the operation:

| Operation | Must still be true at retry | Result under concurrency |
|---|---|---|
| Append | Nothing | Always re-applies |
| Delete by expression | Nothing | Always re-applies |
| Delete specific files | Files still in the table | Fails if another commit removed them |
| Replace (compaction) | Every rewritten source file still in the table | Fails if a MERGE or COW delete replaced one |
| Schema or spec change | Schema unchanged since read | Fails on concurrent schema change |

These are the format's minimum rules. The isolation level below adds stricter engine checks on row-level operations.

Two different failures need different fixes:

- **Pointer contention** (retries exhausted). Tune `commit.retry.num-retries` (4), `commit.retry.min-wait-ms` (100), `commit.retry.max-wait-ms` (60000), `commit.retry.total-timeout-ms` (1800000), or commit less often. Retries are cheap: only the manifest list is rewritten.
- **Validation failure** (a true data conflict; `ValidationException` in PyIceberg). More retries never help. Re-run from a fresh read, or stop the jobs overlapping.

**Isolation levels.** `write.delete.isolation-level`, `write.update.isolation-level` and `write.merge.isolation-level` default to `serializable`. The alternative, `snapshot`, is weaker. Do not lower it just to silence conflicts: first show that concurrent inserts matching the operation's predicate are harmless.

These table properties do **not** cover DataFrame overwrites. Those need write options:

```python
base = spark.sql("SELECT * FROM cat.db.t.refs WHERE name = 'main'").first()["snapshot_id"]
df = spark.sql(f"SELECT * FROM cat.db.t VERSION AS OF {base} WHERE day = '2026-12-01'")
# ... transform df into out ...
(out.writeTo("cat.db.t")
    .option("isolation-level", "serializable")
    .option("validate-from-snapshot-id", base)   # the snapshot you READ, captured first
    .overwritePartitions())
```

Prefer `MERGE INTO` over `INSERT OVERWRITE`. Spark's overwrite mode is static by default; dynamic is recommended for Iceberg.

**Unknown commit state** (connection lost during the swap): the client checks with `commit.status-check.num-retries` (3). If it is still unknown, the commit **may have succeeded**. Look at `cat.db.t.snapshots` before re-running, because a repeated append duplicates rows. Do not delete the files it wrote.

## Delete Modes

`write.delete.mode`, `write.update.mode` and `write.merge.mode` are independent. All default to `copy-on-write`.

| | Copy-on-write | Merge-on-read |
|---|---|---|
| Write cost | Rewrites every data file that contains a changed row | Writes delete files or deletion vectors (DVs) |
| Read cost | None extra | Merges deletes at read, growing until compaction |
| Fits | Read-heavy tables, batched changes | Frequent small changes, with scheduled compaction |
| Requires | Any format version | Format v2 or later |

| Delete type | Format | Applies to data files with |
|---|---|---|
| Position delete file | v2 writes it. v3 must **not** add new ones; old ones stay valid | sequence number **<=** the delete's, same partition |
| Deletion vector (Puffin bitmap, at most one per data file per snapshot) | v3 | sequence number **<=** the delete's, same partition |
| Equality delete file | v2 and v3. New writes prohibited in v4 | sequence number strictly **<** the delete's; same partition, or the **whole table** if the delete's spec is unpartitioned |

- Merge-on-read without compaction is not a finished design. Schedule both together.
- Flink upsert is the usual source of equality deletes. They are expensive to read and they do not preserve v3 row lineage: an update becomes a delete plus an unrelated new row.
- `delete-granularity` has conflicting documented defaults: table property `partition`, Spark write option `file`. Set it explicitly.

```sql
ALTER TABLE cat.db.t SET TBLPROPERTIES (
  'write.delete.mode'='merge-on-read',
  'write.update.mode'='merge-on-read',
  'write.merge.mode'='merge-on-read');
```

## Maintenance Order

The docs give the tasks. This order follows from what each one leaves behind:

1. **Compact** data files. Creates new files; old ones stay referenced by older snapshots.
2. **Clean deletes** (v2 position deletes, dangling deletes).
3. **Rewrite manifests**, once the file set has settled.
4. **Expire snapshots.** Only this frees what steps 1-3 replaced, and only for snapshots past retention.
5. **Remove orphan files.** Rare, never in the same tight loop, always dry-run first. It is for debris of failed jobs, not normal space recovery.

```sql
CALL cat.system.rewrite_data_files(
  table => 'db.t',
  where => "ts < TIMESTAMP '2026-12-20 00:00:00'",              -- cold data only
  options => map('partial-progress.enabled','true', 'delete-ratio-threshold','0.3',
                 'remove-dangling-deletes','true'));
CALL cat.system.rewrite_position_delete_files('db.t');            -- v2 tables
CALL cat.system.rewrite_manifests('db.t');                        -- encrypted table: 1.12.0+ only

ALTER TABLE cat.db.t CREATE TAG `EOM-2026-11` AS OF VERSION 30 RETAIN 180 DAYS;
CALL cat.system.expire_snapshots(
  table => 'db.t', older_than => TIMESTAMP '2026-12-17 00:00:00', retain_last => 10);

CALL cat.system.remove_orphan_files(table => 'db.t', dry_run => true);   -- review, then re-run without it
```

- Expiry defaults: 5 days (`history.expire.max-snapshot-age-ms`), keep 1 snapshot. Expiring right after compaction frees nothing until the pre-compaction snapshots age out. That is correct; do not shorten retention to force it.
- **Branches and tags pin files, by default forever.** Always give `RETAIN`. `main` never expires.
- A snapshot left behind by a rollback is on no branch, so `retain_last` does not protect it. Tag it if you may need it.
- `partial-progress.enabled` commits in batches (up to 10), so one conflict does not discard the whole job. The table is then visibly part-compacted between commits.
- Leave `use-starting-sequence-number` at `true`. Equality deletes committed during compaction then still apply to the compacted files. With `false`, deleted rows can reappear.
- `write.metadata.delete-after-commit.enabled` is `false`, so old `metadata.json` files collect forever. Set it to `true` on frequently committed tables; `write.metadata.previous-versions-max` (100) then bounds them. Files already untracked need orphan removal.
- One scheduler owns maintenance per table. Do not run Flink, Spark and catalog-managed maintenance on the same table.
- PyIceberg documents snapshot expiry only, with no compaction or orphan removal. Trino refuses retention under 7 days by default.

## Branches, WAP and Recovery

```sql
ALTER TABLE cat.db.t SET TBLPROPERTIES ('write.wap.enabled'='true');
ALTER TABLE cat.db.t CREATE BRANCH `audit` RETAIN 7 DAYS;   -- must exist first; writes do not create it
SET spark.wap.branch = audit;                                -- this session now writes to the branch
-- load, then check quality:
SELECT count(*) FROM cat.db.t VERSION AS OF 'audit' WHERE id IS NULL;
CALL cat.system.fast_forward('db.t', 'main', 'audit');
```

- Unset `spark.wap.branch` afterwards, or later writes in the session keep going to the branch.
- Branch reads and writes use the table's **current** schema. Snapshot-ID and tag reads use the snapshot's own schema.
- Undo a bad write with `CALL cat.system.rollback_to_snapshot('db.t', <id>)`. It works only while that snapshot has not expired, so **pause expiry before investigating an incident**.

## Format Version

New tables default to v2 (Java library since 1.4.0). Pick v3 only when every reader **and** writer handles it:

| Library or engine | v3 status (as of 2026-12-24) |
|---|---|
| Iceberg Java 1.12.0 | Reads and writes, including DVs, row lineage and encryption |
| Trino (current docs; 484, 2026-10-15) | **Experimental.** `add_files` unsupported on v3 |
| PyIceberg 0.12.0 | Reads v3 with DVs and initial defaults. **Cannot append to v3** or write DVs or lineage |
| Flink `DynamicSink` | Cannot upgrade a table from v2 to v3 while running |

- Check managed warehouses in their own skills; this table does not cover them.
- Test the upgrade on a separate **full copy**, not on a `snapshot` table that shares files.
- Upgrade with `ALTER TABLE cat.db.t SET TBLPROPERTIES ('format-version'='3')` after stopping incompatible writers. Read `references/versions/spec-v3.md` first.

## Choose a Catalog

| Situation | Choice |
|---|---|
| Several engines, need central auth and scoped storage credentials | REST catalog, such as Apache Polaris |
| AWS with Glue or Lake Formation | Glue native, or the Glue Iceberg REST endpoint (single-level namespaces only) |
| Existing Hive Metastore | Hive. Keep HMS locks on |
| Need branch and merge across tables | Nessie. **Authentication is off by default** |
| Small self-hosted setup | JDBC, on a database with atomic transactions |
| Table encryption required | Hive or REST only |
| Hadoop file-system catalog | Never for production |

Iceberg trusts its catalog and does not authorize users. Enforce access in the catalog and the storage policy: anyone who can read the bucket reads every row, whatever the catalog says. Prefer vended credentials or remote signing to long-lived keys in engine config. Polaris operators: run 1.9.0 or later (`references/catalogs.md`).

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Compaction fails validation while MERGE or streaming runs | A source file was replaced before the commit | `where` on cold partitions plus `partial-progress.enabled`. Retries do not help |
| Storage does not shrink after DELETE or compaction | Older snapshots, tags or branches still reference the files | Check `cat.db.t.refs`, then expire. Orphan removal is not the fix |
| Files stay small despite a 512 MB target | The Spark task is smaller than the target | Raise `advisoryPartitionSizeInBytes`; check partition granularity |
| Slow planning, many tiny manifests | Frequent small commits | Compact, then `rewrite_manifests` |
| Merge-on-read queries slow down daily | Delete files pile up. `delete-file-threshold` is effectively off by default | Compact on `delete-ratio-threshold`, or set `delete-file-threshold` |
| Orphan removal stops on a prefix mismatch | Same files listed under another scheme or authority. `s3a` and `s3n` already map to `s3` | Set `equal_schemes` or `equal_authorities`, then dry-run |
| Metadata directory has thousands of JSON files | `delete-after-commit` is `false` | Enable it; clean the backlog with orphan removal |
| Another session does not see a new commit | 30 s Spark catalog cache | Wait, or lower `cache.expiration-interval-ms` |
| Flink job is healthy but data is stale | Commits fail while checkpoints succeed | Alert on `elapsedSecondsSinceLastSuccessfulCommit` |
| Kafka Connect sink stops committing without an error | Commit failures were swallowed before 1.12.0 | Upgrade the sink to 1.12.0 |
| Trino returns wrong rows with equality deletes on nested keys, or duplicates after TASK retry | Bugs fixed in Trino 484 | Upgrade to 484 or later |
| AWS HTTP client missing after moving to 1.12 with your own AWS jars | The library moved to Apache HttpClient 5 | Replace `apache-client` with `apache5-client` |
| Encrypted table contains plaintext manifests | `rewrite_manifests` wrote them unencrypted before 1.12.0 | Upgrade, then rewrite manifests again and expire old snapshots |

## Official Vendor Sources

Cite and fetch only these domains for Iceberg; anything else needs owner vetting.
- Vendor: Apache Software Foundation (Apache Iceberg, Apache Polaris, Apache Parquet). Trino, Nessie and AWS are separate vendors: use their docs only for their own product.
- Domains: `iceberg.apache.org`, `py.iceberg.apache.org`, `github.com/apache`, `polaris.apache.org`, `parquet.apache.org`, `trino.io`, `github.com/projectnessie`, `docs.aws.amazon.com`
- Key pages: https://iceberg.apache.org/spec/, https://iceberg.apache.org/status/, https://iceberg.apache.org/docs/latest/maintenance/, https://iceberg.apache.org/docs/latest/spark-procedures/, https://iceberg.apache.org/releases/, https://polaris.apache.org/community/security-advisories/

## Post-Quantum Cryptography (PQC)

As of 2026-12-24, the Iceberg docs, spec and release notes read for this skill say nothing about post-quantum cryptography.

- Table encryption uses symmetric AES-GCM with a **128-bit key by default**. Set `encryption.data-key-length` to 32 for long-lived data. Encryption itself is off until configured.
- How the KMS wraps the table key is the KMS provider's property. TLS key exchange belongs to the JVM or Python runtime, the catalog server and the storage service. Never claim Iceberg itself is or is not quantum-safe in transit.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/commits-deletes.md` -- Commit protocol, sequence numbers, delete scope, isolation, HMS and Glue locks. Read for any conflict or missing/reappearing row.
- `references/maintenance.md` -- Every procedure with defaults, Flink and Trino equivalents, moving a table. Read before scheduling jobs that delete files.
- `references/catalogs.md` -- Catalog properties, REST auth, credential vending, Polaris and Nessie hardening, advisories.
- `references/engines-migration.md` -- Dated support matrix, Flink, Kafka Connect, Trino and PyIceberg caveats, Hive and Delta migration.
- `references/encryption.md` -- Table encryption, SSE, transport, PQ status, actions, verification gaps.
- `references/versions/spec-v3.md`, `references/versions/1.12.md`, `references/versions/1.11.md` -- Format v3 and library release deltas.

## Scripts

- `scripts/inspect_metadata.py FILE [FILE ...]` -- Read-only, Python 3.13+, standard library only. Reads local `metadata.json` files (gzip accepted). Reports format, refs that pin files, risky properties and an expiry preview; with several files, flags overlapping locations and one table whose history has diverged between catalogs. Exit code 1 means findings. It never contacts a catalog or storage: download the current metadata file first.

## Sources

- https://iceberg.apache.org/spec/
- https://iceberg.apache.org/status/
- https://iceberg.apache.org/releases/
- https://iceberg.apache.org/docs/latest/configuration/
- https://iceberg.apache.org/docs/latest/reliability/
- https://iceberg.apache.org/docs/latest/maintenance/
- https://iceberg.apache.org/docs/latest/partitioning/
- https://iceberg.apache.org/docs/latest/evolution/
- https://iceberg.apache.org/docs/latest/branching/
- https://iceberg.apache.org/docs/latest/spark-configuration/
- https://iceberg.apache.org/docs/latest/spark-ddl/
- https://iceberg.apache.org/docs/latest/spark-writes/
- https://iceberg.apache.org/docs/latest/spark-queries/
- https://iceberg.apache.org/docs/latest/spark-procedures/
- https://iceberg.apache.org/docs/latest/flink-writes/
- https://iceberg.apache.org/docs/latest/flink-maintenance/
- https://iceberg.apache.org/docs/latest/table-migration/
- https://iceberg.apache.org/docs/latest/delta-lake-migration/
- https://iceberg.apache.org/docs/latest/rest-catalog/
- https://iceberg.apache.org/docs/latest/rest-protocol/
- https://iceberg.apache.org/docs/latest/jdbc/
- https://iceberg.apache.org/docs/latest/nessie/
- https://iceberg.apache.org/docs/latest/encryption/
- https://iceberg.apache.org/security/
- https://github.com/apache/iceberg/blob/main/SECURITY-THREAT-MODEL.md
- https://py.iceberg.apache.org/api/
- https://py.iceberg.apache.org/configuration/
- https://polaris.apache.org/community/security-advisories/
- https://trino.io/docs/current/connector/iceberg.html
- https://trino.io/docs/current/release/release-484.html
- https://docs.aws.amazon.com/glue/latest/dg/connect-glu-iceberg-rest.html
- https://github.com/projectnessie/nessie/blob/main/site/in-dev/authentication.md

Fetched: 2026-12-24
