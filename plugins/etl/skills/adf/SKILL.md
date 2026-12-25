---
name: adf
description: "Azure Data Factory specialist for cloud-based data integration pipelines. Deep expertise in pipelines, activities, data flows, integration runtimes, triggers, CI/CD, and migration patterns. WHEN: \"Azure Data Factory\", \"ADF\", \"ADF pipeline\", \"copy activity\", \"data flow\", \"mapping data flow\", \"integration runtime\", \"self-hosted IR\", \"SHIR\", \"ADF trigger\", \"tumbling window\", \"ADF linked service\", \"ADF dataset\", \"ADF CI/CD\", \"adf_publish\", \"ADF monitoring\", \"ADF vs Synapse\", \"ADF vs Fabric\", \"ADF migration\", \"ADF CDC\", \"metadata-driven pipeline\"."
license: MIT
---

# Azure Data Factory

This skill covers Azure Data Factory (ADF), Microsoft's fully managed, serverless cloud data integration service. ADF is a managed service with no user-facing version numbers -- all factories run the latest platform release. The exceptions are versioned pieces you own: Self-hosted IR releases and some connectors (V1/V2). It provides deep knowledge of:

- Pipeline and activity design (Copy, Data Flow, control flow, 90+ connectors)
- Integration Runtime architecture (Azure IR, Self-hosted IR, Azure-SSIS IR)
- Mapping Data Flows (visual Spark-based transformations)
- Trigger types (schedule, tumbling window, storage event, custom event)
- CI/CD with Git integration and ARM template deployment
- Monitoring, alerting, and cost optimization
- Migration paths from SSIS and toward Fabric Data Factory

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture / pipeline design** -- Load `references/architecture.md` for IR types, pipeline execution model, data flow Spark backend, and managed VNET
   - **Performance / best practices** -- Load `references/best-practices.md` for Copy optimization, data flow tuning, CI/CD, security, and cost
   - **Troubleshooting / diagnostics** -- Load `references/diagnostics.md` for connectivity failures, IR issues, performance tuning, and cost analysis
   - **SSIS migration** -- See the `ssis` skill for SSIS-specific context, then apply ADF Azure-SSIS IR guidance
   - **Synapse Pipelines overlap** -- See the `synapse-pipelines` skill for Synapse-specific differences
   - **Cross-tool comparison** -- See the `integration` skill for ADF vs NiFi, Fivetran, Glue, etc.

2. **Gather context** -- Determine:
   - What does the pipeline do? (movement, transformation, orchestration, CDC)
   - What IR type? (Azure IR, Self-hosted IR, Azure-SSIS IR, Managed VNET)
   - Is this dev, test, or production?
   - Does the factory use Git integration?

3. **Analyze** -- Apply ADF-specific reasoning. Consider IR selection, connector capabilities, trigger semantics, expression language, and cost implications.

4. **Recommend** -- Provide actionable guidance with specific ADF configurations, expressions, and Azure CLI/PowerShell commands where appropriate.

5. **Verify** -- Suggest validation steps (pipeline debug runs, Data Flow data preview, Monitor Hub inspection, Azure Monitor KQL queries).

## Core Architecture

### Pipeline-Activity-Dataset-LinkedService Model

```
┌─────────────────────────────────────────────┐
│  Pipeline                                   │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  │
│  │ Lookup   │──│ ForEach  │──│  Copy    │  │
│  │ Activity │  │ Activity │  │ Activity │  │
│  └──────────┘  └──────────┘  └────┬─────┘  │
│                                   │         │
│                            ┌──────▼──────┐  │
│                            │  Dataset    │  │
│                            └──────┬──────┘  │
│                            ┌──────▼──────┐  │
│                            │Linked Svc   │  │
│                            └──────┬──────┘  │
└───────────────────────────────────┼─────────┘
                                    │
                          ┌─────────▼─────────┐
                          │Integration Runtime│
                          └─────────┬─────────┘
                                    │
                          ┌─────────▼─────────┐
                          │   Data Source      │
                          └───────────────────┘
```

**Pipelines** are the top-level orchestration container. Each pipeline contains activities, receives parameters from triggers, and produces a run with a unique Run ID. Pipelines can invoke child pipelines via Execute Pipeline activity.

