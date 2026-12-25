# Looker Architecture Reference

## LookML Semantic Layer

LookML (Looker Modeling Language) is a declarative, dependency-based language for creating semantic data models. It defines how data should be queried, aggregated, and presented without requiring end users to write SQL.

### How LookML Works

1. Data analysts define models, views, and Explores in LookML code
2. Business users interact with Looker's Explore query builder
3. Looker's SQL generator translates LookML definitions + user selections into database-specific SQL
4. SQL is sent to the connected database; results return formatted with visualizations

### Core Principle: DRY (Don't Repeat Yourself)

SQL expressions are written once in LookML and reused across all queries, dashboards, and embedded contexts. This ensures consistent metric definitions organization-wide. When a business rule changes (e.g., revenue calculation), updating one LookML definition propagates everywhere.

---

## Core LookML Constructs

### Views

Views are the foundational building blocks representing tables or subsets of data:

```lookml
view: orders {
  sql_table_name: schema.orders ;;

  dimension: id {
    primary_key: yes
    type: number
    sql: ${TABLE}.id ;;
  }

  dimension_group: created {
    type: time
    timeframes: [raw, date, week, month, quarter, year]
    sql: ${TABLE}.created_at ;;
  }

  measure: total_revenue {
    type: sum
    sql: ${TABLE}.revenue ;;
    value_format_name: usd
  }

  measure: count {
    type: count
    drill_fields: [id, created_date, total_revenue]
  }
}
```

**Key elements within views:**

| Element | Purpose | Notes |
|---|---|---|
| **Dimensions** | Individual fields/attributes (columns) | Set `hidden: yes` on implementation fields (PKs, FKs) |
| **Measures** | Aggregated calculations (COUNT, SUM, AVG, etc.) | Type `number` for measures referencing other measures |
| **Dimension Groups** | Time-based fields generating multiple timeframes | Do not include "date" in name to avoid redundant suffixes |
| **Parameters** | User-input values that dynamically alter queries | Enables dynamic field selection |
| **Filters** | Template filter fields for user input | Used with `{% condition %}` Liquid syntax |
| **Sets** | Named groupings of fields for reuse | Control `drill_fields` and `fields` parameters |

### Models

Model files define the entry point for data exploration:

```lookml
connection: "my_database"
include: "/views/**/*.view.lkml"
include: "/explores/**/*.explore.lkml"

datagroup: etl_datagroup {
  sql_trigger: SELECT MAX(etl_timestamp) FROM etl_log ;;
  max_cache_age: "24 hours"
}

persist_with: etl_datagroup
```

Models specify:
- **Database connection**: Which connection to use for queries
- **Includes**: Which view and Explore files are part of the model
- **Datagroups**: Cache management policies
- **Access grants**: Permission-based field visibility

### Explores

Explores are the primary interface for business users to query data:

```lookml
explore: orders {
  join: customers {
    type: left_outer
    relationship: many_to_one
    sql_on: ${orders.customer_id} = ${customers.id} ;;
  }

  join: products {
    type: left_outer
    relationship: many_to_one
    sql_on: ${orders.product_id} = ${products.id} ;;
  }

  always_filter: {
    filters: [orders.created_date: "last 90 days"]
  }

  access_filter: {
    field: orders.region
    user_attribute: allowed_region
  }
}
```

**Explore elements:**
- **Base view**: The primary table driving the Explore
- **Joins**: Relationships to other views with specified types, conditions, and cardinality
- **always_filter**: Required filters ensuring performant queries
- **conditionally_filter**: Suggested default filters that users can modify
- **access_filter**: Row-level security based on user attributes
- **aggregate_table**: Pre-aggregated data for query acceleration
- **sql_always_where**: Permanent, invisible filters applied to every query

### Derived Tables

Virtual tables defined in LookML:

**SQL Derived Tables:**
```lookml
view: daily_revenue {
  derived_table: {
    sql:
      SELECT
        DATE(created_at) AS revenue_date,
        SUM(revenue) AS total_revenue,
        COUNT(DISTINCT customer_id) AS unique_customers
      FROM orders
      GROUP BY 1 ;;
  }

  dimension: revenue_date { type: date }
  measure: total_revenue { type: sum sql: ${TABLE}.total_revenue ;; }
}
```

**Native Derived Tables:** Defined using LookML Explore query syntax instead of raw SQL.

**Persistent Derived Tables (PDTs):**
- Materialized to the database scratch schema on a schedule
- Rebuilt based on datagroup triggers or `persist_for` duration
- Support incremental builds (append-only)
- Cascading rebuilds when dependent PDTs change
- Managed via the PDT Admin panel

**Incremental PDTs:**
- Append new data rather than full rebuilds
- Use `increment_key` and `increment_offset` parameters
- Ideal for large append-only datasets

### Extends and Refinements

**Extends** create new copies with modifications:
```lookml
view: orders_extended {
  extends: [orders]
  dimension: priority_label {
    type: string
    sql: CASE WHEN ${priority} > 5 THEN 'High' ELSE 'Standard' END ;;
  }
}
```

