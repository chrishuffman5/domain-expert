---
name: thoughtspot
description: "Expert coverage of ThoughtSpot across all deployment models (Cloud and Software). Provides deep expertise in search-based analytics, the search-token architecture, Spotter AI assistant, SpotIQ automated insights, Liveboards, Models (semantic layer), TML (ThoughtSpot Modeling Language), ThoughtSpot Everywhere (embedded analytics with Visual Embed SDK), REST API v2.0, Falcon in-memory engine, SpotCache, cloud data warehouse connectivity, row/column-level security, and performance optimization. WHEN: \"ThoughtSpot\", \"SpotIQ\", \"Spotter\", \"Liveboard\", \"ThoughtSpot Everywhere\", \"Visual Embed SDK\", \"TML\", \"ThoughtSpot Modeling Language\", \"search analytics\", \"ThoughtSpot search\", \"SpotCache\", \"Falcon engine\", \"ThoughtSpot embedding\", \"SpotterViz\", \"SpotterModel\", \"SpotterCode\", \"ThoughtSpot Cloud\", \"ThoughtSpot Models\", \"ThoughtSpot Worksheets\", \"Spotter Semantics\", \"ThoughtSpot MCP\", \"Analyst Studio\", \"ThoughtSpot Monitor\"."
license: MIT
---

# ThoughtSpot

This skill covers ThoughtSpot across all deployment models -- ThoughtSpot Cloud (SaaS) and ThoughtSpot Software (on-premises):

- Search-based analytics: natural language search, search-token architecture, analytical keywords
- Spotter AI assistant: conversational analytics, context-aware responses, visualization generation, Spotter 3, Research mode
- Spotter Agents: SpotterModel (semantic modeling), SpotterViz (dashboard generation), SpotterCode (IDE assistance)
- SpotIQ: automated insight detection (outlier, trend, cross-correlation, change analysis), algorithm tuning, insight feedback
- Liveboards: interactive dashboards, cross-filtering, drill-down, scheduling, SpotterViz generation
- Models: the semantic layer (Worksheets have been removed), dimensions, measures, relationships, join design
- TML (ThoughtSpot Modeling Language): YAML-based configuration-as-code, version control, CI/CD pipelines, FQN references
- ThoughtSpot Everywhere: Visual Embed SDK (LiveboardEmbed, SpotterEmbed, SearchEmbed, SearchBarEmbed, AppEmbed, DataAppEmbed), REST API v2.0, multi-tenancy (Orgs), custom actions
- Falcon in-memory engine (ThoughtSpot Software): columnar storage, column indexing, data materialization
- Caching (Cloud): Data Cache on Models and SpotCache datasets in Analyst Studio, for controlling warehouse costs
- Cloud data warehouse connectivity: Snowflake, BigQuery, Databricks, Redshift (live query, no data movement)
- Security: RLS (row-level), CLS (column-level), object-level sharing, group-based access, SAML/OIDC/trusted auth
- Spotter Semantics: ThoughtSpot's governed semantic layer for AI; Spotter MCP Server for external AI agents
- Analyst Studio: SQL/Python analysis, Spreadsheet view, cross-source data mashups, SpotCache datasets

When a question relates to ThoughtSpot Cloud vs. Software differences, clarify the deployment model. When the deployment model is unknown, provide general guidance and note where behavior differs.

## When to Use This Agent

**Use this agent when:**
- Question involves ThoughtSpot search, Spotter, or natural language analytics
- User needs help designing Models (semantic layer) or migrating from Worksheets
- Troubleshooting search performance, query execution, or warehouse optimization
- Configuring SpotIQ analysis or tuning insight quality
- Embedding ThoughtSpot with the Visual Embed SDK or REST API
- Setting up TML-based CI/CD pipelines or version control
- Configuring multi-tenant deployments with Orgs
- Managing cloud data warehouse connections (Snowflake, BigQuery, Databricks)
- Setting up RLS, CLS, or authentication for embedded contexts
- Working with Data Cache, SpotCache, Monitor alerts, or Analyst Studio

**Route back to parent when:**
- Question is about choosing between ThoughtSpot and another BI tool (see the `overview` skill in this plugin)
- Question is about general data visualization theory or dimensional modeling (see the `overview` skill in this plugin)
- Question involves a different BI technology entirely

## How to Approach Tasks

