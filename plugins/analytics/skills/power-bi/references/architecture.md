# Power BI Architecture Reference

## VertiPaq Engine (Import Mode)

VertiPaq is the in-memory columnar storage and query engine that powers Import mode and Direct Lake mode in Power BI.

### Columnar Storage

Data is stored column-by-column rather than row-by-row:
- Each column is independently compressed using value encoding, dictionary encoding, or run-length encoding
- VertiPaq automatically selects the optimal encoding per column based on data characteristics
- Columnar storage compresses well; the ratio depends mainly on column cardinality
- Only columns referenced by a query are scanned, not entire rows

### Compression and Cardinality

Column cardinality (number of distinct values) is the primary driver of model size:

| Column Type | Cardinality | Compression | Impact |
|---|---|---|---|
| Boolean/flag | 2-5 values | Excellent (RLE) | Negligible size |
| Category/status | 10-100 values | Excellent (dictionary + RLE) | Negligible size |
| Date (day grain) | ~3,650 for 10 years | Good (dictionary) | Small |
| Integer ID (surrogate) | Millions | Moderate (dictionary) | Moderate |
| GUID/hash string | Millions (all unique) | Poor (dictionary with large dictionary size) | Large -- avoid in fact tables |
| Free-text/description | Millions (all unique) | Poor | Very large -- remove from Import models |

**Key rule:** Remove high-cardinality text columns from fact tables. Move them to dimension tables where the row count is lower.

### Relationship Materialization

Relationships in VertiPaq are materialized as join indexes:
- One-to-many relationships are stored as bitmaps mapping the "one" side key to "many" side row positions
- Referential integrity violations (orphan keys in fact tables with no matching dimension row) create a blank row in the dimension and consume additional memory
- Validate referential integrity: check "Assume Referential Integrity" on DirectQuery relationships; for Import, clean orphan keys in Power Query

### Encoding Types

| Encoding | Mechanism | When Used |
|---|---|---|
| **Value encoding** | Stores actual values (no dictionary); uses mathematical encoding | Low-cardinality numeric columns |
| **Hash encoding** | Dictionary maps values to integers; stores integers in column | String columns, high-cardinality numerics |
| **Run-Length Encoding (RLE)** | Compresses consecutive repeated values | Applied on top of value/hash encoding when beneficial |

VertiPaq chooses encoding automatically. You cannot override it, but you can influence it by reducing cardinality (bucketing, removing unnecessary precision).

### Query Execution: Storage Engine vs Formula Engine

Every DAX query is processed by two engines:

**Storage Engine (SE):**
- Scans compressed columnar data
- Multithreaded (uses all available cores)
- Produces result sets (datacaches) for the Formula Engine
- Handles: column scans, filters, simple aggregations (SUM, COUNT, MIN, MAX)
- Queries are cached -- repeated identical SE queries return instantly

**Formula Engine (FE):**
- Single-threaded
- Evaluates complex DAX logic: iterators, context transition, complex CALCULATE patterns
- Receives datacaches from SE and performs final computation
- The performance bottleneck for complex measures

**Optimization goal:** Push as much work as possible to the multithreaded Storage Engine. Minimize Formula Engine involvement by avoiding iterators on large tables, using native aggregations, and leveraging variables.

### Memory Architecture

- Each semantic model loads into memory when first queried
- Models are evicted from memory under memory pressure or inactivity
- Premium/Fabric capacity guarantees dedicated memory; shared capacity models compete for resources
- Large semantic model storage format (capacity and PPU): lets models exceed 1 GB; data is paged into memory on demand
- Model memory = sum of all column data + relationship indexes + calculated tables + dictionary sizes

## DirectQuery Mechanics

In DirectQuery mode, Power BI does not store data. Instead, it generates queries against the source database at runtime.

### Query Generation

1. User interacts with a visual (slicer change, drill, page load)
2. Power BI generates a DAX query representing what the visual needs
3. The DAX engine translates the DAX query into one or more source-native queries (SQL for relational databases)
4. Source queries are sent to the data source via the appropriate connector
5. Results are returned and rendered in the visual

