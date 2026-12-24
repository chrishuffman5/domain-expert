# Maintenance: Procedures, Defaults and Safe Order

Run order and its reasoning are in `SKILL.md`. This file holds the parameters and the deletion rules.

## What each task removes
> Source: https://iceberg.apache.org/docs/latest/maintenance/ ; https://iceberg.apache.org/docs/latest/spark-procedures/

| Task | Deletes files? | Reversible? |
|---|---|---|
| `rewrite_data_files` | No, replaces them in a new snapshot | Yes, by rollback until expiry |
| `rewrite_position_delete_files`, `rewrite_manifests` | No | Yes, until expiry |
| `expire_snapshots` | **Yes**, files no retained snapshot references | No |
| `remove_orphan_files` | **Yes**, anything it cannot match to table metadata | No |
| `deleteReachableFiles` (Java) | **Yes**, everything reachable from a metadata file | No |

Expiry, old-metadata cleanup and orphan removal are the documented recommended tasks. Compaction, manifest rewrites, delete cleanup and statistics are optional.

## expire_snapshots
> Source: https://iceberg.apache.org/docs/latest/spark-procedures/ ; https://iceberg.apache.org/spec/

| Argument | Default |
|---|---|
| `older_than` | 5 days ago |
| `retain_last` | 1 |
| `snapshot_ids`, `max_concurrent_deletes`, `stream_results`, `clean_expired_metadata` | optional |

What survives, by the spec's rules:

1. Refs older than their `max-ref-age-ms` are dropped. `main` is never dropped.
2. The head of every remaining branch and every tag is kept.
3. On each branch, an ancestor is kept until it is **both** older than `max-snapshot-age-ms` **and** beyond `min-snapshots-to-keep`.
4. Everything else can expire. That includes snapshots cut off by a rollback, which no branch reaches.
5. A file is deleted only when no kept snapshot references it.

Table defaults are `history.expire.max-snapshot-age-ms` 432000000 (5 days), `history.expire.min-snapshots-to-keep` 1 and `history.expire.max-ref-age-ms` forever. Branches can override them:

```sql
ALTER TABLE cat.db.t CREATE BRANCH `test` RETAIN 7 DAYS WITH SNAPSHOT RETENTION 2 SNAPSHOTS;
```

Preview offline with `scripts/inspect_metadata.py --max-age-days N --min-keep M`. Use `stream_results => true` on tables with very many files, so the driver does not hold the whole delete list.

Before expiring, confirm:
- Recovery and audit points are tagged.
- No incident is open that may need a rollback.
- No long-running reader is pinned to a snapshot past the cutoff.
- The table does not share files with another (`snapshot`, `add_files`, a second catalog).

## remove_orphan_files
> Source: https://iceberg.apache.org/docs/latest/spark-procedures/ ; https://iceberg.apache.org/docs/latest/maintenance/

| Argument | Default | Why it matters |
|---|---|---|
| `older_than` | 3 days | Must exceed the longest possible write, including retries and stuck jobs |
| `dry_run` | set it yourself | Lists candidates only |
| `equal_schemes` | `map('s3a,s3n','s3')` | Schemes treated as the same |
| `equal_authorities` | none | HDFS nameservices or hosts treated as the same |
| `prefix_mismatch_mode` | `ERROR` | `IGNORE` skips mismatches. **`DELETE` deletes them** |

```sql
CALL cat.system.remove_orphan_files(
  table => 'db.t', older_than => TIMESTAMP '2026-12-14 00:00:00',
  equal_authorities => map('nn1,nn2', 'nameservice1'),
  dry_run => true);
```

Procedure:
1. Confirm nothing else lives under the table location. A nested table's files are unknown to this table, so they look like orphans.
2. Dry-run. Spot-check several listed paths against `cat.db.t.files`.
3. A list close to the size of the whole table means a path mismatch, not orphans. **Stop.**
4. Re-run with the same arguments and `dry_run => false`.

Storage-side versioning or soft delete is the only undo. Check that it is on before the first real run.

## rewrite_data_files
> Source: https://iceberg.apache.org/docs/latest/spark-procedures/