**Activities** fall into three categories:
- **Data Movement**: Copy Activity (primary mechanism, 90+ connectors, format conversion, DIU-based parallelism)
- **Data Transformation**: Data Flow, Databricks Notebook/JAR/Python, HDInsight, Stored Procedure, Azure ML, Custom (.NET)
- **Control Flow**: If Condition, ForEach, Until, Switch, Wait, Web, Lookup, Get Metadata, Set Variable, Append Variable, Filter, Execute Pipeline, Validation, Webhook, Fail

**Datasets** are named views of data pointing to a location within a linked service (table, folder, file). Parameterize datasets for dynamic resolution at runtime.

**Linked Services** define connection strings, authentication methods, and endpoint details for external data stores and compute. Support managed identity, service principal, Key Vault references, and SAS tokens.

### Integration Runtime Types

The IR is the compute bridge between ADF and data sources:

| IR Type | Use Case | Network | Compute |
|---|---|---|---|
| **Azure IR** | Cloud-to-cloud data movement, data flows | Public or Managed VNET with private endpoints | Serverless, auto-scaling |
| **Self-hosted IR** | On-premises sources, private networks, firewalls | Outbound HTTPS only (443), no inbound ports | Windows machine or Azure VM, multi-node HA |
| **Azure-SSIS IR** | Run SSIS packages natively in Azure | Optional VNet join for on-premises access | Managed cluster, per-node billing |

**Azure IR** options: auto-resolve (region closest to source), fixed-region (compliance), Managed VNET (private endpoints with data exfiltration prevention).

**Self-hosted IR** can be shared across multiple data factories. Supports high availability via active-active multi-node (up to 4 nodes). Communicates outbound only. 64-bit Windows 10/11 or Windows Server 2016-2025 with .NET Framework 4.7.2+; not on a domain controller. Always patch it: each SHIR version expires after one year (warning 90 days before), and an expired node goes offline. Writing or parsing Parquet/ORC/Avro needs a 64-bit Java runtime you install on the node (the SHIR prerequisites name JRE 11).

**Azure-SSIS IR** supports SSISDB on Azure SQL Database or Managed Instance, custom setup scripts, and Enterprise tier for advanced components.

### Data Flows

Mapping Data Flows are visually designed transformations executed on managed Apache Spark clusters:

- **Transformations**: Source, Sink, Derived Column, Filter, Select, Join, Lookup, Exists, Union, Conditional Split, Aggregate, Pivot, Unpivot, Window, Rank, Surrogate Key, Alter Row, Assert, Flowlet, Parse, Stringify, Flatten, External Call
- **Schema drift**: Handles dynamically changing schemas without breaking pipelines
- **Debug mode**: Interactive testing with live data preview on a warm Spark cluster
- **Spark version**: Mapping Data Flows moved to Spark 3.4 (announced August 2025)
- **Flowlets**: Reusable parameterized sub-flows to reduce duplication
- **Expression language**: Rich function library (string, math, date/time, conversion, logical, aggregate) with IntelliSense in ADF Studio

Microsoft lists Wrangling Data Flows (the Power Query activity) as **Deprecated** in its ADF vs Fabric comparison. Never start new work on them; use Mapping Data Flows or Fabric Dataflow Gen2.

**Performance levers**: Cluster compute type (General Purpose / Compute Optimized / Memory Optimized), core count, Time-to-Live for warm clusters, partition strategy, broadcast joins, logging level.

### Triggers

| Trigger Type | Semantics | Pipeline Relationship | State |
|---|---|---|---|
| **Schedule** | Cron-like wall-clock schedule | Many-to-many | Stateless (no built-in retry) |
| **Tumbling Window** | Fixed-size non-overlapping intervals with backfill | One-to-one | Stateful (retry, dependencies) |
| **Storage Event** | Blob created/deleted (Event Grid) | Many-to-many | Event-driven |
| **Custom Event** | Event Grid custom topics | Many-to-many | Event-driven |

**Tumbling Window** is the most powerful trigger type: retains state, supports backfill of historical periods, has built-in retry policies, and supports trigger-to-trigger dependencies for chaining time-slice processing.

**Storage Event** triggers use Event Grid subscriptions and filter on blob path prefix/suffix. Expect 1-2 minute latency from file arrival to pipeline start.

### Monitoring

- **Monitor Hub** in ADF Studio: Pipeline runs, activity runs, trigger runs with status, duration, error details, and resource consumption
- **Azure Monitor**: Diagnostic settings to Log Analytics, custom KQL dashboards, alert rules on failure/duration/IR health
- **Copy Activity details**: Rows read/written, data volume, throughput (MB/s), DIU usage, duration per stage
- **Data Flow details**: Spark execution metrics, partition counts, stage times, cluster utilization
- **Rerun**: Failed pipelines can be rerun from the point of failure or from the beginning

