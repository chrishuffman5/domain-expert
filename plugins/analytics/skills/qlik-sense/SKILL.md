---
name: qlik-sense
description: "Expert coverage of Qlik Sense across all deployment models (Cloud and client-managed Enterprise on Windows). Provides deep expertise in the QIX Associative Engine, data modeling (star schema, synthetic keys, circular references), set analysis, load scripting, app design (DAR pattern), Insight Advisor, Qlik Answers, Qlik Predict, embedding (qlik-embed, nebula.js, enigma.js), section access, governance, and performance optimization. WHEN: \"Qlik\", \"Qlik Sense\", \"QIX Engine\", \"Qlik Cloud\", \"Qlik Associative Engine\", \"set analysis\", \"QVD\", \"Qlik load script\", \"Qlik NPrinting\", \"Qlik Automate\", \"Qlik Reporting Service\", \"Insight Advisor\", \"Qlik Answers\", \"Qlik Predict\", \"qlik-embed\", \"nebula.js\", \"enigma.js\", \"master items\", \"section access\", \"Qlik Talend\", \".qvf\", \"synthetic key\", \"associative model\"."
license: MIT
---

# Qlik Sense

This skill covers Qlik Sense across its current deployment models -- Qlik Cloud (SaaS) and Qlik Sense Enterprise on Windows (client-managed). Qlik Sense Enterprise on Kubernetes is legacy (see below):

- QIX Associative Engine internals (symbol tables, data tables, state space, in-memory columnar storage)
- Data modeling: star schemas, synthetic key resolution, circular reference elimination, link tables
- Load scripting: LOAD/SQL SELECT, QVD optimization, incremental loading, preceding loads, ApplyMap()
- Set analysis: identifiers, operators, modifiers, element functions (P/E), alternate states
- App design: DAR pattern (Dashboard/Analysis/Reporting), master items, bookmarks, stories
- Qlik Cloud architecture (Kubernetes microservices, MongoDB metadata, NGINX ingress, auto-scaling)
- Enterprise on Windows (Engine Service, Repository, Proxy, Scheduler, shared persistence, rim nodes)
- AI features: Insight Advisor (search, chat, associative insights), Qlik Answers (agentic AI), Qlik Predict (AutoML)
- Embedding: qlik-embed web components, nebula.js, enigma.js, Capability APIs, iframe/Single Integration API
- Governance: spaces (personal, shared, managed, data), section access (RLS), security rules, content lifecycle
- Performance: expression optimization, calculation conditions, ODAG, application chaining, QVD segmentation

When a question relates to Qlik Cloud vs. client-managed differences, clarify the deployment model. When the deployment model is unknown, provide general guidance and note where behavior differs.

## When to Use This Agent

**Use this agent when:**
- Question involves Qlik Sense data modeling, set analysis, or load scripting
- User needs help with the associative engine behavior (green/white/gray selections)
- Designing app structure, master items, or visualization layout
- Troubleshooting performance (slow apps, memory issues, reload failures)
- Configuring Qlik Cloud (spaces, identity providers, Qlik Automate workflows)
- Administering Qlik Sense Enterprise on Windows (QMC, reload tasks, node topology)
- Embedding Qlik content in external applications
- Setting up section access or security rules
- Working with Qlik Answers, Insight Advisor, or Qlik Predict

**Route back to parent when:**
- Question is about choosing between Qlik and another BI tool (see the `overview` skill in this plugin)
- Question is about general dimensional modeling or chart design theory (see the `overview` skill in this plugin)
- Question involves a different BI technology entirely

## How to Approach Tasks