| Option | Default |
|---|---|
| `strategy` argument | `binpack`; `sort` also takes `sort_order`, including `zorder(c1,c2)`. Hilbert needs Spark 4.1 with Iceberg 1.12.0 |
| `target-file-size-bytes` | 512 MB |
| `min-file-size-bytes` / `max-file-size-bytes` | 75% / 180% of target |
| `min-input-files` | 5 |
| `delete-ratio-threshold` | 0.3 |
| `delete-file-threshold` | Integer.MAX, so effectively off |
| `max-concurrent-file-group-rewrites` | 5 |
| `max-file-group-size-bytes` | 100 GB |
| `partial-progress.enabled` / `partial-progress.max-commits` | false / 10 |
| `use-starting-sequence-number` | true |
| `remove-dangling-deletes` | set to `true` to drop deletes that match nothing |
| `rewrite-all` | false |
| `output-spec-id` | current spec; use it to re-lay out files after partition evolution |

- Start with `binpack`. Sorting and z-order shuffle and rewrite far more; use them when queries filter on those columns.
- Always give `where` on tables with active writers, and keep it off the partitions being written.
- `rewrite-all=true` on a large table rewrites everything, and storage roughly doubles until the old snapshots expire.

## Delete files, manifests, statistics
> Source: https://iceberg.apache.org/docs/latest/spark-procedures/ ; https://iceberg.apache.org/docs/latest/maintenance/

- `rewrite_position_delete_files` compacts v2 position deletes to a 64 MB target. It does not remove equality deletes: compact the data files for that.
- Dangling deletes: the Java action `removeDanglingDeleteFiles` has no Spark procedure. Use `rewrite_data_files` with `remove-dangling-deletes=true`.
- `rewrite_manifests` regroups manifests for faster planning. On encrypted tables, run it with 1.12.0 or later only.
- `repair_table` (`dry_run`, `repair_column_metrics`) is in the current docs. Confirm your release has it before relying on it.

## Metadata files
> Source: https://iceberg.apache.org/docs/latest/configuration/ ; https://iceberg.apache.org/docs/latest/maintenance/

```sql
ALTER TABLE cat.db.t SET TBLPROPERTIES (
  'write.metadata.delete-after-commit.enabled'='true',
  'write.metadata.previous-versions-max'='100');
```

This deletes only files still in the metadata log. Files that already fell off the log can be removed only by orphan cleanup.

## Trino equivalents
> Source: https://trino.io/docs/current/connector/iceberg.html

```sql
ALTER TABLE t EXECUTE optimize;
ALTER TABLE t EXECUTE expire_snapshots(retention_threshold => '7d');
ALTER TABLE t EXECUTE remove_orphan_files(retention_threshold => '7d');
```

A shorter threshold is refused. The floors are `iceberg.expire-snapshots.min-retention` and `iceberg.remove-orphan-files.min-retention`, both 7 days. Do not lower the second one.

## Flink TableMaintenance
> Source: https://iceberg.apache.org/docs/latest/flink-maintenance/

- Tasks: ExpireSnapshots, RewriteDataFiles, DeleteOrphanFiles and, new in 1.12.0, ConvertEqualityDeletes.
- Needs a lock per table: a JDBC or ZooKeeper `TriggerLockFactory`, or the Flink-managed lock when no other maintenance job runs in parallel. External locks are planned for deprecation since 1.12.
- **ConvertEqualityDeletes** turns equality deletes into DVs through a staging branch. It requires a v3 table and holds a primary-key index in Flink state, so prefer RocksDB. Do not compact the staging branch. Continuous concurrent writers on the target can livelock it. You cannot change the equality columns when restoring from a savepoint.

## PyIceberg
> Source: https://py.iceberg.apache.org/api/

```python
from datetime import datetime, timedelta
table.maintenance.expire_snapshots().older_than(datetime.now() - timedelta(days=7)).commit()
```

Rejected when `gc.enabled=false`. No compaction or orphan removal is documented, so a PyIceberg-only stack needs another engine for them.

## Moving a table
> Source: https://iceberg.apache.org/docs/latest/maintenance/ ; https://iceberg.apache.org/docs/latest/spark-procedures/

Metadata in v1-v3 holds absolute paths, so a plain copy still points at the old location.

1. Stop writers and maintenance.
2. Run `rewrite_table_path`. It stages metadata with the new prefix. It does **not** copy data.
3. Copy the files yourself and verify the count and size.
4. `register_table` in the destination catalog.
5. Remove the old catalog entry **without** deleting files until the new table is verified. Never leave both writable.

## Sources
- https://iceberg.apache.org/docs/latest/maintenance/
- https://iceberg.apache.org/docs/latest/spark-procedures/
- https://iceberg.apache.org/docs/latest/configuration/
- https://iceberg.apache.org/docs/latest/flink-maintenance/
- https://iceberg.apache.org/spec/
- https://py.iceberg.apache.org/api/
- https://trino.io/docs/current/connector/iceberg.html

Fetched: 2026-12-24