**Refinements** modify existing objects in-place using `+` prefix:
```lookml
view: +orders {
  dimension: new_field {
    type: string
    sql: ${TABLE}.new_column ;;
  }
}
```

**Key differences:**

| Aspect | Refinements | Extends |
|---|---|---|
| Creates new object | No (modifies in place) | Yes (new copy) |
| Requires new name | No (`+existing_name`) | Yes |
| Best for | Read-only sources, Looker Blocks, layering | Multiple variants of a base |
| Additive params | joins, links, actions, access_filters, aggregate_tables | Same as refinements |
| Order | Applied in file include order; later wins | Explicit inheritance chain |

Use `final: yes` to prevent further refinements and catch conflicts at validation time.

---

## Instance Architecture

### Deployment Options

| Option | Managed By | Features | Limitations |
|---|---|---|---|
| **Looker (Google Cloud Core)** | Google | GCP IAM, VPC, Vertex AI, simplified management | No customer filesystem access |
| **Customer-Hosted (single VM)** | Customer | Full filesystem and JVM access | Manual scaling, backups |
| **Customer-Hosted (Kubernetes)** | Customer | Horizontal scaling, HA | Operational overhead |

Customer-hosted instances must track supported releases: as of 2026-12-25 only 26.24 and the 26.18 ESR are supported. OpenJDK 11 support ends 2027-01-14; Google documents the move to OpenJDK 21.

### Internal Components

- **Application Server**: Java-based; handles web requests, API calls, query orchestration
- **In-Memory Database**: Internal metadata store for configuration, users, system state
- **Query Runner**: Generates and dispatches SQL to connected databases
- **Scheduler**: Manages scheduled deliveries, PDT builds, alerts
- **Git Integration**: Built-in version control for LookML projects

---

## Database Connections

### Direct Query Architecture

Looker does NOT extract or store source data. It generates optimized SQL and sends it to the connected database, returning results in real time. This means:
- No data warehouse within Looker
- Source database must be performant enough to handle Looker-generated queries
- Query performance depends on source database optimization (indexes, partitions, clustering)

### Supported Databases (examples)

| Category | Databases |
|---|---|
| **Google Cloud** | BigQuery, Cloud SQL, AlloyDB, Spanner |
| **Cloud Warehouses** | Snowflake, Amazon Redshift, Azure Synapse, Databricks |
| **Traditional RDBMS** | PostgreSQL, MySQL, SQL Server, Oracle |
| **Analytical** | ClickHouse, Vertica, Teradata, Exasol |

### Connection Configuration

Each connection specifies:
- Host, port, database, schema
- Authentication credentials (username/password, OAuth for BigQuery)
- SSL/TLS settings
- Connection pool size and query timeout
- PDT scratch schema for materialization
- Cost estimation and query limiting

### Per-User Connections

Looker supports per-user database credentials and OAuth-based connections (e.g., BigQuery with OAuth), enabling database-level audit trails and access control. Per-user connections create per-user caches, reducing cache reuse.

---

## Caching and PDT Mechanics

### Query Caching

Looker automatically caches SQL query results:
- Default cache retention: 1 hour
- Cache matching considers all query aspects (fields, filters, parameters, row limits)
- Cache stored on the Looker instance, not the database
- Per-user connection caching is user-specific (reduces reuse)

### Datagroups

Datagroups synchronize caching with ETL schedules:

```lookml
datagroup: etl_datagroup {
  sql_trigger: SELECT MAX(updated_at) FROM etl_log ;;
  max_cache_age: "24 hours"
}
```

- **sql_trigger**: SQL returning one row; when value changes, cache invalidates, PDTs rebuild, scheduled deliveries fire
- **interval_trigger**: Time-based trigger (e.g., "24 hours")
- **max_cache_age**: Fallback expiration if trigger check fails
- Cannot use both `sql_trigger` and `interval_trigger` (interval takes precedence)
- Applied via `persist_with` at model or Explore level

### PDT Build Process

1. Datagroup trigger detects new data
2. Looker generates CREATE TABLE statement for the PDT
3. PDT is built in the scratch schema on the connected database
4. Old PDT table is swapped out for the new one
5. Dependent PDTs cascade their rebuilds

**Scratch schema requirements:**
- Designated schema on the connected database
- Database user needs CREATE TABLE, DROP TABLE, INSERT permissions
- Separate scratch schemas for different Looker instances (prod vs QA)

---

## Embedded Analytics Architecture

### SSO Embed (Signed URL)

1. User authenticates with your application
2. Server generates a signed Looker embed URL with user-specific parameters (user attributes, permissions, model access), with the embed secret or the `create_sso_embed_url` API. A signed URL can be used only once
3. Embed URL is loaded in an iframe in your application
4. Looker validates the signature and creates/updates a temporary embed user
5. Row-level security applied automatically via user attributes in the signed URL

### Embed SDK

JavaScript SDK (`@looker/embed-sdk`, 2.x) for programmatic iframe embedding. Use `getEmbedSDK()`; the static `LookerEmbedSDK` class is deprecated:
- Bi-directional communication via events
- Event listeners: filter changes, drill events, tile loads, page changes
- Programmatic control of filters, navigation, dashboard state
- Content types: dashboards, Looks, Explores, reports, extensions, query visualizations, Conversational Analytics

