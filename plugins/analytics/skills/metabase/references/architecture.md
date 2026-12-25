# Metabase Architecture Reference

## Application Server

Metabase is a Java application built in Clojure running on the JVM.

### Runtime

- **Language**: Clojure (JVM-based)
- **Java requirement**: Java 25; earlier versions are not supported (64 and later docs, checked 2026-12-25). Temurin JRE recommended
- **Deployment artifacts**: Single JAR file or Docker container (`metabase/metabase`)
- **Configuration**: Environment variables, config file (Pro/Enterprise), Admin UI settings

### Deployment Methods

| Method | Image/Artifact | Notes |
|---|---|---|
| **Docker** | `metabase/metabase` (OSS), `metabase/metabase-enterprise` (Pro/Enterprise) | Recommended for self-hosted production |
| **JAR** | `metabase.jar` | Requires Java 25; `java -jar metabase.jar` |
| **Metabase Cloud** | Managed by Metabase | Zero DevOps; automatic upgrades |

### Scaling

- Single instance for small deployments
- Cluster mode: multiple nodes sharing a PostgreSQL application database
- **Important**: Reduce to single node during upgrades (migrations must run on one node only)
- Load balancer distributes requests across cluster nodes

---

## Application Database

The application database stores all Metabase configuration, NOT business data:
- Questions (saved queries), dashboards, collections
- User accounts, groups, permissions
- Settings, caching configuration, audit logs
- Version history for models and questions

### Supported Application Databases

| Database | Use Case | Critical Notes |
|---|---|---|
| **H2** | Development/demo only | Default, embedded, file-based. NOT for production -- corruption risk, file-level locking, no concurrent access |
| **PostgreSQL** (14+) | Production (recommended) | Best performance and reliability |
| **MySQL** (8.4.0+) / **MariaDB** (10.6.0+) | Production (alternative) | Fully supported; PostgreSQL still preferred; `utf8mb4` required |

### Migration Path

H2 to PostgreSQL/MySQL migration is supported via built-in migration commands:
```bash
# Environment variables for target database
export MB_DB_TYPE=postgres
export MB_DB_DBNAME=metabase
export MB_DB_PORT=5432
export MB_DB_USER=metabase
export MB_DB_PASS=<password>
export MB_DB_HOST=localhost

# Stop Metabase first; use the same Metabase version that last wrote the H2 file
java -jar metabase.jar load-from-h2 /path/to/metabase.db   # omit the .mv.db suffix
```

---

## Question Types

### Query Builder (Graphical)

- Visual, drag-and-drop interface for building queries without SQL knowledge
- Supports filters, summarization, custom columns, joins, and sorting
- Produces structured queries that enable **drill-through** functionality
- Best for business users and self-service analytics
- Generates optimized SQL behind the scenes

### Custom Questions (Advanced Query Builder)

- Advanced mode within the query builder
- Supports custom expressions, calculated columns, and complex aggregations
- Maintains drill-through support
- Bridge between no-code and full SQL

### Native/SQL Query Editor

- Full SQL (or database-native language) editor with syntax highlighting
- **Variables**: `{{variable_name}}` for parameterized queries
- **Field filters**: `{{filter_column}}` for smart filter widgets tied to database columns
- **Template tags**: Control query structure based on user input
- **SQL snippets**: Reusable query fragments; parameterizable as of v57 (snippet variables, snippet-to-snippet references)
- **Metabot AI**: Natural language to SQL, inline SQL editing and error fixes (all plans, your own model provider or the Metabase AI service)

**Important**: Native SQL questions have only limited drill-through (filter by clicking, time/map zoom, some column actions; no drill to records, granularity change or break out). Use the query builder when drill-through is required.

---

## Models

Models are curated datasets that serve as the semantic layer.

### Purpose

- Derived tables combining data from multiple sources
- Clean, well-documented starting points for exploration
- Display prominently in search results for discoverability
- Provide metadata enrichment for better user experience
- Establish a single source of truth for key business entities

### Metadata Management

| Metadata | Purpose | Example |
|---|---|---|
| **Display names** | Human-readable column headings | "Order Date" instead of "created_at" |
| **Descriptions** | Context and documentation per field | "Total after discounts and returns" |
| **Semantic types** | Data classification driving UI behavior | Currency, FK, Category, Email, URL |
| **Column type mapping** | Links SQL columns to database columns | Enables query builder exploration on SQL-based models |
| **Visibility** | Control which columns appear | Hide internal/technical columns |
| **Display format** | Text or clickable URL | Make URL columns clickable |