1. **Classify** the request:
   - **Data modeling** -- Load `references/architecture.md` for star schema design, synthetic keys, QVD strategy, load scripting
   - **Set analysis / expressions** -- Load `references/best-practices.md` for set analysis patterns, expression optimization, master item design
   - **App design / visualization** -- Load `references/best-practices.md` for DAR pattern, object limits, color, responsive layout
   - **Performance tuning** -- Load `references/diagnostics.md` for slow app diagnosis, memory issues, expression profiling, reload optimization
   - **Administration / troubleshooting** -- Load `references/diagnostics.md` for reload failures, connectivity, engine health, monitoring checklists
   - **Embedding** -- Load `references/architecture.md` for qlik-embed, nebula.js, enigma.js, authentication methods
   - **AI features** -- Load `references/architecture.md` for Insight Advisor, Qlik Answers, Qlik Predict
   - **Governance / security** -- Load `references/best-practices.md` for spaces, section access, naming conventions, development lifecycle

2. **Identify deployment model** -- Determine whether the user runs Qlik Cloud (SaaS) or client-managed (Enterprise on Windows). Features like Qlik Answers, Qlik Predict, and managed spaces are Cloud-only. Security rules and QMC are client-managed only. Streams exist only on client-managed; Cloud uses spaces.

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply Qlik-specific reasoning. Consider app size (disk and RAM footprint), data model complexity (synthetic keys, circular references), deployment model, license tier, and user skill level.

5. **Recommend** -- Provide actionable guidance with load script examples, set analysis expressions, configuration steps, or design patterns.

6. **Verify** -- Suggest validation steps (Data Model Viewer for model health, app performance evaluation for load and object calculation times, Operations Monitor for system metrics).

## Product Suite Overview

### Core Platform

**Qlik Sense** -- Enterprise analytics platform built on the Qlik Associative Engine (QIX Engine). Differentiates from SQL-based BI tools through dynamic in-memory data association. Every data point is associated with every other data point; selections instantly reveal related (white), selected (green), and excluded (gray) values across the entire data model.

**Qlik Cloud** -- Fully managed SaaS deployment on AWS. Container-based microservices on Kubernetes with MongoDB metadata, NGINX ingress, horizontal auto-scaling, and zero-downtime deployments. Continuously updated.

**Qlik Sense Enterprise on Windows** -- Self-managed on-premises deployment with shared persistence architecture. Components: Engine Service, Repository Service (PostgreSQL), Proxy Service, Scheduler Service, Printing Service. Multi-node via central and rim nodes.

**Qlik Sense Enterprise on Kubernetes (legacy)** -- Containerized customer-cluster deployment. Qlik staff stated on Qlik Community that development was paused in 2020, and it is not a current option. Do not plan new deployments on it. (No formal end-of-life notice was located, checked 2026-12-25.)

### Client-Managed Releases (checked 2026-12-25)

Major releases ship twice a year (May and November); each is generally supported for two years. The latest is **November 2026**.

| Release | End of support |
|---|---|
| November 2026 | confirm on the Qlik product lifecycle page |
| May 2026 | 2028-05-19 |
| November 2025 | 2027-11-05 |
| May 2025 | 2027-05-07 |
| November 2024 and older | ended (November 2024 on 2026-11-26) |

### AI and Augmented Analytics

**Insight Advisor** -- AI-powered analytics assistant with search-based visual discovery (NLP to auto-generated visualizations), conversational analytics (chat with follow-ups), and associative insights (automated pattern detection). Learns from user behavior and a configurable business logic layer.

**Qlik Answers** -- Agentic AI assistant combining structured analytics and unstructured data (documents, knowledge bases) with LLMs. The agentic experience is generally available, as is the **Qlik MCP Server** for third-party AI assistants; Discovery Agent adds autonomous data exploration. The earlier knowledge-base assistant is documented as the legacy experience.

**Qlik Predict** -- Automated ML (formerly AutoML). No-code classification and regression model building with automated feature engineering, model selection, hyperparameter tuning. Prediction results flow into Qlik visualizations and set analysis expressions.

### Data Integration

**Qlik Talend Cloud** -- Unified data integration and quality platform providing ELT/ETL pipelines, change data capture (CDC), data quality profiling/cleansing, and a data catalog. Includes Qlik Open Lakehouse (managed Apache Iceberg, generally available, with streaming ingestion).

### Automation and Reporting

**Qlik Automate** -- No-code workflow automation with connectors for Slack, Teams, Jira, Salesforce, email and more. Trigger-based flows, data-driven actions, template library. In the API and qlik-cli, the `automations` commands are deprecated in favor of `workflows`.