### Performance Characteristics

- **Latency:** Every interaction generates a round-trip to the source database; response time depends on source optimization.
- **Source load:** Power BI can generate dozens of concurrent queries for a single report page (one per visual). The source database must be sized to handle this.
- **Query folding:** Not all DAX patterns translate cleanly to SQL. Complex measures may result in suboptimal source queries.
- **Row limits:** A DirectQuery source query returning more than 1 million rows fails by default; through a gateway the uncompressed response limit is 16 MB.

### Optimization for DirectQuery

1. Create proper indexes on the source database for columns used in filters, aggregations, and joins
2. Use aggregation tables (Dual mode) to serve common queries from cache
3. Limit visuals per page to reduce concurrent source queries
4. Avoid complex DAX measures that don't fold well to SQL
5. Consider composite models: Import for dimensions, DirectQuery for large fact tables

## Direct Lake Architecture

Direct Lake reads Delta tables from OneLake into VertiPaq without importing them. It requires Fabric (or P) capacity.

| | Direct Lake on OneLake (recommended for new models) | Direct Lake on SQL |
|---|---|---|
| Sources | One or more Fabric items with Delta tables | One Fabric item with a SQL analytics endpoint |
| DirectQuery fallback | None | Yes, controlled by `DirectLakeBehavior` |
| Guardrail exceeded | Refresh fails, model not queryable | Falls back (refresh succeeds with warning) |
| Composite with Import tables | Yes | No |
| SQL views | Not supported | Served by fallback |

### How Direct Lake Works

1. Data resides in OneLake as Delta/Parquet files (written by Data Factory, Spark, dataflows, or other Fabric workloads)
2. The first query that needs a column loads it from OneLake and converts it to VertiPaq form (transcoding)
3. Once resident, query performance is comparable to Import mode
4. Columns can be evicted by framing after source changes, inactivity, or memory pressure

### Framing

Framing is a refresh that reads Delta log metadata and pins the model to the current table versions; it usually takes seconds.
- Queries see data as of the last successful framing, not necessarily the latest commit
- "Keep your Direct Lake data up to date" (on by default) frames automatically; turn it off to control when ETL results appear
- Incremental framing keeps unchanged segments in memory; overwrite-style loads force a full reload

### Guardrails (per table unless noted; checked 2026-12-25)

| SKU | Rows (millions) | Parquet files / row groups | Model size on OneLake (GB) | Max memory (GB) |
|---|---|---|---|---|
| F2-F8 | 300 | 1,000 | 10 | 3 |
| F16 / F32 | 300 | 1,000 | 20 / 40 | 5 / 10 |
| F64 | 1,500 | 5,000 | Unlimited | 25 |
| F128 / F256 | 3,000 / 6,000 | 5,000 | Unlimited | 50 / 100 |
| F512 | 12,000 | 10,000 | Unlimited | 200 |
| F1024+ | 24,000 | 10,000 | Unlimited | 400 |

### Fallback Diagnosis (Direct Lake on SQL)

- `DirectLakeBehavior`: `Automatic` (default), `DirectLakeOnly` (fail instead; use in development), `DirectQueryOnly`
- Triggers: SQL RLS/OLS/dynamic data masking on the endpoint, unmaterialized views, guardrails exceeded, table not framed
- Run `EVALUATE TABLETRAITS()` and read `[DirectLakeFallbackInfo]`

### Other Limits

- No gateways, no My workspace, no binary or GUID columns, source and model workspaces in the same region
- Composite with Import tables (Direct Lake on OneLake): mix lakehouse data with reference tables from Excel, SharePoint, or other sources

## Power BI Service Architecture

### Workspaces

Workspaces are organizational containers for all Power BI artifacts:
- Reports, semantic models, dataflows, paginated reports (datamarts are retired)
- Workspace type: Fabric (F) or Premium (P) capacity, PPU, Embedded, or Pro (shared)
- Roles: Admin, Member, Contributor, Viewer
- Best practice: Assign Microsoft Entra ID groups to workspace roles, not individual users

### Deployment Pipelines