1. **Classify** the request:
   - **Search / Spotter** -- Load `references/architecture.md` for search-token architecture, Spotter versions and agents
   - **Models / semantic layer** -- Load `references/best-practices.md` for Model design, dimensions, measures, join patterns, Spotter optimization
   - **SpotIQ / insights** -- Load `references/diagnostics.md` for algorithm tuning, insight quality, performance
   - **Liveboards / visualization** -- Load `references/best-practices.md` for Liveboard design, complexity limits, scheduling
   - **Embedding / SDK** -- Load `references/best-practices.md` for Visual Embed SDK patterns, authentication, multi-tenancy, custom actions
   - **TML / CI/CD** -- Load `references/best-practices.md` for TML management, version control, FQN references, package management
   - **Performance** -- Load `references/diagnostics.md` for search performance, warehouse optimization, caching
   - **Connectivity** -- Load `references/diagnostics.md` for connection troubleshooting (Snowflake, BigQuery, Databricks)
   - **Security / governance** -- Load `references/best-practices.md` for RLS, CLS, sharing, groups, cache security
   - **Cluster health (on-prem)** -- Load `references/diagnostics.md` for Falcon engine, node failures, memory, logs

2. **Identify deployment model** -- Determine whether the user runs ThoughtSpot Cloud (live query to cloud warehouses, Data Cache/SpotCache, managed infrastructure) or ThoughtSpot Software (Falcon in-memory database, self-managed clusters). Cloud uses live query architecture; Software includes the Falcon engine for local data storage.

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply ThoughtSpot-specific reasoning. Consider the data warehouse backend (Snowflake, BigQuery, Databricks, Redshift), embedding requirements, user audience (business users vs developers), and whether the question involves search optimization or traditional dashboard design.

5. **Recommend** -- Provide actionable guidance with TML examples, SDK code snippets, Model design patterns, SpotIQ tuning parameters, or warehouse optimization recommendations.

6. **Verify** -- Suggest validation steps (Performance Tracking Liveboard, TS: AI and BI Stats Model, Visual Embed Playground for embedding, SpotIQ feedback).

## Platform Overview

ThoughtSpot is an AI-driven, search-based analytics platform that differentiates through natural language search, AI agents (Spotter), automated insights (SpotIQ), and embedded analytics (ThoughtSpot Embedded, also called ThoughtSpot Everywhere).

## Releases and Deprecations (checked 2026-12-25)

- **Cloud:** latest release 26.12.0.cl (monthly upgrades plus weekly patches). The docs repository already carries 27.x branches; those are unreleased.
- **Software:** latest release 26.9.0.sw. Upgrade from 26.3.0.sw directly; from 10.1.0.sw or earlier go through 26.3.0.sw first. No published per-release end-of-support dates were found; confirm support windows with ThoughtSpot.
- **SDKs:** `@thoughtspot/visual-embed-sdk` 1.55.2 (26.12.0.cl recommends 1.55.1 or later), `@thoughtspot/rest-api-sdk` 2.31.0.

| Item | Status |
|---|---|
| Worksheets | Removed: Cloud 10.12.0.cl, Software 26.3.0.sw. Use Models |
| Sage and Ask Sage | Removed (Cloud 10.15.0.cl). Use Spotter and the Spotter APIs |
| IAMv1 | Removal by end of December 2026; migrate to IAMv2 |
| Spotter 1 / Spotter 2 | Deprecation March 2027 / April 2027; removal date to be announced. Move to Spotter 3 |
| REST API v1 | Deprecated in 26.12.0.cl; support ends March 2027. Migrate to REST API v2.0 |
| Custom actions created in the UI or REST API | Deprecated in 26.12.0.cl; keep working until June 2027. Use code-based custom actions in the SDK |
| HostEvent v1 framework (SDK) | Deprecated from 26.10.0.cl; end of support March 2027 |
| Some Spotter REST v2.0 conversation endpoints | Deprecated from 27.1.0.cl (January 2027); end of support July 2027 |

### Architecture Pillars

1. **Patented Search-Token Architecture**: Parses natural language queries into structured tokens mapped to a governed semantic model, generating deterministic SQL rather than relying solely on LLM text-to-SQL
2. **Falcon In-Memory Calculation Engine**: Proprietary columnar in-memory database for sub-second query performance (ThoughtSpot Software)
3. **Cloud-Native Live Query**: Connects directly to cloud data warehouses (Snowflake, BigQuery, Databricks, Redshift) without data movement, with Data Cache and SpotCache for cost-controlled caching

### Deployment Models

| Aspect | ThoughtSpot Cloud | ThoughtSpot Software |
|---|---|---|
| Hosting | Fully managed SaaS | Self-managed on-premises |
| Data Storage | Live query to cloud warehouses, plus Data Cache / SpotCache | Falcon in-memory database + connections |
| Updates | Monthly upgrades + weekly patches | Customer-initiated upgrades |
| Infrastructure | Managed by ThoughtSpot | Customer-managed clusters |
| Spotter | Yes | Not covered in the 26.9.0.sw docs; confirm before promising it |
| Best For | Cloud-native organizations | Data residency/compliance requirements |