### Cookieless Embed

For hosts on a different domain where third-party cookies are blocked. The host server calls `acquire_embed_cookieless_session` and `generate_tokens_for_cookieless_session`; keep the `session_reference_token` server-side and never send it to the browser. Initialize the SDK with `initCookieless`.

### Extension Framework

Custom JavaScript/React/TypeScript applications running within Looker:
- Leverages Looker's existing auth (password, LDAP, SAML, OpenID Connect)
- Full Looker API access via Extension SDK
- Pre-built UI components via Looker Components Library
- Mount points: standalone, dashboard tile, Explore visualization as a tile, dashboard tile popup
- Spartan mode (`/spartan/{project::application_id}`) shows an extension without Looker chrome
- Marketplace distribution for shared extensions

### Security Model

All embedding methods enforce LookML-defined governance:
- Access filters applied regardless of embedding method
- User attributes drive row-level security
- Content access policies enforced universally
- Private networking support for Google Cloud Core instances

---

## Universal Semantic Layer

### Open SQL Interface

- Exposes LookML Explores as virtual database tables via JDBC (Apache Calcite Avatica protocol)
- JDBC-capable tools and custom applications query the semantic layer directly; check the Open SQL Interface page for driver and SQL syntax support
- The matching API 4.0 endpoints (`/sql_interface_queries`) are marked beta

### BI Connectors

- **Tableau Connector**: Looker-Tableau connector for querying LookML models
- **Power BI Connector**: Looker-Power BI connector
- **ThoughtSpot Connector**: Looker-ThoughtSpot connector
- **Google Sheets Connector**: Native integration for spreadsheet-based analysis
- **Looker connector for Data Studio**: Connect Data Studio (formerly Looker Studio) reports to LookML models

### Conversational Analytics API

- Enables partner tools and custom applications to leverage the semantic layer for natural language querying
- Grounded in LookML definitions to reduce hallucination and ensure metric consistency
- Powered by Gemini
- Looker API 4.0 also exposes beta endpoints for agents, conversations and `conversational_analytics_chat`

### MCP Server

The Looker-managed MCP server (GA October 2026) lets AI agents query data and work with content and LookML projects. Tools are enabled individually, and some write; grant only what is needed. Admins manage OAuth clients for it in the Admin panel.

---

## Data Studio vs Looker

Looker Studio was renamed back to Data Studio in April 2026.

| Aspect | Looker | Data Studio |
|---|---|---|
| **Type** | Enterprise BI platform | Self-service reporting and ad-hoc exploration |
| **Data modeling** | LookML semantic layer | Basic calculated fields, data blending |
| **Data access** | Direct query to SQL databases | Connectors (live or extracted data) |
| **Governance** | Row-level security, field-level access, centralized metrics | Share-based access control |
| **Target users** | Data teams, analysts, enterprises | Individuals and teams doing ad-hoc analysis |
| **Pricing** | Annual platform edition (Standard, Enterprise or Embed) with 10 Standard and 2 Developer users included; quote only | Free edition; Pro edition |
| **Learning curve** | Steep (SQL/LookML required) | Low (drag-and-drop) |
| **Embedded analytics** | Full API/SDK support | Report embedding |

### Using Them Together

- Data Studio reports connect to LookML models through the Looker connector, so metrics stay governed in LookML
- Complimentary Data Studio Pro licenses are not available for Looker (Google Cloud core) instances created after 2026-08-01

---

## Google Cloud Integration

### Native Integrations

| Service | Integration |
|---|---|
| **BigQuery** | Primary warehouse integration; optimized SQL generation, OAuth per-user, BI Engine |
| **Cloud IAM** | Identity and access management for Looker Core instances |
| **VPC / Private Networking** | Secure connectivity to data sources |
| **Gemini** | Powers Conversational Analytics and other assisted features |
| **Cloud Monitoring** | Instance health and performance monitoring |
| **Pub/Sub** | Event-driven data pipeline integration |

### AI Features (Gemini-Powered)

| Feature | Capability | Status (checked 2026-12-25) |
|---|---|---|
| **Conversational Analytics** | Multi-turn NL querying grounded in LookML | Verified queries GA |
| **LookML Assistant** | Generate LookML code from natural language | Confirm launch stage in docs |
| **Visualization Assistant** | NL chart customization | GA |
| **Expression Assistant** | NL to calculated field expressions | GA |
| **Code Interpreter** | Python generation for forecasting/anomaly detection | Confirm launch stage in docs |

**Availability:** documented for Google-hosted instances; check the Gemini in Looker overview for setup requirements and for customer-hosted support. Gemini-assisted feature billing starts 2027-02-01.

---

## Related Tooling (2026)

- Looker extension for VS Code: GA (September 2026)
- Looker Continuous Integration: built into Looker; the standalone Spectacles service was discontinued 2026-11-30. CI suites and runs are also in API 4.0 (`/projects/{project_id}/continuous_integration/...`)
- Looker Explore Assistant (looker-open-source repository) is deprecated and archived; use native Conversational Analytics
