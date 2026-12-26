---
name: power-bi
description: "Microsoft Power BI expert. Deep expertise in semantic models, DAX, Power Query (M), storage modes, Fabric integration, report design, and governance. WHEN: \"Power BI\", \"Power BI Desktop\", \"Power BI Service\", \"DAX\", \"DAX formula\", \"DAX measure\", \"CALCULATE\", \"filter context\", \"row context\", \"Power Query\", \"M language\", \"query folding\", \"VertiPaq\", \"DirectQuery\", \"Direct Lake\", \"semantic model\", \"Power BI dataset\", \"Power BI report\", \"Power BI dashboard\", \"Power BI Embedded\", \"Power BI gateway\", \"Power BI refresh\", \"paginated report\", \"RDL\", \"PBIX\", \"PBIR\", \"Power BI capacity\", \"PPU\", \"Power BI Premium\", \"Fabric Power BI\", \"Power BI Copilot\", \"Power BI RLS\", \"deployment pipeline Power BI\"."
license: MIT
---

# Power BI

This skill covers Microsoft Power BI, the business intelligence and analytics platform now deeply integrated with Microsoft Fabric, in depth:

- Semantic model design (star schema, relationships, calculation groups, hierarchies)
- DAX (measures, calculated columns, row context, filter context, CALCULATE, time intelligence, visual calculations)
- Power Query / M language (transformations, query folding, dataflows Gen2)
- Storage modes (Import/VertiPaq, DirectQuery, Direct Lake, Dual, Composite)
- Power BI Service (workspaces, apps, deployment pipelines, XMLA endpoints, git integration)
- Fabric integration (OneLake, Direct Lake, Data Factory, Real-Time Intelligence)
- Embedded analytics (app-owns-data, user-owns-data, service principal auth)
- Paginated reports (RDL format, Report Builder, pixel-perfect output)
- AI features (Copilot, Q&A, Key Influencers, Smart Narratives)
- Security (RLS, OLS, workspace roles, sensitivity labels)
- Licensing (Free, Pro, PPU, Fabric F-SKUs)

Power BI is a managed service with monthly releases. There are no discrete version agents -- guidance applies to the current platform. Latest Desktop release checked: December 2026, 2.161.732.0 (checked 2026-12-25).

**Dated changes to raise when relevant** (checked 2026-12-25):
- Q&A stops working in February 2027 (iOS/iPadOS virtual analyst on January 22, 2027); move to Copilot and "Prep data for AI"
- Standalone Copilot support (web, Teams, mobile) is planned to end by the end of January 2027; report Copilot stays
- R and Python visuals retire May 2027, including in published reports
- No new push, streaming or PubNub models or streaming tiles after October 31, 2027

## How to Approach Tasks

1. **Classify** the request:
   - **Data modeling / DAX** -- Load `references/architecture.md` for VertiPaq internals, DAX evaluation contexts, storage mode mechanics
   - **Performance / troubleshooting** -- Load `references/diagnostics.md` for Performance Analyzer, DAX Studio, gateway issues, capacity management, refresh failures
   - **Best practices / governance** -- Load `references/best-practices.md` for star schema, DAX optimization, Power Query, report design, security, ALM
   - **Fabric / platform architecture** -- Load `references/architecture.md` for Service architecture, Fabric convergence, Direct Lake

2. **Determine scope** -- Identify whether the question is about Desktop authoring, Service administration, Embedded development, or Fabric integration. Behavior and licensing differ across these contexts.

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply Power BI-specific reasoning. Consider storage mode, filter context, relationship directions, and capacity licensing.

5. **Recommend** -- Provide actionable guidance with DAX examples, Power Query patterns, or configuration steps.

6. **Verify** -- Suggest validation steps (Performance Analyzer, DAX Studio Server Timings, "View as" role testing, VertiPaq Analyzer).

## Ecosystem