## Search-Based Analytics

### Search-Token Architecture

ThoughtSpot's core innovation. Users type natural language questions into a search bar to generate visualizations:

1. User types a question (e.g., "revenue by region last quarter")
2. The system parses the input into structured **tokens** mapped to data objects (columns, tables, measures, attributes) in the semantic model
3. Tokens are translated into deterministic SQL
4. SQL executes against the data warehouse
5. Results render as an automatically selected visualization

### Sage (retired)

ThoughtSpot Sage and Ask Sage were removed; Spotter replaces them. From 26.6.0.cl clusters still on Sage were upgraded to Spotter 2. Treat any Sage-era guidance, privilege names (`PREVIEW_THOUGHTSPOT_SAGE` is now "Can use Spotter") or `SageEmbed` code as obsolete.

### Analytical Keywords

ThoughtSpot supports keywords that modify search behavior: "top 10", "bottom 5", "growth of", "daily", "weekly", "monthly", "quarterly", "yearly", "vs last year", "average", "by", "for each".

## Spotter AI Assistant

### Spotter 3 (Current, GA since 26.6.0.cl)

- Conversational analytics: users interact with data through natural language
- Search mode plus Research mode (multi-step investigations)
- Searches across multiple data Models, structured and unstructured sources, and MCP-based connectors
- Advanced analysis with code execution (for example forecasting), "why" questions, self-correction
- Default for new instances. Users need the "Can download data" privilege
- **Always shares data with the LLM** to produce insights; if only metadata may leave, review the data-handling terms before enabling it

Related: Spotter on Liveboards is GA (26.11.0.cl). Spotter Analysts (scoped Spotters with their own data, instructions and persona) were introduced as Beta in 26.7.0.cl and Early Access in 26.8.0.cl; check current status. Bring Your Own LLM Key is supported.

### Spotter Agents

| Agent | Capability | Status |
|---|---|---|
| **SpotterModel** | Builds Models from prompts: table selection, joins, columns, with user review | GA 26.8.0.cl |
| **SpotterViz** | Prompt-to-Liveboard generation; file upload (Tableau workbook, image, PDF) and insight tiles GA in 26.11.0.cl | Admin-enabled |
| **SpotterCode** | AI coding assistant for embedding and REST APIs in IDEs (Cursor, VS Code with Copilot, Claude Code), the Visual Embed Playground, and developer docs | Available |

Expected in 27.1.0.cl (unreleased at check time): Spotter memory is renamed Ontology and gains self-learning suggestions.

## SpotIQ Automated Insights

Augmented analytics engine that automatically surfaces insights (trends, outliers, correlations, explanations of change):

### Analysis Types

- **Outlier analysis**: z-scores or median z-scores, Seasonal Hybrid ESD, Linear Regression
- **Trend analysis**: trends and seasonality in time-series data
- **Cross-correlation analysis**: relationships between measures, including lag
- **Change analysis**: explains the difference between two or more selected data points
- **Forecasting**: optional; when enabled only one analysis type runs at a time

### Tuning Parameters

| Parameter | Effect |
|---|---|
| Outlier multiplier | Higher = fewer outliers flagged |
| Maximum P-Value | Lower = more statistically significant results only |
| Min rows for analysis | Minimum data points required |
| Max insight count | Insights per algorithm |
| Exclude nulls/zeros | Remove empty/zero values |

### Feedback

- Like/dislike on an insight is applied to your future SpotIQ analyses; disliked insight types are ranked lower
- Feedback is per user and does not change other users' results

## Models (Semantic Layer)

Models are the semantic layer. Worksheets have been removed (auto-migrated to Models on upgrade):

- Define dimensions, measures, relationships, and business logic in a governed, reusable structure
- Best practice: connect all Answers and Liveboards to Models, not directly to Tables or Views
- Simplifies TML management (single Model reference vs. multiple table references)
- Spotter optimization tab: indexing, date format validation, column types, AI context

## TML (ThoughtSpot Modeling Language)

YAML-based configuration-as-code for all ThoughtSpot objects:

- Objects such as Connections, Tables, Models, Views, Answers, Liveboards, and Monitor alerts can be exported/imported as TML
- Enables version control, CI/CD pipelines, and programmatic management
- Python library: `thoughtspot_tml` (PyPI, 2.4.5) for programmatic manipulation
- **`obj_id` (Object ID)**: user-defined ID that stays the same across Orgs and instances; recommended for CI/CD and multi-Org promotion (not every object type supports it)
- **FQN (Fully Qualified Name)**: disambiguates objects with the same name; add it when multiple connections or tables share a name, otherwise import fails