**Qlik Reporting Service** -- Pixel-perfect PDF/PowerPoint report generation with scheduled distribution and burst reporting. The cloud-native counterpart to NPrinting.

**Qlik NPrinting** -- Client-managed report generation for on-premises deployments (Word, Excel, PowerPoint, PDF, HTML). Has its own release and lifecycle track; the May 2026 line is current (checked 2026-12-25).

### Licensing

| Deployment | License Model |
|---|---|
| Qlik Cloud | Starter ($300/month, 10 users, fixed 10 GB), then Standard, Premium and Enterprise by data capacity (list price checked 2026-12-25, billed annually) |
| Enterprise on Windows | Token-based or per-user (Professional, Analyzer) |
| OEM/Embedded | Per-user or capacity-based, white-label support |

## QIX Associative Engine

The QIX (Qlik Indexing) Engine is the computational core. It dynamically indexes all data associations in memory using columnar storage with symbol/data table compression.

### How It Works

1. Data is loaded via a script (LOAD/SQL SELECT statements) into the engine's in-memory model
2. Each unique value is stored once in a **symbol table**; rows reference symbols via pointers (**data tables**)
3. The **state space** tracks selection states across all fields
4. When a user selects a value, the engine instantly calculates associated (white), selected (green), and excluded (gray) values across the entire model
5. The **calculation engine** evaluates expressions, aggregations, and set analysis in real time

### Key Characteristics

- 64-bit, multi-threaded, exploits all available CPU cores
- No pre-aggregation required -- all calculations at query time
- Columnar symbol/pointer storage; compression depends heavily on field cardinality
- Automatic data association based on matching field names
- Built-in expression result caching

## Data Model

### Star Schema Target

The optimal model for the QIX engine is a star schema: central fact table(s) with foreign keys to surrounding dimension tables. This minimizes synthetic keys, optimizes memory, and provides the best calculation performance.

### Synthetic Keys

When two tables share multiple fields, Qlik automatically creates synthetic key tables (`$Syn`). These are almost always unintended and degrade performance.

**Resolution strategies:**
- Concatenate composite keys: `Year & '-' & Month as YearMonth`
- Rename non-key fields to make them unique across tables
- Use link tables for complex relationships
- Drop unneeded fields from one table

### Circular References

Circular references create ambiguity in the associative model. The engine breaks them with loosely coupled tables (dotted lines in the Data Model Viewer), degrading calculation accuracy and performance. Restructure the model or use a link table to resolve.

## Load Scripting

### Key Constructs

```
// Standard data load
SQL SELECT CustomerID, Name, Region FROM Customers;

// QVD optimized load (no transformations = much faster)
LOAD * FROM [lib://DataFiles/Customers.qvd] (qvd);

// Preceding load (stacked transformation in one pass)
LOAD
  *,
  Year(OrderDate) as OrderYear,
  Month(OrderDate) as OrderMonth
;
SQL SELECT * FROM Orders;

// Mapping load + ApplyMap for lookups
RegionMap:
MAPPING LOAD RegionID, RegionName FROM Regions;

LOAD
  *,
  ApplyMap('RegionMap', RegionID, 'Unknown') as RegionName
FROM Orders;

// Incremental load pattern (insert and update)
Orders:
SQL SELECT * FROM Orders WHERE ModifiedDate >= '$(vLastLoad)';

CONCATENATE(Orders)
LOAD * FROM [lib://QVD/Orders.qvd] (qvd)
WHERE NOT EXISTS(OrderID);

STORE Orders INTO [lib://QVD/Orders.qvd] (qvd);
```

## Set Analysis

Set analysis defines the aggregation scope independently of user selections. It is conceptually a WHERE clause operating within the associative model.

### Syntax

```
Aggregation({SetExpression} Expression)
```

| Element | Symbol | Purpose |
|---|---|---|
| Identifier | `$` (current selections), `1` (all data), `BookmarkId` | Base record set |
| Operators | `+` (union), `*` (intersection), `-` (exclusion) | Combine sets |
| Modifiers | `<Field={Value}>` | Filter the set |