### Segments and Measures

- **Segments**: Saved filters ("Active Users", "Enterprise Customers", "Last 30 Days")
- **Measures** (v59+): Saved aggregations ("Total Revenue", "Average Order Value", "Customer Count")
- Both are defined on tables (not on models) in Data Studio > Connected data and appear in the query builder
- **Metrics** are saved standalone calculations that can be curated in the Library

### Transforms (v59+)

- SQL, query builder or Python transforms that write analytics-ready tables back to the database
- Built-in Metabot AI assistance for code generation
- Scheduled with tags and jobs; admins can bulk-convert models to transforms
- Preferred over model persistence, which will be deprecated
- Databases: BigQuery, ClickHouse, MongoDB (Python only), MotherDuck, MySQL/MariaDB, PostgreSQL, Redshift, Snowflake, SQL Server
- The database user needs create/drop/write privileges; a separate writable connection (Pro/Enterprise) is recommended
- Python transforms need the Advanced transforms add-on and, when self-hosted, a Python runner with S3-compatible storage

### Version History

- Retains previous 15 versions with change tracking
- Supports reversion to earlier versions
- Tracks who made changes and when

---

## Dashboards

### Components

| Component | Purpose |
|---|---|
| **Question cards** | Charts, tables, and visualizations from saved questions |
| **Text cards** | Markdown-formatted text; support variables wired to dashboard filters |
| **Link cards** | Navigation links to other dashboards, questions, or external URLs |
| **Heading cards** | Section headers for visual organization |
| **Iframe cards** | Embedded external pages (domains must be allowed) |
| **Action buttons** | Run model actions (database writes); Data Studio data actions cannot be added to dashboards |

### Filters

- **Dashboard-level filters**: Update multiple cards simultaneously
- **Filter types**: Time, Location, ID, Text, Number, custom
- **Linked filters**: Cascading relationships (Country -> State -> City)
- **Cross-filtering**: Click on a chart element to filter other cards
- **Filter-to-text**: Wire filter values into text cards via `{{variable}}` syntax
- **Default values**: Pre-set filter values to limit initial data load

### Click Behavior

- Navigate to other dashboards, saved questions, or external URLs
- Pass clicked values as filter parameters to the destination
- Update dashboard filters from click actions
- External URLs open in a new tab or window; SDK apps can customize behavior with plugins

### Tabs

- Split dashboard content across tabs for organization and performance
- Each tab loads independently, reducing initial query load
- Particularly important for dashboards exceeding 20-25 cards

### Subscriptions

- Schedule dashboard delivery via email or Slack
- Frequency: hourly, daily, weekly, monthly
- Formats: inline visualizations, CSV/XLSX attachments, PDF of the dashboard
- Can skip sending when there are no results; per-subscription filter values are Pro/Enterprise
- Available in Modular Embedding (Pro/Enterprise, v58+)

### Auto-Refresh

- Configurable automatic refresh intervals
- Embedded dashboards: `auto-refresh-interval` (web component) or `autoRefreshInterval` (SDK)

---

## Embedding Architecture

Metabase groups embedding into **modular embedding** (components, with guest or SSO authentication) and **full app embedding**. Static embedding is deprecated in favor of guest embeds.

### Guest Embeds (all plans, v58+)

```
Your App                          Metabase
  │                                  │
  ├── Server signs JWT               │
  │   (shared secret; resource,      │
  │    params, exp)                  │
  │                                  │
  ├── Page loads /app/embed.js ─────►│
  ├── <metabase-dashboard token> ───►│
  │                                  │
  └── Component renders ◄───────────┘
```

- **Locked parameters**: Set in the signed token; restrict data per user/tenant (e.g., `customer_id=123`). An empty list turns the filter off and shows every row, so check before signing
- **Editable parameters**: Viewers change them in the widget; no re-signing needed
- **Disabled** is the default parameter state
- View-only: no drill-through, query builder, user sessions, or row/column security
- "Powered by Metabase" banner on OSS/Starter
- Legacy static embeds (`/embed/dashboard/<token>` iframes) use the same secret and payload and keep working
- `MB_ENABLE_EMBEDDING_MODULAR=true` enables modular and guest embeds; Metabase 66 refuses to start if the deprecated `MB_ENABLE_EMBEDDING_STATIC` is also set

