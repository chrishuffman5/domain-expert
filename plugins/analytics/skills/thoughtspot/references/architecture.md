# ThoughtSpot Platform Architecture

## Platform Overview

ThoughtSpot is an AI-driven analytics platform built around search-based data exploration. It has evolved from a search-driven BI tool into an agentic analytics platform combining natural language search, AI-powered insights, and embedded analytics capabilities.

## Search-Based Analytics Engine

### Search-Token Architecture

ThoughtSpot's core innovation is its patented search-token architecture that parses natural language queries into structured tokens:

1. User types a question in the search bar (e.g., "revenue by region last quarter")
2. The system parses input into **tokens** mapped to data objects (columns, tables, measures, attributes) defined in the semantic model
3. Tokens are translated into **deterministic SQL** rather than relying solely on LLM text-to-SQL
4. SQL executes against the data warehouse
5. Results render as an automatically selected visualization

This hybrid approach provides accuracy guardrails while supporting conversational interaction. Every query produces traceable, governed SQL tied to the semantic model.

### Sage (retired)

Sage and Ask Sage were removed from Cloud (10.15.0.cl); Spotter replaces them. Software log bundles and SQL comments may still use `SAGE_*` names for search indexing internals.

### Search Features

- **Auto-suggestions**: as users type, the system suggests matching data objects, values, and keywords
- **Token-based parsing**: queries parsed into structured tokens mapped to the semantic model
- **Formula support**: search queries can include calculated fields, aggregations, and filters
- **Keyword vocabulary**: "top", "bottom", "growth", "vs", "by", "daily", "monthly", "quarterly", "yearly"

## Falcon In-Memory Calculation Engine

### Core Architecture

Falcon is ThoughtSpot's proprietary in-memory database and calculation engine, used by ThoughtSpot Software (Cloud queries the cloud warehouse, or a cache of it):

- Automatically performs integration, sorting, filtering, and aggregation across datasets
- Joins relevant datasets across different sources and runs calculations in-memory for sub-second search performance
- Materializes datasets in memory for fast joins and answer generation
- Column-based storage optimized for analytical queries

### Column Indexing

- ThoughtSpot indexes columns for fast search experiences
- Indexed values are used by the search engine for auto-suggestions and token validation
- Indexing strategy affects search suggestions, index build load, and (on Falcon) memory
- Index frequently searched columns (product names, regions, categories)
- Avoid indexing high-cardinality columns (transaction IDs, timestamps) -- adds index load without improving search quality

## SpotIQ AI Engine

### Augmented Analytics

SpotIQ automatically delivers personalized insights using machine learning and generative AI.

### Analysis Types

| Type | Methods |
|---|---|
| **Outlier** | z-scores or median z-scores, Seasonal Hybrid ESD, Linear Regression |
| **Trend** | trend and seasonality detection |
| **Cross-correlation** | relationships between measures, with lag |
| **Change** | explains differences between selected data points |
| **Forecasting** | optional; restricts a run to one analysis type |

### Feedback

- Like/dislike feedback is applied to the same user's future analyses; disliked insight types are pushed down
- It does not affect other users

### Customization Parameters

| Parameter | Controls |
|---|---|
| Outlier multiplier | Sensitivity of outlier detection (higher = fewer flagged) |
| Maximum P-Value | Statistical significance threshold (lower = stricter) |
| Min rows for analysis | Minimum data points required for valid analysis |
| Max insight count | Number of insights per algorithm type |
| Exclude nulls/zeros | Whether to include empty/zero values |
| Column limits | Maximum measure and attribute columns to analyze |
| Restrict to current result | Analyze current view vs. full dataset |
| Auto-tune date boundaries | Automatic temporal scope adjustment |

## Models

### Worksheets (Removed)

- Deprecated in 10.4.0.cl and removed in 10.12.0.cl (Cloud) and 26.3.0.sw (Software)
- Existing Worksheets are migrated to Models automatically on upgrade
- Update scripts and docs that still create or import Worksheet TML

### Models (Current)

- Semantic layer defining dimensions, measures, relationships, and business logic in a governed, reusable structure
- Best practice: connect Answers and Liveboards only to Models (not directly to Tables or Views)
- Simplifies TML management since a single Model reference is easier to update than multiple table references
- A Liveboard can use several Models; link filter columns or parameters at Liveboard level

### Spotter Optimization