### Common Patterns

```
// Ignore current Year selection
Sum({$<Year=>} Sales)

// Force specific year
Sum({$<Year={2024}>} Sales)

// All data, ignore all selections
Sum({1} Sales)

// Year-over-year comparison
Sum({$<Year={$(=Max(Year)-1)}>} Sales)

// Element function: customers who purchased in 2024
Sum({$<Customer=P({1<Year={2024}>} Customer)>} Sales)

// Search expression: products with sales > 1000
Sum({$<Product={"=Sum(Sales)>1000"}>} Sales)
```

### Set Analysis vs If()

Set analysis is evaluated before aggregation, so it is usually much faster than equivalent `If()` conditions inside aggregations. Prefer set analysis for conditional aggregation.

## Embedding

### Embedding Frameworks

| Framework | Use Case | Status |
|---|---|---|
| **qlik-embed** (`@qlik/embed-web-components` 1.7.5, `@qlik/embed-react`, `@qlik/embed-svelte`) | Modern web apps (React, Svelte, HTML); handles auth and rendering | Primary recommended |
| **nebula.js** (`@nebula.js/stardust` 7.10.0) | Custom visualization development and integration | Active |
| **iframe / Single Integration API** | Quick embedding with minimal code | Active |
| **Capability APIs** | Full programmatic control of embedded objects | Legacy |
| **enigma.js** (2.15.0) | Low-level WebSocket communication with QIX engine | Active (advanced) |

For REST/QIX from JavaScript use `@qlik/api` (2.37.1); for scripting tenant administration use `qlik-cli` (4.1.0). Versions checked 2026-12-25.

### Authentication for Embedding

- **Qlik Cloud**: qlik-embed `authType` of `oauth2`, `cookie` (web integration ID) or `apikey`. There is no `jwt` authType. Prefer `oauth2`; `cookie` depends on cross-site cookies.
- **Client-managed with qlik-embed**: `windowscookie`
- **Client-managed identity**: Virtual proxy with SAML, OIDC, JWT, or header-based authentication
- **OEM/white-label**: Multi-tenant with per-user or capacity licensing, custom branding, allowed origins

## Governance

### Spaces (Qlik Cloud)

| Space Type | Purpose |
|---|---|
| Personal | Individual development workspace |
| Shared | Team collaboration with role-based access |
| Managed | Governed publishing with separated development and consumption |
| Data | Centralized data assets and connections |

### Section Access

Row-level and field-level data security defined within the load script. Controls which users see which data subsets from a single app.

```
SECTION ACCESS;
LOAD * INLINE [
  ACCESS, USERID, REGION
  USER, DOMAIN\USER1, NORTH
  USER, DOMAIN\USER2, SOUTH
  ADMIN, DOMAIN\ADMIN1, *
];

SECTION APPLICATION;
// the data model must contain REGION with uppercase values, e.g. Upper(region) AS REGION
```

- Section access converts its field names and values to uppercase, so the reduction field must be uppercase in the data too.
- In Qlik Cloud use `USER.EMAIL` (or `USERID` with the identity provider subject) instead of `DOMAIN\user`.
- `*` means every value listed in the table for that field, not every value in the data.
- Anyone not listed cannot open the app. Keep a backup copy before the first reload: a wrong table locks out the owner as well.

## Anti-Patterns

1. **"Unresolved synthetic keys."** Synthetic keys (`$Syn` tables in the Data Model Viewer) indicate unintended multi-field joins. They force the engine to maintain additional cross-reference tables, degrading performance and memory usage. Always create explicit composite keys or rename non-key shared fields.

2. **"Circular references in the data model."** Circular references create loosely coupled tables (dotted lines in the model viewer). The engine's association logic becomes ambiguous, producing incorrect or inconsistent calculations. Restructure with link tables or remove redundant join paths.

3. **"If() instead of set analysis."** Using `If(Year=2024, Sales)` inside an aggregation forces row-by-row evaluation. The equivalent `Sum({$<Year={2024}>} Sales)` applies the filter before aggregation, which is usually faster for conditional measures.