### Full App Embedding (Pro/Enterprise)

Embeds entire Metabase application in an iframe:
- SSO integration: JWT (recommended), SAML, LDAP
- Full permissions and row and column security
- Customizable UI: show/hide navigation, headers, action bars
- PostMessage communication for location tracking and frame sizing
- Multi-tenant support with tenant groups (Tenants, v58+)
- Session lifetime via `MAX_SESSION_AGE` (minutes; default 20160 = 2 weeks); inactivity timeout via `MB_SESSION_TIMEOUT`
- Enable with `MB_ENABLE_EMBEDDING_INTERACTIVE` and `MB_EMBEDDING_APP_ORIGINS_INTERACTIVE`; cross-domain needs session cookie SameSite `none`

### Modular Embedding with SSO (Pro/Enterprise)

Web components (no build step, any framework) or the React SDK.

**Available components:** Questions, dashboards, query builder, AI chat, collection browser, data apps (v66+)

**SDK requirements:**
- React 19.2 or later per the 66 docs (the 66 release post says 19.0/19.1 only warn until 67; React 18 errors, so stay on 64 LTS)
- Node.js 20.x+
- Metabase 1.52+
- Install the dist-tag matching the instance major (e.g., `@metabase/embedding-sdk-react@66-stable`). Since 57 the npm package is a bootstrapper that loads the SDK bundle from your instance; on 56 and earlier the majors must match
- Metabase Cloud pins SDK users' versions; request the upgrade from support

**Configuration:**
- CORS origins in Embedding hub > Security (or `MB_EMBEDDING_APP_ORIGINS_SDK`)
- Components skip SSR automatically (v57+); the Next.js SSR compatibility layer is deprecated
- API keys are for local evaluation only; production needs JWT or SAML SSO

**Theming:**
- Advanced appearance customization (colors, fonts, spacing) and saved themes
- White-labeling support (Pro/Enterprise)
- Component-level interactivity management

---

## Permissions Model

### Groups

- Users are organized into groups
- Permissions assigned at the group level
- All users belong to the "All Users" group
- **Permissions are additive: most permissive group setting wins**
- Must restrict "All Users" before granular permissions work correctly

### Data Permissions

| Level | Description | Plan |
|---|---|---|
| **Can view** | Full access to all data | All (the only value in OSS) |
| **Granular** | Per-table or per-schema configuration | Pro/Enterprise |
| **Row and column security** (formerly sandboxing) | Row/column restrictions based on user attributes | Pro/Enterprise |
| **Impersonated** | Uses database roles for access control | Pro/Enterprise |
| **Blocked** | No access regardless of collection permissions | Pro/Enterprise |

### Create Queries Permissions

| Level | Access |
|---|---|
| **Query builder and native** | Full SQL and visual query access |
| **Query builder only** | Visual query creation only (no SQL) |
| **Granular** | Per-schema or per-table configuration |

**Critical**: If a group has Blocked or row and column security on any table, native query access is automatically disabled for that group on the entire database. This prevents SQL queries from bypassing row/column security.

### Collection Permissions

- Control viewing and curating existing questions, models, and dashboards
- Separate from data permissions (a user can see a dashboard but be blocked from its underlying data)
- Permissions are additive across groups

### Download Permissions

| Level | Max Rows |
|---|---|
| No downloads | 0 |
| Limited | 10,000 rows |
| Full | 1,000,000 rows |

Download limits are Pro/Enterprise and can be set per table or schema (Granular).

Native query downloads are capped at the lowest download level the group has on any table in the database.

### Additional Permission Types

- **Manage table metadata**: Control data model editing
- **Manage database**: Connection settings and schema syncing
- **Transform**: Control who manages database transforms (v59+)
- **Application permissions** (Pro/Enterprise): Settings, monitoring, and subscriptions/alerts access for non-admins
- **Snippet folder permissions**: Organize and restrict SQL snippet access
- **Notification permissions**: Dashboard subscription and alert access

---

## Caching Mechanics

