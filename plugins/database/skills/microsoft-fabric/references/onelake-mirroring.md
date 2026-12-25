# OneLake, Shortcuts, Mirroring and Table-Format Interop

## OneLake structure and durability

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-overview

- One OneLake per tenant; you cannot add or delete one. Hierarchy: tenant, workspace (tied to a capacity and region), item.
- Built on ADLS Gen2. Tables are Delta Parquet or Iceberg. A subset of the ADLS Gen2 and Blob APIs works: the workspace appears as a container and the item as a folder.

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-disaster-recovery

- Storage is ZRS where availability zones exist, otherwise LRS.
- Geo-replication (BCDR) to the paired region is a **per-capacity opt-in**. It is asynchronous and per file, so failover can lose data and leave a table's files inconsistent with each other. Validate tables after failover.

> Source: https://learn.microsoft.com/en-us/fabric/onelake/soft-delete

- File-level soft delete is on by default for 7 days, configurable per workspace. Soft-deleted data is billed like active data.
- Restore with Azure Storage Explorer, `Restore-AzDataLakeGen2DeletedItem` (account `onelake`, endpoint `fabric.microsoft.com`), or the Undelete Blob REST call.

## URIs

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-access-api

```
https://onelake.dfs.fabric.microsoft.com/<workspace>/<item>.<itemtype>/<path>
https://onelake.dfs.fabric.microsoft.com/<workspaceGUID>/<itemGUID>/<path>
https://<region>-onelake.dfs.fabric.microsoft.com/...
https://<wsid>.z<xy>.dfs.fabric.microsoft.com/...          (workspace private link)
```

- Use the GUID form in automation. It works when names contain spaces, which `abfs` does not allow.
- Use the regional endpoint for residency. The global endpoint can move data out of region during resolution.
- If an ADLS tool rejects the URL, it is probably validating the host name and does not accept `dfs.fabric.microsoft.com`.

## Shortcuts

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcuts

- Targets: OneLake, ADLS Gen2, Azure Blob, S3, S3-compatible, GCS, Dataverse, Iceberg, OneDrive/SharePoint, and on-premises sources through the data gateway.
- Lakehouse `Tables/`: top level only, unless the lakehouse is schema-enabled. Delta targets register automatically; a name with a space does not register.
- Lakehouse `Files/`: any depth, no table discovery.
- KQL database: query with `external_table('name')`. An Eventhouse database shortcut needs the same tenant and region.
- Deleting a file through a shortcut deletes the target file. Grant write access through shortcuts deliberately.

| Limit | Value |
|---|---|
| Shortcuts per item | 100,000 |
| Unique external connections per item | 100 |
| Shortcuts in one OneLake path | 10 |
| Shortcut-to-shortcut hops | 5 |
| Names and paths | No `%`, `+` or non-Latin characters |

- Caching applies to GCS, S3, S3-compatible and gateway shortcuts. Retention is 1 to 28 days and resets on access. Enable it in Workspace settings > OneLake.

## Shortcut identity

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcut-security

- Effective access is the more restrictive of the shortcut path and the target path.
- Same-tenant OneLake shortcuts are passthrough by default, or delegated. Cross-tenant and external shortcuts are always delegated. To change mode, delete and recreate the shortcut.
- **Exception:** Direct Lake over SQL, and T-SQL in delegated identity mode, use the **item owner's** identity against the target. The end user's missing target permission does not stop the read. Use Direct Lake over OneLake, or user identity mode, when the caller's rights must apply.
- For a delegated shortcut, set RLS on the producer side only. CLS works on both sides.

## Mirroring

> Source: https://learn.microsoft.com/en-us/fabric/mirroring/overview

| Type | What moves |
|---|---|
| Database mirroring | CDC-style replication into Delta |
| Metadata mirroring | Catalog only, through shortcuts; no data copy |
| Open mirroring | You write files to a landing zone |

- Changes publish as often as every 15 seconds. Treat that as best case, not an SLA.
- Replication compute is free. Replica storage is free up to 1 TB per purchased CU (F64 = 64 TB). Queries are billed.
- Delta retention defaults to 1 day for mirrored databases created in the portal after mid-June 2025, and 7 days for older ones. Raise it before relying on time travel.