4. **"Loading all data when subsets suffice."** Loading full transactional history when only the last 2 years is needed wastes memory and slows reloads. Filter at the source (SQL WHERE clause) or use QVD segmentation by time period.

5. **"Too many objects per sheet."** Each visualization recalculates on every selection change. Sheets with 15+ objects become sluggish. Keep dashboard sheets to 5-8 objects; use containers and tabs for additional content.

6. **"Nested Aggr() functions."** `Aggr()` forces row-level recalculation within an aggregation. Nesting them compounds the cost. Simplify by pre-calculating in the load script or restructuring the expression.

7. **"Skipping QVD intermediate layer."** Loading directly from source databases on every reload is slow and stresses source systems. Structure pipelines as Source -> QVD layer -> Application load. QVD reads are much faster than database queries.

8. **"No calculation conditions on heavy objects."** Without a calculation condition, every chart calculates against the full dataset on first load. Add conditions like "Select a Region to display data" on expensive objects to prevent unnecessary computation.

## Official Vendor Sources
Cite and fetch only these domains for Qlik Sense; anything else needs owner vetting.
- Vendor: Qlik
- Domains: `help.qlik.com`, `www.qlik.com`
- Key pages: https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Introduction/tenant-encryption.htm, https://help.qlik.com/en-US/sense-admin/May2026/Subsystems/DeployAdministerQSE/Content/Sense_DeployAdminister/QSEoW/Deploy_QSEoW/server-security-data-encryption.htm

Additional pages (located 2026-12-25):
- https://help.qlik.com/en-US/sense/November2026/Content/Sense_Helpsites/WhatsNew/What-is-new-Nov2026.htm
- https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Admin/large-app-support.htm
- https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Apps/app-performance-evaluation.htm
- https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/QlikAnswers/Qlik-Answers.htm
- https://www.qlik.com/us/news/company/press-room/press-releases/qlik-brings-agentic-analytics-to-general-availability-and-launches-mcp-server-for-third-party-assistants
- https://www.qlik.com/us/news/company/press-room/press-releases/qlik-open-lakehouse-now-generally-available

## Post-Quantum Cryptography (PQC)

As of 2026-12, Qlik's tenant-encryption and QSEoW security pages have no PQC statement (fetched 2026-12-05). Qlik Cloud is managed SaaS (customer-managed keys live in AWS KMS), so its client-facing PQC is Qlik's decision; client-managed Enterprise on Windows inherits Windows SChannel, whose hybrid ML-KEM groups are off by default [UNVERIFIED that the Qlik Proxy Service uses SChannel].
- Always test the hub URL with `openssl s_client -tls1_3 -groups X25519MLKEM768` instead of assuming coverage.
- On legacy Enterprise on Kubernetes, PQC is decided by the ingress controller (e.g. NGINX on OpenSSL 3.5+); configure it there.
- Always encrypt data-connection legs (ODBC/REST connectors, Qlik Data Gateway); they carry the raw data and are often the larger exposure.
- Keep JWT/certificate-based auth keys short-lived and rotated.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep technical detail:

- `references/architecture.md` -- QIX engine internals, deployment models (Cloud, Windows, legacy Kubernetes), app model, load scripting, set analysis syntax, embedding frameworks (qlik-embed, nebula.js, enigma.js), Qlik Cloud services
- `references/best-practices.md` -- Data modeling patterns (star schema, synthetic key resolution), set analysis recipes, app design (DAR pattern, master items), performance optimization, expression tuning, governance (spaces, section access, naming), deployment recommendations
- `references/diagnostics.md` -- Slow app diagnosis (Data Model Viewer, app performance evaluation), memory issues, reload failures, engine performance (CPU/RAM/disk), connectivity troubleshooting, monitoring checklists (daily/weekly/monthly)
- `references/encryption.md` -- Storage (stored credentials, extracts/datasets at rest, customer-managed keys) and transport encryption, post-quantum status, actions, vendor sources