Built-in ALM tool for promoting content across environments:
- 2-10 stages (default: Dev, Test, Prod); number and names are fixed after creation
- Compare content between stages; deploy selectively
- Deployment rules for environment-specific parameters (connection strings, data sources)
- Automate via REST API for CI/CD integration
- Stage workspaces need Fabric (any F, P, trial) capacity or PPU (PPU holds Power BI items only)
- Org apps can be deployed through pipelines

### XMLA Endpoint

Access to semantic models via the XMLA protocol (same protocol as SSAS):
- Enables third-party tools: Tabular Editor, ALM Toolkit, DAX Studio
- Supports scripted deployments via TMSL (Tabular Model Scripting Language)
- Programmatic partition management for incremental refresh
- Available for PPU, Embedded, and capacity workspaces (including small F SKUs); writes need the XMLA endpoint set to read/write

### Git Integration (PBIR Format)

- PBIR: JSON-based report format designed for source control (vs binary .pbix)
- GA and the default format; PBIR-Legacy reports convert when edited and saved
- Enables meaningful diffs and branch-based development
- Combine with Fabric git integration for full DevOps workflow
- TMDL (Tabular Model Definition Language) for semantic model definitions in source control

## Fabric Convergence

### Strategic Direction

Power BI is the analytics/visualization layer within Microsoft Fabric. The platform investment is increasingly Fabric-centric:
- OneLake as the universal data lake for all analytics data
- Direct Lake as the primary high-performance storage mode for Fabric
- Data Factory, Data Engineering, and Real-Time Intelligence produce data consumed by Power BI
- Unified security model spanning OneLake access control, workspace roles, and RLS

### What Fabric Adds Beyond Standalone Power BI

| Capability | Standalone Power BI | With Fabric |
|---|---|---|
| OneLake | Not available | Unified data lake for all analytics |
| Direct Lake | Not available | In-memory performance without import |
| Data Factory | Limited (dataflows only) | Full ETL/ELT orchestration |
| Data Engineering | Not available | Spark notebooks, lakehouses |
| Real-Time Intelligence | Real-time streaming (no new models after Oct 31, 2027) | Full real-time analytics engine |
| Capacity billing | Per-user (Pro/PPU) | F-SKU with Azure metering, pause/resume |

### Streaming Data (Migration)

Creation of push, streaming and PubNub semantic models and streaming tiles ends after October 31, 2027; existing streaming models are stated to be unaffected. Path for new work: Real-Time Intelligence in Fabric with Eventstreams and KQL databases.

## Embedded Analytics Architecture

### App-Owns-Data (Embed for Customers)

- Application authenticates via service principal (certificate-based, no MFA, no password expiry)
- Users do not need Power BI licenses
- Pay by capacity (F, A/EM or P SKU), not per user
- Best for ISVs and customer-facing applications
- Supports DirectQuery, Import, and Direct Lake models

### User-Owns-Data (Embed for Your Org)

- Users authenticate with their own Microsoft Entra ID token
- Each user needs Pro or PPU (viewers need neither on F64+ or P capacity)
- Best for internal portals and intranets
- Simpler to implement but per-user licensing cost

### Embedding Implementation

- JavaScript SDK (`powerbi-client`) for iframe-based embedding
- REST APIs for programmatic report and semantic model management
- Row-Level Security enforced through effective identity tokens
- Capacity isolation: embed workloads run on dedicated capacity, not shared infrastructure

## Power BI Report Server (On-Premises)

On-premises reporting solution for organizations that cannot use cloud:
- Releases in January, May and September (vs monthly for cloud); latest: September 2026 (checked 2026-12-25); each release is supported for 12 months
- With SQL Server 2025, PBIRS replaces SSRS as the default on-premises reporting product (SSRS 2022 is supported to January 11, 2033)
- Supports Power BI reports (.pbix) and paginated reports (.rdl)
- Does NOT support: Copilot, AI features, Direct Lake, dataflows, deployment pipelines, apps, Q&A, monthly feature updates
- Licensing: SQL Server 2025 Enterprise or Standard (same product key); SQL Server 2022 and earlier require Enterprise core licenses with active Software Assurance
