# Commits, Isolation, Delete Scope and Locks

## Commit protocol
> Source: https://iceberg.apache.org/spec/ ; https://iceberg.apache.org/docs/latest/reliability/

1. Read the current metadata (the base).
2. Write data files, delete files and manifests. Nothing references them yet.
3. Write a manifest list and a new metadata file.
4. Ask the catalog to swap the pointer from base to new, only if base is still current.
5. On failure, reload, re-validate against the new base, rebuild what depends on it, and repeat from step 3.

How step 4 is made atomic depends on the catalog:

| Catalog | Mechanism |
|---|---|
| Hive Metastore | Writes `<V+1>-<uuid>.metadata.json`, then check-and-put under an HMS lock |
| REST | Client sends requirements plus updates. The server validates and writes the metadata |
| Glue (native) | Optimistic locking, with AWS SDK 2.17.131 or later |
| JDBC | Database transaction. The database must support atomic transactions |
| Hadoop (file system) | Rename to `v<V>.metadata.json`. Deprecated, unsafe on object stores and local file systems, removed in v4 |

Consequence: conflict detection exists only between writers that use the **same** catalog entry. A second catalog, or a tool that writes metadata directly, bypasses it.

Between steps 2 and 4 the new files are indistinguishable from orphans. That window is what the `remove_orphan_files` cutoff must exceed.

## Sequence numbers
> Source: https://iceberg.apache.org/spec/

- Each commit takes the next sequence number. New files inherit it: the field is null when written and is filled from the manifest list when read. A retry therefore rewrites only the manifest list, not the manifests.
- Sequence numbers, not timestamps, order deletes against data.

## Which delete applies to which row
> Source: https://iceberg.apache.org/spec/

| Delete | Matches on | Data sequence rule | Partition rule |
|---|---|---|---|
| Position delete file (v2) | `file_path`, `pos` | data <= delete | Same partition |
| Deletion vector (v3) | Position bitmap for one data file | data <= delete | Same partition |
| Equality delete | Column values, by `equality_ids` | data **<** delete | Same spec and partition, or every partition if the delete's spec is unpartitioned |

What follows:

- An equality delete never removes rows added in the **same** commit. A position delete or DV can.
- A row re-inserted after an equality delete survives, because its sequence number is higher.
- An equality delete written under an unpartitioned spec is checked against the whole table. After partition evolution from unpartitioned to partitioned, old global deletes stay global until compacted away.
- Compaction output needs care. If compacted files took a fresh sequence number, equality deletes committed while the job ran would no longer apply. `use-starting-sequence-number=true` (default) prevents that.
- Removing a data file means removing its DV as well. One Puffin file can hold DVs for several data files and stays live while any one of them is live.
- At most one DV per data file per snapshot. A v3 writer merges older position deletes for that file into the new DV.

**Rows missing or reappearing:** check in this order: concurrent overwrite without validation, a compaction run with `use-starting-sequence-number=false`, a known engine bug (`engines-migration.md`, `versions/1.12.md`), then partition spec of the equality deletes.

## Retry validity by operation
> Source: https://iceberg.apache.org/spec/

- Appends can always be re-applied.
- Replace (compaction) requires that the files being rewritten are still in the table.
- Deleting named files requires that they are still there. Deleting by expression can always be re-applied.
- Schema and spec updates require that the schema has not changed since the base.

These are the format's minimum. Row-level operations add isolation checks on top.

## Isolation
> Source: https://iceberg.apache.org/docs/latest/configuration/ ; https://iceberg.apache.org/docs/latest/spark-configuration/

| Write path | Control | Default |
|---|---|---|
| `DELETE`, `UPDATE`, `MERGE INTO` | `write.delete.isolation-level`, `write.update.isolation-level`, `write.merge.isolation-level` | `serializable` |
| DataFrame overwrite | write option `isolation-level`, with `validate-from-snapshot-id` | **null: no conflict check** |

- Accepted values are `serializable` and `snapshot`. `snapshot` is the weaker one.
- `validate-from-snapshot-id` must be the snapshot the job **read**, captured before reading. If you look it up just before writing, the check covers nothing.
- Readers always get one consistent snapshot. Two reads in one job can see two snapshots; pin with `VERSION AS OF <id>` when they must agree.
- There is no multi-table isolation through the engines. For consistent reads across tables, pin a snapshot ID or tag per table, or use a Nessie ref.

## Commit tuning
> Source: https://iceberg.apache.org/docs/latest/configuration/

| Property | Default |
|---|---|
| `commit.retry.num-retries` | 4 |
| `commit.retry.min-wait-ms` / `commit.retry.max-wait-ms` | 100 / 60000 |
| `commit.retry.total-timeout-ms` | 1800000 (30 min) |
| `commit.status-check.num-retries` | 3 |
| `commit.manifest-merge.enabled` | true |
| `commit.manifest.min-count-to-merge` | 100 |
| `commit.manifest.target-size-bytes` | 8 MB |

Many small writers on one table: raise `num-retries`, or batch commits. Since 1.12.0 the REST client also retries POSTs that carry an `Idempotency-Key` on 408, 500, 502, 503 and 504 (https://iceberg.apache.org/releases/).

## Hive Metastore locks
> Source: https://iceberg.apache.org/docs/latest/configuration/

- `iceberg.hive.lock-timeout-ms` is 180000. `iceberg.hive.lock-heartbeat-interval-ms` is 240000 and must stay below the metastore's `hive.txn.timeout`.
- The table property `engine.hive.lock-enabled` decides locking. The Hive conf `iceberg.engine.hive.lock-enabled` (default `true`) applies only when the property is unset, so changing the conf alone can leave writers in mixed modes. Disable locking only when **all** of these hold. Otherwise the docs warn of table corruption:
  1. The metastore has HIVE-26882. On MySQL or MariaDB it also has HIVE-28121.
  2. Every writer runs Iceberg 1.3 or later.
  3. Every writer to the table is switched to lock-free as well. Mixed modes do not see each other.

## Glue and Hadoop-table locks
> Source: https://iceberg.apache.org/docs/latest/aws/ ; https://iceberg.apache.org/docs/latest/configuration/

- With an AWS SDK older than 2.17.131, Glue commits have only an in-memory lock, which does not protect against other processes. Upgrade, or set `lock-impl=org.apache.iceberg.aws.dynamodb.DynamoDbLockManager` and `lock.table`.
- Lock manager defaults: `lock.acquire-timeout-ms` 180000, `lock.heartbeat-interval-ms` 3000, `lock.heartbeat-timeout-ms` 15000.

## Sources
- https://iceberg.apache.org/spec/
- https://iceberg.apache.org/docs/latest/reliability/
- https://iceberg.apache.org/docs/latest/configuration/
- https://iceberg.apache.org/docs/latest/spark-configuration/
- https://iceberg.apache.org/docs/latest/aws/
- https://iceberg.apache.org/releases/

Fetched: 2026-12-24