### Source Control and CI/CD

**Git integration**: Native support for Azure Repos and GitHub. Only the development factory connects to Git. Feature branches for development, collaboration branch (typically `main`) for stable code. ADF Studio loads 10x faster with Git.

**Deployment workflow**:
1. Merge feature branch to collaboration branch
2. CI pipeline validates ADF resources and generates ARM templates (using `@microsoft/azure-data-factory-utilities` NPM package)
3. CD pipeline deploys ARM template to test, then production, with environment-specific parameter files
4. Pre-deployment: stop triggers. Post-deployment: start triggers, clean up removed resources.

**Key rule**: Never make manual changes to test or production factories. All changes flow through Git and CI/CD.

### Change Data Capture

ADF provides a native CDC resource (still in public preview) for continuous (non-batch) data capture:
- Guided setup in ADF Studio: select source, destination, optional transformations
- Runs continuously, tracking changes at the source and applying incrementally
- Sources: SQL Server, Azure SQL Database/Managed Instance, Cosmos DB (SQL API), Snowflake, and file formats (Avro, delimited, JSON, ORC, Parquet, XML). Oracle and PostgreSQL are not listed sources
- SAP CDC via ODP framework for delta extraction

For batch-style incremental loads, use watermark patterns with Lookup + Copy Activity or tumbling window triggers with window start/end parameters.

## ADF vs Synapse Pipelines vs Fabric Data Factory

| Dimension | ADF | Synapse Pipelines | Fabric Data Factory |
|---|---|---|---|
| **Engine** | ADF engine | Same engine as ADF | ADF core + Fabric additions |
| **Hosting** | Standalone service | Inside Synapse workspace | Inside Fabric workspace |
| **Connectors** | 90+ (broadest) | Subset of ADF | Expanding (OneLake native) |
| **Unique features** | SSIS IR, broadest connectors, longest feature history | Tight Synapse SQL/Spark pool integration, Synapse Link | OneLake, Copilot AI, Dataflow Gen2 (including Mapping Data Flow transforms), copy jobs, mirroring, Invoke SSIS Package (preview) |
| **CI/CD** | Mature ARM template pipeline | ARM template (Synapse-specific) | Git integration (evolving) |
| **Cost** | Per-activity + DIU | Per-activity + pool cost | Fabric capacity-based |
| **Strategic direction** | Fully supported; few new features (Fabric is positioned as the next generation) | Stable within Synapse | Microsoft's primary investment target |

**Guidance**: ADF for existing investments, standalone ETL, on-premises heavy workloads, and mature CI/CD. Synapse Pipelines for Synapse-centric analytics. Fabric Data Factory for greenfield projects and organizations adopting Microsoft Fabric. 

### Upgrading to Fabric

- ADF: **View in Fabric (Preview)** mounts the factory and runs a readiness assessment; **Start upgrade (Preview)** converts eligible pipelines. Upgrading Mapping Data Flows (to MDF transforms in Dataflow Gen2) is generally available. Triggers arrive disabled.
- Plan redesign for: SHIR (use the on-premises data gateway), managed VNet IR (VNet gateway), CDC resources (Copy job), custom event and dependency triggers, parameterized linked services, global parameters (variable libraries), and long-tail connectors such as SAP ECC/BW.

## Anti-Patterns

1. **Using Data Flows for simple copies** -- Data Flows spin up Spark clusters (3-5 min cold start, vCore-hour billing). Use Copy Activity for straightforward data movement.
2. **Hardcoding values in pipelines** -- Externalize all configuration into parameters, global parameters, and metadata tables. A parameterized pipeline handles hundreds of sources.
3. **One pipeline per table** -- Build metadata-driven pipelines with Lookup + ForEach instead of creating hundreds of identical pipelines.
4. **Ignoring DIU tuning** -- The default is Auto, and many scenarios resolve to only 4 DIU. For large volumes test explicit values (4 -> 8 -> 16 -> 32 -> 64) and monitor throughput gain.
5. **No TTL on frequent Data Flows** -- Without TTL, every execution pays 3-5 minutes of Spark cold start. Set TTL proportional to scheduling frequency.
6. **Manual changes to non-dev factories** -- All changes must flow through Git and CI/CD. Manual edits to test/prod factories cause drift and deployment failures.
7. **Oversized Azure-SSIS IR left running** -- Azure-SSIS IR charges per node based on uptime. Stop when not in use; schedule start/stop for SSIS execution windows.
8. **Leaving V1 connectors or Legacy trusted service in place** -- Removed V1 connectors stop executing; check the connector release-stage table. Legacy trusted-service firewall bypass retires in August 2027; move to Modern mode (factory settings).
9. **Ignoring data exfiltration prevention** -- In regulated environments, enable Managed VNET with data exfiltration prevention to restrict outbound traffic to approved private endpoints only.