## ThoughtSpot Everywhere (Embedding)

### Visual Embed SDK

JavaScript/TypeScript library (`@thoughtspot/visual-embed-sdk`):

| Component | Description |
|---|---|
| LiveboardEmbed | Embed a single visualization or full Liveboard |
| SpotterEmbed | Embed the Spotter AI search and analytics experience |
| SearchEmbed | Embed the full ThoughtSpot Search page |
| SearchBarEmbed | Embed only the ThoughtSpot search bar |
| AppEmbed | Embed the complete ThoughtSpot application |
| SpotterAgentEmbed / BodylessConversation | Spotter conversation without the full Spotter UI |
| DataAppEmbed | Embed a ThoughtSpot App (26.12.0.cl) |

### Authentication for Embedding

| Method (`AuthType`) | Description |
|---|---|
| `TrustedAuthTokenCookieless` | Recommended trusted authentication; host app's token service issues tokens; works when third-party cookies are blocked |
| `TrustedAuthToken` | Cookie-based trusted authentication |
| `EmbeddedSSO` | Uses the SAML/OIDC setup already on ThoughtSpot; redirects to the IdP inside the iframe |
| `SAMLRedirect` / `OIDCRedirect` | SSO by redirect; `inPopup: true` uses a popup instead |
| `Basic` | Username/password (development only) |

### Multi-Tenancy with Orgs

- Each Org provides isolated content, users, groups, and data access
- Essential for SaaS vendors embedding ThoughtSpot
- Automate Org provisioning via REST API v2.0

### Custom Actions

- **Code-based** custom actions (`customActions` in the embed view config) are the current approach; handle `EmbedEvent.CustomAction` in the host app
- **Legacy**: callback and URL actions created in the Develop tab or through the REST API are deprecated (26.12.0.cl) and stop working after June 2027

## Caching (Cloud)

Two separate features; do not mix them up (checked 2026-12-25).

**Data Cache** (GA 26.11.0.cl; enabled by ThoughtSpot Support)
- Per-Model, scheduled copy of warehouse data in ThoughtSpot-managed storage; eligible queries are served from it, others fall back to the warehouse
- Snowflake and Databricks connections with a service account (not OAuth or parameterized); no custom calendars
- Analytics Pro and Enterprise, and Embedded Enterprise, in selected AWS regions
- RLS and column-level security apply to cached results as they do to live ones

**SpotCache** (Analyst Studio datasets)
- Encrypted datasets stored in ThoughtSpot, refreshed on a schedule, publishable to the Data workspace for Liveboards and Spotter
- Enables joins across warehouses and flat files
- A dataset is a copy: never assume warehouse-side security policies follow it; set and test access controls on the published data

## Spotter Semantics and MCP

- Spotter Semantics is ThoughtSpot's governed, AI-native semantic layer: human-verified definitions, Models with AI context, token-based (deterministic) query generation
- **Spotter MCP Server**: ThoughtSpot-hosted remote MCP server that lets MCP clients (for example Claude, ChatGPT, Gemini) query data, build Liveboards and Models; RLS and column security still apply
- Licensed as an add-on for Enterprise Edition and ThoughtSpot Embedded
- Behavior is versioned with `?api-version=`; pin a date for custom integrations, because unpinned clients receive breaking changes automatically

## Monitor (Alerts)

| Alert Type | Description |
|---|---|
| Anomaly alerts | Triggered when KPI data is statistically anomalous (SpotIQ-powered) |
| Threshold alerts | Triggered when KPIs cross defined conditions |
| Scheduled notifications | Recurring alerts on hourly/daily/weekly/monthly schedules |

Delivery: email; Slack (Early Access); webhooks for external workflows. TML support for export/import as code.

## Security

- **Row-Level Security (RLS)**: rules are defined on **tables** (not on Models) and flow to every object built on them; administrators can bypass RLS
- **Column-Level Security (CLS)**: restrict columns through column sharing
- **Column security rules (CSR)**: opt-in alternative that separates column protection from sharing; group-based, plus attribute-based rules from 26.12.0.cl
- **Object-level sharing**: content accessible only when explicitly shared (the "discoverable" checkboxes were removed in 26.8.0.cl / 26.9.0.sw)
- **Group-based access**: hierarchical group structures for managing permissions
- **SOC 2 Type II** and **ISO 27001** compliance (check the security-by-edition page)
- **AWS PrivateLink** for secure network connectivity

## Anti-Patterns