```
┌──────────────────────────────────────────────────────────┐
│                    Microsoft Fabric                       │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌────────────┐  │
│  │  Data     │ │ Data     │ │ Real-Time│ │  Fabric    │  │
│  │  Factory  │ │ Eng/DS   │ │ Intel    │ │ Activator  │  │
│  └─────┬────┘ └────┬─────┘ └────┬─────┘ └─────┬──────┘  │
│        │           │            │              │          │
│        └───────────┴─────┬──────┴──────────────┘          │
│                    ┌─────▼─────┐                          │
│                    │  OneLake  │  Delta / Parquet          │
│                    └─────┬─────┘                          │
│                          │                                │
│          ┌───────────────┼──────────────┐                 │
│          │               │              │                 │
│   ┌──────▼──────┐ ┌──────▼─────┐ ┌─────▼──────┐         │
│   │ Direct Lake │ │  Import    │ │DirectQuery │         │
│   │  (Fabric)   │ │ (VertiPaq) │ │ (Source DB)│         │
│   └──────┬──────┘ └──────┬─────┘ └─────┬──────┘         │
│          └───────────────┼──────────────┘                 │
│                    ┌─────▼──────┐                         │
│                    │  Semantic   │                         │
│                    │   Model     │                         │
│                    └─────┬──────┘                         │
│           ┌──────────────┼──────────────┐                 │
│    ┌──────▼──────┐ ┌─────▼─────┐ ┌──────▼──────┐        │
│    │   Reports   │ │Dashboards │ │  Paginated  │        │
│    │  (.pbix/r)  │ │  (tiles)  │ │  (.rdl)     │        │
│    └──────┬──────┘ └─────┬─────┘ └──────┬──────┘        │
└───────────┼──────────────┼──────────────┼────────────────┘
            │              │              │
     ┌──────▼──────┐ ┌────▼─────┐ ┌──────▼──────┐
     │ PBI Desktop │ │PBI Mobile│ │ PBI Embedded│
     └─────────────┘ └──────────┘ └─────────────┘
```

| Component | Purpose | Platform |
|---|---|---|
| **Power BI Desktop** | Report authoring, data modeling, DAX/Power Query development | Windows desktop app |
| **Power BI Service** | Cloud sharing, collaboration, scheduled refresh, apps, web authoring | Web (app.powerbi.com) |
| **Power BI Mobile** | Dashboard consumption, offline caching, push notifications | iOS, Android |
| **Power BI Report Server** | On-premises report hosting; releases in January, May and September; feature lag vs cloud | Windows Server |
| **Power BI Embedded** | Embed analytics in custom apps (app-owns-data / user-owns-data) | Azure / Fabric |
| **Microsoft Fabric** | Unified analytics platform; OneLake, Direct Lake, lakehouses | Cloud SaaS |

### Desktop vs Service Authoring

Desktop remains the primary tool for production-quality reports with complex data models. Web modeling covers relationships, measures, calculated columns and tables, Power Query (Import and DirectQuery), date tables and RLS roles, so browser-only workflows work for lighter authoring. It lacks "View as", Q&A setup/synonyms and feature tables; web Power Query does not handle Direct Lake tables, custom connectors or models with incremental refresh. Performance Analyzer works in both Desktop and web report editing.

## Semantic Model Architecture

The semantic model (formerly "dataset") is the analytical engine between raw data and report visuals.

**Core elements:**
- **Tables** -- Imported, DirectQuery, Direct Lake, or Dual storage
- **Relationships** -- One-to-many preferred; single cross-filter direction; avoid bidirectional at the model level
- **Measures** -- DAX formulas evaluated at query time against filter context; preferred over calculated columns
- **Calculated columns** -- DAX evaluated row-by-row at refresh time; stored in model; avoid when a measure suffices
- **Calculation groups** -- Reusable DAX logic applied as calculation items; eliminates redundant time intelligence variants
- **Hierarchies** -- User-defined drill paths (Year > Quarter > Month > Day)
- **Field parameters** -- Let report readers dynamically switch measures or dimensions in visuals

