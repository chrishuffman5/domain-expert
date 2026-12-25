# Spark, SQL Database, Eventhouse, Data Factory and Migration

## Spark runtimes

> Source: https://learn.microsoft.com/en-us/fabric/data-engineering/runtime

| | Runtime 1.3 (end of support announced) | Runtime 2.0 (GA, default for new) |
|---|---|---|
| Spark | 3.5.5 | 4.1 |
| Delta | 3.2 | 4.2 |
| Java / Scala / Python | 11 / 2.12 / 3.11 | 21 / 2.13 / 3.13 |

- Use 2.0 for production. Test custom JARs first: the Scala binary version changes, so 2.12 builds do not carry over.
- Set the runtime on the workspace or in an Environment item.

## Lakehouse maintenance

> Source: https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-table-maintenance

- Run maintenance from the table menu, a pipeline activity (preview), notebooks or REST.
- `VACUUM` keeps 7 days by default. Portal and API requests below 7 days fail unless `spark.databricks.delta.retentionDurationCheck.enabled=false`. Do not disable it on tables with concurrent readers or time travel.

> Source: https://learn.microsoft.com/en-us/fabric/data-engineering/delta-optimization-and-v-order

- Spark V-Order is off by default in new workspaces. Enable it for tables that SQL or Direct Lake reads heavily.

| Scope | Setting |
|---|---|
| Session | `spark.sql.parquet.vorder.default` |
| Table | `delta.parquet.vorder.enabled` |
| Writer | `parquet.vorder.enabled` |

- `spark.sql.parquet.vorder.enable` was removed in runtime 1.3. Replace it in older notebooks.

## SQL database in Fabric

> Source: https://learn.microsoft.com/en-us/fabric/database/sql/limitations