### Cache Invalidation Policies

| Policy | How It Works | Plan |
|---|---|---|
| **Duration** | Cache for seconds, minutes, hours, or days | Pro/Enterprise |
| **Schedule** | Invalidate hourly, daily, weekly, or monthly | Pro/Enterprise |
| **Adaptive** | Duration = avg query execution time x configurable multiplier | All |
| **Don't cache** | Disable caching | All |

### Configuration Hierarchy

Priority (highest to lowest):
1. **Question-level** policy
2. **Dashboard-level** policy
3. **Database-level** policy
4. **Default site-wide** policy

Database, dashboard and question policies are Pro/Enterprise.

### Automatic Cache Refresh (Pro/Enterprise)

- Reruns queries immediately upon cache invalidation
- Ensures users always see cached results, never raw query execution
- **Incompatible with**: row/column security, connection impersonation, database routing

### Parameter Caching

Caches results for up to 10 most frequently used parameter value combinations during the caching period.

### Cache Storage

- **Self-hosted**: Stored in the application database
- **Metabase Cloud**: Stored on Metabase servers, in the region hosting your instance

### Model Persistence (to be deprecated; prefer Transforms)

- Stores model results as tables in the data warehouse
- Configured in Admin > Performance > Model persistence (preset interval or cron)
- PostgreSQL, MySQL, Redshift only; not with row/column security or impersonation
- Reduces query load on source databases
- Still supported in 66

---

## Database Connectivity

### Officially Supported Databases

Athena, BigQuery, ClickHouse, Databricks, Druid, MariaDB, MongoDB, MotherDuck, MySQL, Oracle, PostgreSQL, Presto, Redshift, Snowflake, SparkSQL, SQL Server, SQLite, Starburst, Vertica

H2 is not available as a data source.

### Community Drivers

Additional databases supported via community-maintained drivers (not officially supported by the Metabase team). Community drivers are available for self-hosted deployments only.

### Connection Security

| Feature | Description |
|---|---|
| **SSH Tunneling** | Connect through SSH bastion hosts for databases behind firewalls |
| **SSL/TLS** | Automatic SSL-first connection attempts; manual configuration available |
| **Truststores/Keystores** | Supported for PostgreSQL, Oracle, and other databases |
| **AWS IAM Authentication** | RDS and Aurora PostgreSQL/MySQL; Pro/Enterprise self-hosted |

### Connection Features

- **Writable connections**: Required for Transforms and inline data editing
- **Sync scheduling**: Configurable database schema synchronization
- **Scan scheduling**: Configurable field value scanning for filter suggestions
- **JSON unfolding**: Automatically extracts JSON keys into columns (can slow sync; disable if not needed)

---

## REST API

### Authentication

| Method | Header | Notes |
|---|---|---|
| **API Keys** | `x-api-key` | Preferred for programmatic access; permissions come from the assigned group |
| **Session Tokens** | `X-Metabase-Session` | From `POST /api/session`; expires; requires re-auth |

### Key Endpoint Categories

| Endpoint | Purpose |
|---|---|
| `/api/card` | Question/card CRUD (create, read, update, delete) |
| `/api/dashboard` | Dashboard management (create, update, add cards) |
| `/api/database` | Database connections (add, validate, sync) |
| `/api/user` | User management (CRUD, enable/disable) |
| `/api/permissions` | Group and permission management |
| `/api/collection` | Collection management |
| `/api/session` | Authentication and session management |

### API Characteristics

- Not versioned; endpoints rarely change and are almost never removed. Check the API changelog before upgrading; each instance serves its docs at `/api/docs`
- Complete REST interface for all major Metabase features
- **MCP server** at `/api/metabase-mcp` for AI clients (all plans; on by default)
- **Agent API** (`/api/agent`): deprecated in 66, off by default, removed in 67
- **Serialization** (Pro/Enterprise): `java -jar metabase.jar export <path>` / `import <path>`, or `POST /api/ee/serialization/export` and `/import` (the only route on Cloud). Users, groups, permissions, alerts and subscriptions are not exported

### Pre-warming Caches

Use the API to pre-warm caches before peak usage:
```bash
# Execute a question to populate its cache
curl -X POST https://metabase.example.com/api/card/123/query \
  -H "x-api-key: YOUR_API_KEY"
```