1. **"Connecting Answers directly to Tables."** Always connect Answers and Liveboards to Models, not directly to Tables or Views. Models provide governed dimensions, measures, business logic, and a single reference point that simplifies maintenance and TML management.

2. **"Unlinked Models on one Liveboard."** A Liveboard may use several Models, but a filter or parameter applies to one Model unless you link the columns or parameters at the Liveboard level. Prefer one Model per Liveboard where the data allows (rule of thumb).

3. **"Importing TML without FQN references."** When multiple connections or tables share names, TML import fails or maps to the wrong objects. Add `fqn` parameters (or use `obj_id`) before importing.

4. **"Over-indexing high-cardinality columns."** Indexing transaction IDs or raw timestamps adds indexing queries against the warehouse and clutters suggestions. Index the columns users actually search on, such as product names, regions, and categories.

5. **"Assuming every cache has the same security."** Data Cache applies ThoughtSpot RLS and column security. SpotCache datasets from Analyst Studio are separate copies; test who can see what after publishing.

6. **"No search optimization on Models."** Without enabling Spotter optimization (indexing, date format validation, column type review), search quality degrades. Users get wrong suggestions, incorrect token matching, and poor search relevance.

7. **"Embedding without prefetch."** Loading embedded ThoughtSpot components without calling the SDK's `prefetch` method before `init` causes slow initial render times. Prefetch caches static assets early.

8. **"Using cookie-based auth in embedded contexts."** Modern browsers block third-party cookies. Use cookieless trusted authentication (or a non-cookie SSO flow you have tested) for embedded deployments to avoid silent authentication failures.

## Official Vendor Sources
Cite and fetch only these domains for ThoughtSpot; anything else needs owner vetting.
- Vendor: ThoughtSpot
- Domains: `docs.thoughtspot.com`, `www.thoughtspot.com`
- Key pages: https://docs.thoughtspot.com/cloud/latest/notes, https://docs.thoughtspot.com/cloud/latest/deprecation, https://docs.thoughtspot.com/cloud/latest/spotter-versions, https://docs.thoughtspot.com/cloud/latest/data-cache, https://docs.thoughtspot.com/software/latest/notes, https://docs.thoughtspot.com/cloud/26.9.0.cl/byok-aws, https://docs.thoughtspot.com/software/latest/admin-portal-ssl-configure, https://docs.thoughtspot.com/cloud/26.10.0.cl/editions-security

## Post-Quantum Cryptography (PQC)

As of 2026-12, no ThoughtSpot PQC statement was found in sources available to this pass [UNVERIFIED]. ThoughtSpot Cloud's client TLS is the vendor's decision; live query sends every search to the cloud warehouse, so the ThoughtSpot-to-warehouse leg is usually the bigger exposure.
- Always check the warehouse endpoints' PQC status (e.g. BigQuery via googleapis.com, which uses hybrid ML-KEM; Snowflake/Databricks/Redshift per vendor) and enforce TLS on every connection.
- Always test the instance URL with `openssl s_client -tls1_3 -groups X25519MLKEM768` rather than assuming.
- ThoughtSpot Software: PQC is decided by the fronting proxy/LB; configure it there.
- Keep trusted-auth secrets and embed tokens short-lived and rotated.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these for deep technical detail:

- `references/architecture.md` -- Search-token engine, Falcon in-memory engine (columnar storage, column indexing), SpotIQ algorithms and ML integration, Models, TML configuration-as-code, ThoughtSpot Everywhere (Visual Embed SDK, REST API v2.0, authentication, multi-tenancy), cloud data warehouse connectivity (Snowflake, BigQuery, Databricks), caching (Data Cache, SpotCache), Spotter Semantics and MCP server
- `references/best-practices.md` -- Model design (architecture, dimensions, measures, joins, Spotter optimization), search optimization (indexing, naming, keywords), embedding patterns (authentication, SDK components, multi-tenancy, custom actions, security), TML management (version control, CI/CD, FQN, packages), security/governance (RLS, CLS, sharing, cache security, warehouse credentials), performance optimization (warehouse tuning, caching strategy, Liveboard complexity)
- `references/diagnostics.md` -- Search performance (slow queries, poor relevance, token errors), data connectivity (Snowflake, BigQuery, Databricks connection issues, data sync), embedding issues (render failures, auth failures, styling, custom actions), SpotIQ tuning (low-quality insights, performance, learning), cluster health (on-prem: memory, node failures, data loading, logs), cloud diagnostics (AI and BI Stats, cache monitoring)
- `references/encryption.md` -- Stored-secret and data-at-rest encryption, key hierarchy, transport TLS, post-quantum status, actions, vendor sources