When editing a Model with Spotter enabled, a Spotter optimization tab appears:
- Enable indexing on frequently searched columns
- Validate date format correctness
- Optimize column types (measure vs. attribute classification)
- Generate AI context; generate Spotter memory from Liveboards
- Requires edit access to the Model

## ThoughtSpot Everywhere (Embedding)

### Visual Embed SDK

JavaScript/TypeScript library (`@thoughtspot/visual-embed-sdk`) for embedding ThoughtSpot components:

| Component | Description |
|---|---|
| **LiveboardEmbed** | Embed a single visualization or full Liveboard |
| **SpotterEmbed** | Embed Spotter AI search and analytics |
| **SearchEmbed** | Embed the full ThoughtSpot Search page |
| **SearchBarEmbed** | Embed only the search bar component |
| **AppEmbed** | Embed the complete ThoughtSpot application |
| **SpotterAgentEmbed** / **BodylessConversation** | Spotter conversation without the full Spotter UI |
| **DataAppEmbed** | Embed a ThoughtSpot App (26.12.0.cl) |

### Authentication for Embedding

| Method (`AuthType`) | Description | Use Case |
|---|---|---|
| **`TrustedAuthTokenCookieless`** | Token service issues bearer tokens; no third-party cookies | Recommended trusted auth |
| **`TrustedAuthToken`** | Cookie-based trusted authentication | Where cookies are allowed |
| **`EmbeddedSSO`** | SAML/OIDC configured on ThoughtSpot, IdP redirect inside the iframe | IdP that allows iframing |
| **`SAMLRedirect` / `OIDCRedirect`** | Redirect SSO; `inPopup: true` for a popup | IdP that cannot be framed |
| **`Basic`** | Username/password | Development only |

### Performance Optimization for Embedding

- Use the **prefetch** method in the SDK to preload static resources before rendering embedded components
- Call `prefetch` before `init` to cache static assets as early as possible
- Reduces initial render time significantly

### Multi-Tenancy with Orgs

- Each Org provides isolated content, users, groups, and data access
- Essential for SaaS vendors embedding ThoughtSpot in their products
- Automate Org provisioning via REST API v2.0

### REST API v2.0

- The current API; REST API v1 is deprecated (26.12.0.cl) with support ending March 2027
- Comprehensive coverage of ThoughtSpot operations
- Interactive Playground for testing endpoints
- TypeScript SDK: `@thoughtspot/rest-api-sdk`
- Spotter endpoints live under `/api/rest/2.0/ai/`; some are deprecated from 27.1.0.cl, so check the deprecation list before building on them
- Supports automation of content management, user provisioning, and deployments

### Custom Actions

- **Code-based** actions: `customActions` in the embed view config, handled with `EmbedEvent.CustomAction`
- **Legacy** callback/URL actions created in the UI or REST API: deprecated in 26.12.0.cl; the UI pages are gone; existing ones work until June 2027

### Develop Tab and Visual Embed Playground

- Explore Visual Embed SDK and REST API SDK
- REST API v2.0 and Visual Embed Playgrounds for experimentation
- Customize and rebrand UI elements
- Configure security and authentication settings
- Preview embedding experiences before deployment

## Connections to Cloud Data Warehouses

### Live Query Architecture

ThoughtSpot uses a cloud-native live query architecture that queries the data warehouse directly without moving or copying data:

| Warehouse | Notes |
|---|---|
| **Snowflake** | OAuth options, AWS PrivateLink, multiple configurations per connection; Data Cache eligible |
| **Google BigQuery** | Native connector |
| **Databricks** | Native connector, PrivateLink, multiple configurations; Data Cache eligible |
| **Amazon Redshift** | Native connector, PrivateLink |

Cloud also connects to Aurora/RDS MySQL and PostgreSQL, Synapse, SQL Server, ClickHouse, Denodo, Dremio, AlloyDB, Cloud SQL, Iomete, Looker, MySQL, PostgreSQL, Oracle, Presto, SAP HANA, SingleStore, Starburst, Teradata, Trino, and Generic JDBC. Joins across connections are not supported (use Analyst Studio data mashup). Falcon is not in the Cloud connection list.

### Connection Benefits

- No ETL pipelines needed for analysis
- Centralized data management and governance in the source warehouse
- Service account or OAuth credentials for authentication
- External OAuth support (Microsoft Entra ID, Okta) for Snowflake

### Multiple Configuration Management