- Same engine as Azure SQL Database, compatibility levels 100 to 170. For engine behaviour and tuning, use the `sql-server` skill.
- Missing compared with Azure SQL Database: Always Encrypted, ledger, in-memory tables, CDC, application roles, server roles, logins, elastic features, SQL Server Auditing, active geo-replication and DTC.
- There is no SQL Server Agent. Schedule with pipelines or Airflow.
- Create a clustered columnstore index only at table creation, or with mirroring stopped.
- Column names cannot contain spaces or `` ` , ; { } ( ) = ``.
- Run cross-database three-part-name queries through the SQL analytics endpoint.
- You cannot reuse a database name after deletion.
- Only the Default connection policy exists. Clients need 1433 to the gateway and 11000-11999 to Azure SQL IPs.
- All eligible tables mirror to OneLake automatically.

> Source: https://learn.microsoft.com/en-us/fabric/database/sql/backup

- Point-in-time restore: 7 days by default, 1 to 35 configurable. Full backups weekly, log backups about every 10 minutes. Inspect `sys.dm_database_backups`.
- Restore creates a new database, only in the same workspace and only through the portal. There are no geo-replicated or long-term backups, so plan separate exports for regional DR or compliance retention.

## Eventhouse and KQL database

> Source: https://learn.microsoft.com/en-us/fabric/real-time-intelligence/data-policies

- Retention and hot-cache both default to **3,650 days**. Lower the caching policy on day one to control cost; it must not exceed retention.

> Source: https://learn.microsoft.com/en-us/fabric/real-time-intelligence/eventhouse

- An idle Eventhouse suspends and takes a few seconds to reactivate. Use Capacity Planner minimum-capacity windows (60-minute blocks, 7-day schedule) for latency-sensitive hours.

> Source: https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-house-onelake-availability

- OneLake availability publishes a Delta copy per database or table.
- While it is on, you cannot rename tables, change column types, apply RLS, or delete, truncate or purge data. Settle the schema and RLS first.
- Turning it off soft-deletes the OneLake copy; turning it on again backfills.
- Track it in `MirroredDatabaseTableExecution` with workspace monitoring.

## Data Factory limits

> Source: https://learn.microsoft.com/en-us/fabric/data-factory/data-factory-limitations

| Limit | Value |
|---|---|
| Pipelines per workspace | 1,000 |
| Concurrent runs | 10,000 |
| Concurrent external activities, or Lookup/GetMetadata/Delete | 100 |
| Activities / parameters / schedules per pipeline | 120 / 50 / 20 |
| ForEach items; parallelism | 100,000; 20 default, 50 maximum |
| Lookup rows | 5,000 |
| Activity timeout | 24 hours |
| Queued runs per pipeline | 100 |

- Tumbling windows are only partly covered, by interval schedules.
- If a pipeline fails with a stale authentication token, save it again.

## Azure Data Factory to Fabric

> Source: https://learn.microsoft.com/en-us/fabric/data-factory/compare-fabric-data-factory-and-azure-data-factory

| ADF | Fabric |
|---|---|
| Linked service | Connection |
| Dataset, publish step | Do not exist |
| Self-hosted integration runtime | On-premises data gateway |
| Mapping data flow | Dataflow Gen2 |
| CDC | Copy job |
| Synapse Link | Mirroring |
| Execute pipeline | Invoke pipeline |
| Azure-SSIS IR; managed VNet and private endpoints | "To be determined"; confirm before migrating |

> Source: https://learn.microsoft.com/en-us/fabric/data-factory/how-to-upgrade-your-azure-data-factory-pipelines-to-fabric-data-factory

1. Mount the factory with "View in Fabric" (preview). Billing stays in ADF.
2. Run "Assess and Upgrade", which is read-only, and resolve the pipelines not marked Ready.
3. Map linked services to connections, then start the upgrade (preview).

There is no forced upgrade or deadline; ADF stays supported. Viewer access added for the mount is not synced or removed automatically, so clean it up.

## Synapse pipelines to Fabric

> Source: https://learn.microsoft.com/en-us/fabric/data-factory/how-to-upgrade-your-azure-synapse-analytics-pipelines-to-fabric-data-factory

Start from Integrate hub > Migrate to Fabric (preview). **Migrate Spark items first** with the Synapse-to-Fabric Spark Migration Assistant. Otherwise the notebook activities arrive unmapped and deactivated.

## Synapse dedicated SQL pool to Warehouse

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-synapse-dedicated-sql-pool-planning

- Indexes and distribution settings are not carried over. Do not try to map `HASH` keys; decide on `CLUSTER BY` from `WHERE` predicates.
- Type mapping: `money` to `decimal(19,4)`, `smallmoney` to `decimal(10,4)`, `nvarchar` to `varchar`.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-synapse-dedicated-sql-pool-methods

- Data: extract with `CETAS` to Parquet in ADLS, then load with `COPY INTO` or Data Factory.
- Schema: DACPAC or SQL projects.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-assistant

- Migration Assistant accepts a DACPAC, a zip of `.sql` or `.bteq`, or a live connection. It converts schema, offers Copilot fixes, and moves data with a copy job.

Recommended order:

1. Lint the DDL and procedures with `scripts/lint_fabric_tsql.py`.
2. Rewrite isolation hints, savepoints, triggers and materialized views by hand. They need design changes, not syntax changes.
3. Convert schema, load data, then create manual statistics.
4. Add unenforced keys and duplicate checks.
5. Test writers at production concurrency. Table-level conflicts do not appear in single-user tests.

## Sources

- https://learn.microsoft.com/en-us/fabric/data-engineering/runtime
- https://learn.microsoft.com/en-us/fabric/data-engineering/lakehouse-table-maintenance
- https://learn.microsoft.com/en-us/fabric/data-engineering/delta-optimization-and-v-order
- https://learn.microsoft.com/en-us/fabric/database/sql/limitations
- https://learn.microsoft.com/en-us/fabric/database/sql/backup
- https://learn.microsoft.com/en-us/fabric/real-time-intelligence/data-policies
- https://learn.microsoft.com/en-us/fabric/real-time-intelligence/eventhouse
- https://learn.microsoft.com/en-us/fabric/real-time-intelligence/event-house-onelake-availability
- https://learn.microsoft.com/en-us/fabric/data-factory/data-factory-limitations
- https://learn.microsoft.com/en-us/fabric/data-factory/compare-fabric-data-factory-and-azure-data-factory
- https://learn.microsoft.com/en-us/fabric/data-factory/how-to-upgrade-your-azure-data-factory-pipelines-to-fabric-data-factory
- https://learn.microsoft.com/en-us/fabric/data-factory/how-to-upgrade-your-azure-synapse-analytics-pipelines-to-fabric-data-factory
- https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-synapse-dedicated-sql-pool-planning
- https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-synapse-dedicated-sql-pool-methods
- https://learn.microsoft.com/en-us/fabric/data-warehouse/migration-assistant

Fetched: 2026-12-24
