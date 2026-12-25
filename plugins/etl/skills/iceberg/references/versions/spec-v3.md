# Format Version 3

v3 is complete and adopted. Library support is uneven, so upgrade on need, not by default. New tables still default to v2.

## What it adds
> Source: https://iceberg.apache.org/spec/

- **Deletion vectors** replace position delete files. v3 writers must not add new position delete files; existing ones stay valid and merge into DVs over time.
- **Row lineage:** `_row_id` and `_last_updated_sequence_number` on every new row, driven by the table's `next-row-id`.
- **Default values** for columns, without rewriting data.
- **Types:** `timestamp_ns`, `timestamptz_ns`, `unknown`, `variant`, `geometry`, `geography`.
- **Table encryption keys** in metadata.
- **Type changes:** `unknown` to any type, and `date` to `timestamp` or `timestamp_ns` (not `timestamptz`). Refused if it would alter a partition transform's result, such as a bucketed `date`.
- Multi-argument transforms: in the spec, but no library implements them (https://iceberg.apache.org/status/, 2026-12-24).

## Before you upgrade
> Source: https://iceberg.apache.org/status/ ; https://trino.io/docs/current/connector/iceberg.html ; https://iceberg.apache.org/docs/latest/flink-writes/ ; https://iceberg.apache.org/docs/latest/configuration/

1. List every reader and writer, including notebooks, connectors and BI tools.
2. Check each one (2026-12-24): PyIceberg 0.12.0 **cannot append to v3**; Trino is experimental; Flink `DynamicSink` cannot do the v2 to v3 change while running, so stop it first.
3. Check the catalog. PyIceberg can write v3 metadata only through a REST catalog whose server writes v3.
4. Rename user columns called `_row_id` or like the other lineage columns.
5. Rehearse on a full copy.
6. Upgrade. Treat it as one-way: the docs describe `format-version` as controlling create and upgrade only.

```sql
ALTER TABLE cat.db.t SET TBLPROPERTIES ('format-version'='3');
```

Existing data files stay valid and are not rewritten.

## Row lineage rules
> Source: https://iceberg.apache.org/spec/

- After an upgrade `next-row-id` starts at 0. Snapshots from before it read null row IDs. New snapshots assign IDs to the existing files.
- Compaction must keep each row's `_row_id`, and unmodified rows keep their last-updated sequence.
- **Equality-delete updates do not preserve lineage.** The row becomes a delete plus a new row with a new ID. A Flink upsert table is therefore a poor source for lineage-based change tracking.
- `_last_updated_timestamp` is a v4 field. Do not expect it.

## Default value rules
> Source: https://iceberg.apache.org/spec/

- `initial-default` is what old rows read. It is set when the column is added and never changes.
- `write-default` is used for later writes that omit the column. It can change.
- Adding a **required** column needs both to be non-null.
- `variant`, `geometry`, `geography` and `unknown` must default to null.
- Readers without default support return null for an optional column and **fail** on a required one.

## v4 status
> Source: https://iceberg.apache.org/spec/

In development, not adopted. Plans: relative paths, a root manifest instead of manifest lists, no new equality deletes, no file-system table commits. Avoid building new designs on equality deletes or Hadoop tables.

## Sources
- https://iceberg.apache.org/spec/
- https://iceberg.apache.org/status/
- https://iceberg.apache.org/docs/latest/configuration/
- https://iceberg.apache.org/docs/latest/flink-writes/
- https://trino.io/docs/current/connector/iceberg.html

Fetched: 2026-12-24