> Source: https://learn.microsoft.com/en-us/fabric/mirroring/troubleshooting

- A paused capacity stops replication. After resume, the status stays Paused until you select Resume replication.
- More than 1,000 tables is an error. Capture throttles at 1 TB of changed data per mirrored database per day.
- Alert on `ReplicatorBatchLatency` through workspace monitoring.

## Azure SQL Database as a source

> Source: https://learn.microsoft.com/en-us/fabric/mirroring/azure-sql-database-limitations

**Database blockers:** secondary replicas (writable primary only), CDC enabled, Synapse Link, delayed durability, already mirrored elsewhere, or a different Entra tenant.

**Permissions:** `ALTER ANY EXTERNAL MIRROR`, which `CONTROL` and `db_owner` include. The logical server's managed identity must be its primary identity.

**Tables and columns:**

- Maximum 1,000 tables. "Mirror all data" takes the first 1,000 alphabetically, so select tables explicitly in a large schema.
- Not mirrored: temporal history, ledger, Always Encrypted, in-memory, graph and external tables. Clustered columnstore is not supported.
- Columns skipped: computed, `image`, `text`, `ntext`, `xml`, `rowversion`, `sql_variant`.
- `json` or `vector` columns block the **whole table**. So does a primary key of `datetime2(7)`, `datetimeoffset(7)` or `time(7)`.
- Fractional seconds keep 6 digits. LOBs over 1 MB are truncated to 1 MB.

**Operations:** DDL changes reseed the table, so batch them. Partition switching and primary-key changes are not allowed. DACPAC deployments need `/p:DoNotAlterReplicatedObjects=False`.

**Security:** RLS, column and object permissions, masking and sensitivity labels do not carry over.

## SQL Server as a source

> Source: https://learn.microsoft.com/en-us/fabric/mirroring/sql-server

The source page is dated 2025-11-05; verify before committing to a design.

- SQL Server 2016 to 2022 uses CDC. SQL Server 2025 uses the change feed and needs Azure Arc with the Azure Extension for SQL Server.
- SQL Server 2025 mirroring is not supported on Linux or in Azure VMs.
- Connect through an on-premises or VNet data gateway.
- Long-running transactions hold log truncation. Monitor log growth on the source.

## Delta and Iceberg interop

> Source: https://learn.microsoft.com/en-us/fabric/onelake/onelake-iceberg-tables

- Metadata is virtualized both ways. Delta tables in `Tables/` get a virtual Iceberg `metadata/` folder. An Iceberg shortcut directly under `Tables/` of a **non-schema** lakehouse gets a virtual `_delta_log/`.
- Diagnose with `latest_conversion_log.txt`. For a USER error, fix the source and commit again. For a SYSTEM error, commit again, then contact support.
- Both directions need Parquet, convert only the latest metadata version, and need fewer than 5,000 source commits.
- Iceberg V2 input is supported and V3 partially. Output is always Iceberg V2.

| Direction | Watch for |
|---|---|
| Iceberg to Delta | Equality deletes fail; partition evolution is rejected; no column renames; only identity and temporal transforms carry over; `time` is dropped; `uuid` becomes binary; one metadata set per folder |
| Delta to Iceberg | Use `IcebergCompatV2`, or `IcebergCompatV3` with deletion vectors; Iceberg engines cannot read INT96 timestamps; nested arrays and maps need field IDs or are dropped |

## Sources

- https://learn.microsoft.com/en-us/fabric/onelake/onelake-overview
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-disaster-recovery
- https://learn.microsoft.com/en-us/fabric/onelake/soft-delete
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-access-api
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcuts
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-shortcut-security
- https://learn.microsoft.com/en-us/fabric/mirroring/overview
- https://learn.microsoft.com/en-us/fabric/mirroring/troubleshooting
- https://learn.microsoft.com/en-us/fabric/mirroring/azure-sql-database-limitations
- https://learn.microsoft.com/en-us/fabric/mirroring/sql-server
- https://learn.microsoft.com/en-us/fabric/onelake/onelake-iceberg-tables

Fetched: 2026-12-24