- Route different queries to different warehouse configurations (e.g., different compute sizes)
- Documented for Snowflake and Databricks connections
- Enables cost optimization by matching compute to query complexity

### dbt Integration

Certified for Amazon Redshift, Databricks, Google BigQuery, Snowflake, and Teradata connections. Allows leveraging dbt models as ThoughtSpot data sources.

## TML (ThoughtSpot Modeling Language)

### Configuration as Code

YAML-based language for defining and managing all ThoughtSpot analytics objects:

- Connections, Tables, Models, Views, Answers, Liveboards, and Monitor alerts can be exported/imported as TML
- Enables version control, CI/CD pipelines, and programmatic management
- Python library: `thoughtspot_tml` (PyPI) for programmatic TML manipulation

### Object ID and FQN References

- `obj_id`: user-defined ID that survives rename, export/import, and moves between Orgs and instances; recommended for CI/CD. Import resolves `obj_id` first, then `guid`, then name/FQN
- The `fqn` parameter identifies a source table or connection by GUID; needed when names are not unique, otherwise import fails
- Not every object type supports `obj_id` (for example, visualizations, tabs, parameters)

### Package Management

- Deploy related objects as packages uploaded together
- Give data objects unique names within a package
- After renaming columns or tables, validate dependents before publishing

### TML API Deployment

- REST APIs support TML export, import, and validation
- Enables automated deployment pipelines across environments (dev, staging, production)

## Caching (Cloud)

### Data Cache (GA 26.11.0.cl)

- Enabled per Model (Caching tab) after Support enables it for the cluster; no TML, SQL, or Liveboard changes
- Refresh hourly, daily, weekly, or monthly, plus manual full reload; queries outside the cached window or using unsupported constructs run live
- Prerequisites: Snowflake or Databricks connection, service-account auth, no custom calendar
- RLS and CLS apply to cached results

### SpotCache (Analyst Studio)

- Encrypted dataset tables in ThoughtSpot, refreshed on a user-defined schedule
- Publish to the Data workspace for Liveboards and Spotter; enables cross-warehouse and flat-file joins

## Spotter Semantics (announced 2026)

### AI-Native Semantic Layer

- Governed semantic foundation that grounds natural-language questions in approved business definitions
- Built on Models, AI context, and the search-token architecture (deterministic query generation)

### Spotter MCP Server

- ThoughtSpot-hosted remote MCP server for MCP clients and custom agents; add-on for Enterprise Edition and ThoughtSpot Embedded
- Tools cover questions, data from existing Answers/Liveboards, Liveboard creation and editing (SpotterViz), and Model building
- Version with `?api-version=YYYY-MM-DD`; unpinned or `latest` clients get breaking changes automatically

## Spotter Versions and Agents

| Version | State (checked 2026-12-25) |
|---|---|
| Spotter 3 | Current; Early Access 26.2.0.cl, GA 26.6.0.cl; data is always shared with the LLM |
| Spotter 2 (Spotter Agent) | Deprecation April 2027 |
| Spotter 1 (Spotter Classic) | Deprecation March 2027 |

### SpotterModel (GA 26.8.0.cl)

- Generates Models from natural language: table selection, joins, columns, with user review

### SpotterViz

- Creates and revises Liveboards from prompts; an administrator enables it
- 26.11.0.cl: insight tiles and file upload (Tableau workbook, image, PDF) GA, both opt-in

### SpotterCode

- AI coding assistant backed by a ThoughtSpot-hosted MCP server: IDEs (Cursor, VS Code with GitHub Copilot, Claude Code), Visual Embed Playground, developer docs site
- Generates embed code and REST API workflows

## Analyst Studio

- SQL and Python analysis with reusable SpotCache datasets
- Spreadsheet view: governed spreadsheet transformation, publishable to the Data workspace (2026)
- Data mashup: SQL joins across cloud warehouses and flat files (2026)
- Publish/Republish flow with schema-change detection; users and groups sync from ThoughtSpot

## Monitor (Alerts)

### Alert Types

| Type | Trigger |
|---|---|
| **Anomaly alerts** | KPI data is statistically anomalous (SpotIQ-powered) |
| **Threshold alerts** | KPIs cross defined conditions (above, below, equals) |
| **Scheduled notifications** | Recurring on hourly/daily/weekly/monthly schedules |

- Email delivery; Slack (Early Access) and webhooks
- Time zone support for scheduling
- TML support for export/import as code