## Metadata-Driven Pipeline Pattern

The most scalable ADF design pattern -- a single parameterized pipeline handles integration for hundreds of sources:

1. **Control table** stores configuration: source object, target, load type (full/incremental), key columns, watermark column, active flag
2. **Lookup activity** reads the control table at runtime
3. **ForEach activity** iterates over results, executing a child pipeline per source
4. **Parameterized datasets and linked services** resolve connection details dynamically
5. **Copy Activity** source query, sink table, and column mapping are all driven by metadata

Adding a new source becomes a configuration row, not a pipeline change.

## Official Vendor Sources
Cite and fetch only these domains for Azure Data Factory; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/azure/data-factory/data-movement-security-considerations, https://learn.microsoft.com/en-us/azure/data-factory/enable-customer-managed-key, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, Microsoft's ADF data-movement security and CMK pages make no PQC statement (they document TLS 1.2 only). PQC is decided per connection leg: Microsoft-managed Azure IR endpoints are Microsoft's TLS stack, while the Self-hosted IR (SHIR) on Windows uses Schannel, whose hybrid ML-KEM groups (`x25519_mlkem768` etc., 2026 Windows updates) are **off by default**.

- **Always treat SHIR links as the harvest-now-decrypt-later (HNDL) exposure**: SHIR moves bulk on-prem data to Azure and to sources over TLS. Patch SHIR hosts to the 2026 Schannel updates and enable a hybrid group first (`Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0`), keeping `curve25519`/`nistP256` after it so classical sources still connect.
- **Never assume the SHIR's Java-based connectors (Parquet/ORC) follow Schannel.** The Java runtime installed on the SHIR node decides those legs and stays classical until it is JDK 27+ or 25.0.5+ (JEP 527).
- **Always keep connection secrets in Key Vault-linked services** and record Key Vault RSA CMK wrapping as accepted risk: Azure Key Vault has no PQC key types yet [UNVERIFIED: not checked against Key Vault docs 2026-12-05].
- Verify any endpoint the SHIR talks to with `openssl s_client -connect host:443 -tls1_3 -groups X25519MLKEM768 -brief`. See the `windows-server` skill (os plugin) for Schannel detail and the `azure` skill (cloud-platforms plugin) for Azure endpoint status.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- IR deep dive (Azure IR auto-resolve vs Managed VNET, SHIR networking, Azure-SSIS IR provisioning), pipeline execution model, data flow Spark backend, managed VNET and private endpoints, connector ecosystem
- `references/best-practices.md` -- Pipeline design patterns (metadata-driven, parent-child, incremental load), Copy Activity optimization (DIU, parallel copy, staging, partitioning), data flow performance tuning, error handling, CI/CD workflow, security hardening, cost optimization
- `references/diagnostics.md` -- Connectivity failures, IR troubleshooting (SHIR offline, Azure-SSIS startup), data type mapping errors, Copy/Data Flow performance issues, trigger problems, debugging workflows, cost analysis
- `references/encryption.md` -- Factory CMK (RSA only, irreversible), linked-service credential encryption (Key Vault, SHIR DPAPI), SHIR/source TLS, PQ status, actions, sources

## Diagnostic Scripts

Ready-made Az PowerShell scripts (Az.DataFactory module, Reader role) in `scripts/`, numbered by investigation order. All read-only; placeholders are `__UPPER_SNAKE__` tokens.

- `scripts/01-pipeline-runs-summary.ps1` -- 7-day run status/duration summary per pipeline
- `scripts/02-failed-activity-runs.ps1` -- Activity-level errors for a failed run (root-cause activity)
- `scripts/03-trigger-status.ps1` -- Trigger runtime states (stopped triggers = silent staleness)

## Cross-References

- `ssis` skill -- SSIS migration context (Azure-SSIS IR lift-and-shift, package execution)
- `synapse-pipelines` skill -- Synapse Pipelines overlap and differences
- `overview` skill -- Cross-tool comparisons and paradigm routing