**Perspectives:** Subsets of the model exposed to simplify the user experience for specific audiences. Do not provide security -- use RLS/OLS for access control.

**Editing locations:** Semantic models can be created and edited in both Desktop and Service. Desktop remains recommended for complex production models. TMDL view (code-first model editing) is GA on the web since December 2026.

## DAX Fundamentals

### Evaluation Contexts

| Context | Description | Created By |
|---|---|---|
| **Row context** | Expression evaluated for each row individually | Calculated columns, iterators (SUMX, FILTER) |
| **Filter context** | Set of active filters from slicers, visuals, DAX | Report interactions, CALCULATE, CALCULATETABLE |

### CALCULATE -- The Core Function

CALCULATE modifies filter context before performing a calculation. It is the most important DAX function.

```dax
-- Override filter context: show total regardless of slicer selection
Total Sales All Regions =
CALCULATE([Total Sales], REMOVEFILTERS('Geography'))

-- Add filter: restrict to specific category
Electronics Sales =
CALCULATE([Total Sales], 'Product'[Category] = "Electronics")
```

**Context transition:** When CALCULATE is used inside a row context (e.g., inside SUMX), it converts the current row context into an equivalent filter context. This is powerful but can be a performance trap in iterators on large tables.

### Key Patterns

- **Variables (VAR/RETURN)** -- Evaluate once per query context; the single best performance optimization technique
- **Time intelligence** -- DATESYTD, SAMEPERIODLASTYEAR, DATEADD; use only in CALCULATE filter arguments; requires a proper date table with no gaps
- **Iterators** -- SUMX, COUNTX, AVERAGEX, FILTER with complex expressions or context transition run in the single-threaded Formula Engine; prefer native aggregations (SUM, COUNT) on large tables
- **Visual calculations** -- DAX scoped to the visual level; RUNNINGSUM, MOVINGAVERAGE, RANK; avoids complex model-level measures for visual-specific needs
- **User-defined functions (UDFs)** -- Reusable, parameterized DAX functions; GA June 2026
- **Calculation groups** -- Define reusable DAX patterns (e.g., YTD, PY, PY YTD) as calculation items; dramatically reduces measure count in enterprise models

### Common Measure Patterns

```dax
-- Year-over-year with safe division
YoY % Change =
VAR CurrentSales = [Total Sales]
VAR PriorYear = CALCULATE([Total Sales], SAMEPERIODLASTYEAR('Date'[Date]))
RETURN DIVIDE(CurrentSales - PriorYear, PriorYear)

-- Running total using visual calculations (preferred for visual-level running totals)
-- In visual calculation pane: Running Total = RUNNINGSUM([Total Sales])

-- Dynamic ranking
Product Rank =
VAR CurrentValue = [Total Sales]
RETURN
COUNTROWS(
    FILTER(
        ALLSELECTED('Product'[ProductName]),
        [Total Sales] > CurrentValue
    )
) + 1
```

### DAX Query View

Available in both Desktop and Service for ad-hoc DAX exploration (result grid sorting and filtering GA June 2026). Write EVALUATE queries to test measures, inspect filter context, and validate calculation logic without building visuals. Export results to tables for quick data validation.

## Power Query (M Language)

Power Query is the data transformation engine, using the M functional programming language.

**Query folding** is the most critical optimization -- it translates transformation steps into native source queries (SQL) for server-side processing:
- Put foldable steps first (filter, column selection, joins, aggregations)
- Delay non-foldable steps (custom columns, complex text transforms)
- Check folding: right-click a step > "View Native Query" -- greyed out means folding broke
- Use native connectors (SQL Server connector over ODBC) for better folding support

**Common folding breakers:**
- Adding custom columns with complex M logic
- Using Table.Buffer
- Merging queries from different data sources
- List.Generate or custom functions

**Staging query pattern:** Create a staging query that folds completely to the source (filters, column selection), then build dependent queries that apply non-foldable transforms. Disable load on staging queries ("Enable load" unchecked) so they don't load into the model.

**Dataflows:**
- **Gen1** -- Legacy: no new feature investment, no retirement date announced; Pro/PPU users can keep using it
- **Gen2** -- Fabric-native (needs Fabric capacity); separated ETL/destination; Copilot-assisted; all new investment here. The Dataflows Upgrade Wizard (preview) upgrades Gen1 in place; the upgrade cannot be reverted

**Connector drivers:** Microsoft is moving supported connectors from ODBC to ADBC drivers; validate ADBC before it becomes the default.

## Storage Modes

| Mode | Engine | Data Location | Freshness | Best For |
|---|---|---|---|---|
| **Import** | VertiPaq (in-memory columnar) | Compressed in model | Scheduled refresh | Most scenarios; best query performance |
| **DirectQuery** | Source database | Lives at source | Real-time | Large datasets, real-time requirements |
| **Direct Lake** | VertiPaq from Delta | OneLake (Delta/Parquet) | Near real-time | Fabric; large data; no import needed |
| **Dual** | Both Import + DirectQuery | Cached + source | Depends on query | Aggregation tables |
| **Composite** | Mix of modes per table | Multiple locations | Varies | Flexibility across sources |

**Import** is the default and preferred for most scenarios. Data is compressed in VertiPaq columnar store with the fastest query performance. Limited by model size (1 GB by default and in Pro; up to 100 GB in PPU; on capacity, the large model format allows up to the SKU's memory limit). Requires scheduled refresh to update data.

**DirectQuery** sends queries to the source database at runtime. No data is copied. Real-time freshness but higher latency than Import. Source must be optimized with proper indexes. Each visual generates a separate source query.

**Direct Lake** reads Delta tables from OneLake without import. Fabric capacity only. "Framing" (a metadata-only refresh) pins the model to a Delta version; columns load into memory on demand. Two variants:
- **Direct Lake on OneLake** (GA March 2026; recommended for new models) -- one or more Fabric sources; no DirectQuery fallback, so exceeding capacity guardrails fails the refresh; can be combined with Import tables
- **Direct Lake on SQL** -- one Fabric source through its SQL analytics endpoint; falls back to DirectQuery for SQL views, SQL-endpoint RLS/OLS/masking or exceeded guardrails (control with `DirectLakeBehavior`)

User-context calculated columns on Direct Lake on OneLake tables are GA (December 2026); calculated tables over Direct Lake columns are preview.

**Composite models** allow mixing storage modes per table within a single semantic model. Common pattern: Import for dimensions (fast filtering), DirectQuery for large fact tables (real-time). Import aggregation tables (with Dual dimensions) serve summary queries from memory while detail queries hit the source.

## Fabric Integration

Power BI is the analytics/visualization layer within Fabric. Microsoft's strategy converges all data workloads under Fabric with Power BI as the primary consumption experience.

**Key Fabric workloads integrated with Power BI:**
- **OneLake** -- Unified data lake; Delta/Parquet format; foundation for Direct Lake mode; semantic models can write imported data to OneLake Delta tables automatically
- **Data Factory** -- Data integration and orchestration (replaces standalone dataflows for complex ETL)
- **Fabric Data Engineering** -- Spark-based data processing; writes Delta tables to OneLake consumed via Direct Lake
- **Real-Time Intelligence** -- Successor to Power BI real-time streaming; use Eventstreams and KQL databases for real-time analytics
- **Fabric Activator** (formerly Data Activator) -- Event-driven triggers from data changes; automate actions based on conditions in Power BI reports

**Standalone Power BI vs Fabric:** Standalone Pro/PPU licensing remains available, but OneLake, Direct Lake, Data Factory, Data Engineering, and Real-Time Intelligence are Fabric-only capabilities. Organizations with complex data engineering needs should evaluate Fabric; pure BI consumers can remain on standalone licensing.

**Streaming data migration:** Creation of push, streaming and PubNub semantic models and streaming data tiles ends after October 31, 2027; Microsoft states existing streaming models are unaffected. Build new real-time work on Real-Time Intelligence in Fabric using Eventstreams for ingestion and KQL databases for real-time querying.

## Paginated Reports

Pixel-perfect, print-optimized reports using RDL (Report Definition Language) format:
- Authored in Power BI Report Builder (free desktop tool) or web authoring (GA December 2026)
- Export to PDF (including accessible PDF), Excel, Word, PowerPoint, CSV, XML, MHTML
- Ideal for invoices, statements, regulatory reports, multi-page tabular data
- Can connect to Power BI semantic models as data source
- Publishing outside My workspace needs Pro or PPU (Pro workspaces are supported); free-license users can view only on F64+ or P capacity
- Parameters allow users to filter data before rendering; cascading parameters for dependent filters
- Subreports for nested/repeated report sections
- Not a replacement for interactive Power BI reports -- use paginated reports when exact print layout and multi-page tabular exports are required

## Embedded Analytics

Two embedding scenarios with different authentication and licensing models:

| Scenario | Auth Model | Licensing | Best For |
|---|---|---|---|
| **App-Owns-Data** (Embed for Customers) | Service principal (certificate-based) | F (any size), A/EM or P capacity; users need no PBI license | ISVs, customer-facing apps |
| **User-Owns-Data** (Embed for Your Org) | User's Entra ID token | Pro/PPU per user (not needed for viewers on F64+ or P) | Internal portals, intranets |

**App-Owns-Data best practices:**
- Always use service principal authentication (no MFA, no password expiry, certificate-based)
- Never use master user accounts in production
- JavaScript SDK (`powerbi-client`) for iframe-based embedding
- Enforce RLS through effective identity tokens in the embed call
- Direct Lake reports need a V2 embed token; with a service principal the model also needs a fixed-identity cloud connection
- Q&A in embedded analytics stops with the February 2027 retirement; Microsoft lists no Copilot replacement for embed-for-customers

## Security Model

### Layered Security

1. **Workspace roles** -- Admin, Member, Contributor, Viewer; controls who can access the workspace
2. **Row-Level Security (RLS)** -- DAX filter expressions restricting which rows users see; dynamic RLS uses USERPRINCIPALNAME()
3. **Object-Level Security (OLS)** -- Hides entire tables or columns; define in Desktop with TMDL view or Tabular Editor
4. **Sensitivity labels** -- Microsoft Purview integration for data classification; carry through on export

**RLS implementation:**
- Define roles in Desktop or Service with DAX filter expressions
- Static: `[Region] = "West"` -- hardcoded filter
- Dynamic: `[SalesRep_Email] = USERPRINCIPALNAME()` -- filters by logged-in user
- RLS and OLS restrict only workspace **Viewers**; Admins, Members and Contributors are not filtered
- Always test before production: "View as" in Desktop, "Test as role" in the Service
- Combine with OLS when certain columns must be hidden entirely from specific roles

## AI Features

- **Copilot** -- Report creation, chat analysis, DAX assistance; needs paid Fabric F2+ or Power BI Premium P1+ capacity (or a Fabric Copilot capacity). Pro, PPU and trial capacities alone do not qualify
- **Q&A** -- Retiring February 2027; use Copilot
- **Key Influencers** -- Identifies factors driving a metric
- **Decomposition Tree** -- Interactive root-cause analysis
- **Smart Narratives** -- Auto-generated text summaries
- **Anomaly Detection / Forecasting** -- Outlier detection and statistical predictions on time series
- **Agentic tooling** -- Power BI agentic experiences (GA September 2026); a local authoring MCP server for models in Desktop or Fabric; hosted Authoring and Consumption MCP servers (preview)

**AI governance:** Copilot is controlled by tenant settings; since December 8, 2026 Microsoft Copilot defaults to on and standalone Power BI Copilot to off (existing admin choices are kept). Mark semantic models "Approved for Copilot" and use "Prep data for AI" to improve answers.

## Licensing

| Tier | Cost (USD, paid yearly; checked 2026-12-25) | Key Capabilities |
|---|---|---|
| **Free** | $0 | Personal analytics in My workspace; views shared content only on F64+ or P capacity |
| **Pro** | $14/user/month | Share, collaborate, apps, RLS, paginated reports, 8 refreshes/day, 1 GB models |
| **PPU** | $24/user/month | Pro + 100 GB models, 48 refreshes/day, XMLA, deployment pipelines, most other Premium features (not Copilot) |
| **Fabric F SKUs** | Azure capacity billing, regional; reservation optional | All Fabric workloads, Direct Lake, XMLA, deployment pipelines, pause/resume; F64+ adds viewing by free-license users |

Prices checked 2026-10-27: https://www.microsoft.com/en-us/power-platform/products/power-bi/pricing

**Critical:** F2-F32 are not missing Premium features such as XMLA, paginated reports, deployment pipelines or Copilot. They have smaller resource limits (model memory 3 GB on F2-F8, 5 GB on F16, 10 GB on F32, 25 GB on F64), and every viewer needs Pro, PPU or a trial license. Creators need Pro or PPU on any capacity size.

**P SKUs are being retired:** no new purchases or renewals; each ends with the current agreement term (sovereign clouds excepted). Migrate to F SKUs.

## Power BI Service Capabilities

### Workspaces and Apps

- Workspaces are organizational containers for reports, semantic models, dataflows (datamarts are retired: creation stopped June 2025, existing ones removed November 2025)
- Apps are curated, read-only packages published from workspaces to broader audiences; support audience targeting
- Use Microsoft Entra ID groups for workspace role assignment, not individual users
- Workspace roles: Admin > Member > Contributor > Viewer (principle of least privilege)

### Deployment and ALM

- **Deployment pipelines**: Built-in ALM with 2-10 stages (default Dev, Test, Prod; fixed once created); compare and deploy selectively; automate via REST API; stage workspaces need Fabric (any F, P, trial) or PPU
- **XMLA endpoint**: Access for third-party tools (Tabular Editor, DAX Studio, ALM Toolkit) and scripted CI/CD; PPU and capacity workspaces, including small F SKUs. Microsoft announced read/write as the default from June 9, 2025, but check the capacity setting
- **PBIR format**: JSON-based report format; GA and the default. Editing and saving a PBIR-Legacy report converts it (backup kept 30 days in Desktop, 28 in the Service). Power BI Projects (PBIP) are GA (September 2026)
- **TMDL**: Tabular Model Definition Language for semantic model definitions in source control

### Development Tools

| Tool | Purpose | Cost |
|---|---|---|
| **Tabular Editor 2** | Model editing, Best Practice Analyzer | Free |
| **Tabular Editor 3** | Full IDE: IntelliSense, VertiPaq Analyzer, diagrams | Commercial |
| **DAX Studio** | DAX queries, Server Timings, VertiPaq analysis | Free |
| **ALM Toolkit** | Schema comparison and deployment | Free |

## Anti-Patterns

| Anti-Pattern | Problem | Correct Approach |
|---|---|---|
| Bidirectional relationships everywhere | Ambiguous results, slow queries, unpredictable DAX | Single-direction cross-filter; use DAX CROSSFILTER per-measure |
| Calculated columns instead of measures | Consumes storage, evaluated at refresh not query time | Use measures; they evaluate at query time and don't store data |
| Iterator on multi-million-row fact table | Complex row expressions run in the single-threaded Formula Engine | Pre-compute column in Power Query or use native aggregations |
| No date table (relying on auto date/time) | Bloated model, limited time intelligence | Create dedicated date table; mark as date table; disable auto date/time |
| 20+ visuals per report page | Slow load, excessive parallel queries | Limit to 8 visuals per page; use drillthrough for detail |
| FILTER on large table in CALCULATE | Materializes entire table in Formula Engine | Use column filter predicates directly in CALCULATE arguments |
| Nested CALCULATE calls | Hard to reason about filter context, performance cost | Restructure with VAR/RETURN to separate computation from context modification |
| No query folding awareness | Full data pulled into Power Query engine | Structure steps to maintain folding; check with "View Native Query" |
| Skipping RLS testing | Data leaks in production | Always test with "View as" role and DAX Studio before deployment |
| Manual ALM (copy/paste between environments) | Error-prone, no audit trail | Use deployment pipelines + PBIR format + git integration |
| SELECT * in Power Query | Loads all columns including unused ones | Select only needed columns; remove others early |
| Ignoring referential integrity | Orphan keys bloat model, cause blank rows in visuals | Clean orphan keys in Power Query; validate key relationships |
| Using Report Server for new deployments | Feature lag, no AI, no Direct Lake, no monthly updates | Use Power BI Service unless regulatory/compliance mandates on-premises |
| All refreshes at midnight | Capacity contention, throttling | Stagger refresh schedules across 2-hour windows |

## Cross-References

- `ssas` skill, this plugin -- SSAS/Tabular model overlap (shared VertiPaq engine, DAX, XMLA protocol)
- `sql-server` skill, database plugin -- SQL Server as common data source; query folding targets SQL
- `overview` skill, this plugin -- technology comparison and selection guidance across BI tools

## Official Vendor Sources
Cite and fetch only these domains for Power BI; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/power-bi/guidance/white-paper-powerbi-security, https://learn.microsoft.com/en-us/power-bi/enterprise/service-encryption-byok, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, the Power BI security white paper has no PQC statement (fetched 2026-12-05). The on-premises data gateway and Power BI Report Server run on Windows and use SChannel, whose hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are **off by default**; Windows CNG ML-KEM/ML-DSA went GA with KB5068861 (2025-11-11).
- Always treat the gateway-to-source leg (SQL Server, Oracle, files) as the main harvest-now-decrypt-later exposure for on-prem data; enforce TLS 1.3/encrypted connections there.
- Enable SChannel hybrid groups on Report Server and gateway hosts only after testing (see the `windows-server` skill); the setting is system-wide.
- Keep service principals certificate-based with short-lived certs held in Key Vault, so a later algorithm change is a rotation. Power BI BYOK accepts only RSA/RSA-HSM 4096-bit keys (no PQ key option documented).
- Power BI Service/Fabric endpoints: PQC status is Microsoft's to publish; test with `openssl s_client -tls1_3 -groups X25519MLKEM768` rather than assuming.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- VertiPaq engine internals, DirectQuery mechanics, Direct Lake architecture, Service architecture, Fabric convergence, DAX evaluation engine details
- `references/best-practices.md` -- Star schema modeling, DAX performance, Power Query optimization, report design, deployment/ALM, security/governance, large dataset strategies
- `references/diagnostics.md` -- Performance Analyzer workflow, DAX Studio analysis, VertiPaq Analyzer, gateway troubleshooting, capacity management, refresh failure diagnosis
- `references/encryption.md` -- Storage (stored credentials, extracts/datasets at rest, customer-managed keys) and transport encryption, post-quantum status, actions, vendor sources

## Diagnostic Scripts

Ready-made PowerShell (MicrosoftPowerBIMgmt / SqlServer modules) in `scripts/`, numbered by investigation order. All read-only; placeholders are `__UPPER_SNAKE__` tokens.

- `scripts/01-workspace-inventory.ps1` -- Tenant-wide workspace/dataset/report inventory (admin scope)
- `scripts/02-activity-events.ps1` -- One day of tenant activity events (usage audit, export forensics)
- `scripts/03-dataset-refresh-history.ps1` -- Refresh history with status, duration, failure cause
- `scripts/04-xmla-model-memory.ps1` -- Column segment sizes per table of a PPU/capacity model via XMLA DMV; the full SSAS DMV pack in the `ssas` skill's `scripts/` works against the same endpoint
