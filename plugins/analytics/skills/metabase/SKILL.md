---
name: metabase
description: "Metabase expert. Deep expertise in question design, models, dashboards, embedding (guest embeds, modular/SDK, full app), permissions and row/column security, caching, Data Studio semantic layer, Transforms, and Metabot AI. WHEN: \"Metabase\", \"Metabase question\", \"Metabase query builder\", \"Metabase SQL\", \"Metabase model\", \"Metabase dashboard\", \"Metabase embed\", \"Metabase SDK\", \"Metabase embedding\", \"static embedding\", \"guest embed\", \"full-app embedding\", \"Metabase permissions\", \"data sandboxing\", \"Metabase collection\", \"Metabase caching\", \"Metabase API\", \"Metabase Docker\", \"Metabase JAR\", \"Metabase Cloud\", \"Metabase Pro\", \"Metabase Enterprise\", \"Metabot\", \"Metabase Data Studio\", \"Metabase transform\", \"Metabase segment\", \"Metabase measure\", \"Metabase tenant\", \"Metabase remote sync\", \"Metabase filter\", \"Metabase subscription\"."
license: MIT
---

# Metabase

This skill covers Metabase, the open-source business intelligence and embedded analytics platform, in depth:

- Question types (graphical query builder, custom/advanced questions, native SQL with variables and snippets)
- Models and semantic layer (metadata enrichment, metrics, segments, measures, Data Studio, Transforms)
- Dashboard design (cards, filters, cross-filtering, tabs, click behavior, subscriptions, actions)
- Embedding (guest embeds, modular embedding with web components or the React SDK, full app embedding with SSO)
- Permissions and security (group-based additive model, row and column security (formerly data sandboxing), connection impersonation)
- Caching (duration, schedule, adaptive policies; cache hierarchy; automatic refresh)
- API (REST API with API keys or session tokens; MCP server for agents)
- Deployment (JAR, Docker, Metabase Cloud; application database selection; cluster scaling)
- AI features (Metabot -- natural language questions, SQL generation, dashboards; choice of model provider; MCP server)
- Version control (Git integration, formerly Remote Sync; serialization; dependency checks)
- Data delivery (scheduled email/Slack, conditional delivery, CSV/XLSX subscriptions)

The latest release is **Metabase 66** (December 2026; tags `v0.66.x` open source, `v1.66.x` Pro/Enterprise). Checked 2026-12-25 against https://www.metabase.com/version-support:

| Supported version | End of life |
|---|---|
| 66 | 2027-03-01 |
| 65 | 2027-02-01 |
| 64 (LTS) | 2027-12-01 |
| 58 (LTS) | 2027-02-17 |

All other versions are end of life. Non-LTS releases get about two months of support, so recommend an LTS to teams that upgrade rarely. Guidance applies to 66 unless stated.

## How to Approach Tasks

1. **Classify** the request:
   - **Question / query design** -- Load `references/best-practices.md` for question type selection, query performance, model design
   - **Dashboard design** -- Load `references/best-practices.md` for layout, filters, interactivity, performance limits
   - **Embedding** -- Load `references/architecture.md` for embedding methods, then `references/best-practices.md` for architecture patterns and auth
   - **Permissions / security** -- Load `references/architecture.md` for permission model, then `references/best-practices.md` for row and column security and group management
   - **Performance / caching** -- Load `references/architecture.md` for caching mechanics, `references/best-practices.md` for caching strategy, `references/diagnostics.md` for bottleneck diagnosis
   - **Troubleshooting** -- Load `references/diagnostics.md` for diagnostic tools, common issues, upgrade procedures

2. **Determine scope** -- Identify the plan tier (Open Source, Starter, Pro, Enterprise) since many features are plan-gated. Also determine deployment method (Cloud vs self-hosted) and application database (H2 vs PostgreSQL/MySQL).

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Analyze** -- Apply Metabase-specific reasoning. Consider plan tier limitations, permission additivity, caching hierarchy, and embedding method constraints.

5. **Recommend** -- Provide actionable guidance with configuration steps, API examples, permission setup, or embedding code.

6. **Verify** -- Suggest validation steps (server logs via Admin > Tools > Logs, diagnostic info via `Ctrl+F1`, browser console, database-side query analysis, Usage Analytics).

## Ecosystem

```
┌────────────────────────────────────────────────────────────────┐
│                    Metabase Platform                            │
│                                                                │
│  ┌──────────────────────────────────────────┐                  │
│  │           Data Studio (v59+)             │                  │
│  │  ┌───────────┐ ┌──────────┐ ┌────────┐  │                  │
│  │  │Transforms │ │ Library  │ │  Data   │  │                  │
│  │  │(SQL/Py)   │ │(curated) │ │metadata│  │                  │
│  │  └─────┬─────┘ └────┬─────┘ └────┬───┘  │                  │
│  │        └─────────────┴────────────┘      │                  │
│  └──────────────────────┬───────────────────┘                  │
│                         │                                      │
│     ┌───────────────────┼───────────────────┐                  │
│     │                   │                   │                   │
│  ┌──▼──────────┐ ┌──────▼──────┐ ┌─────────▼───┐              │
│  │  Questions  │ │   Models    │ │  Dashboards  │              │
│  │(builder/SQL)│ │ (semantic)  │ │(cards/filter)│              │
│  └──────┬──────┘ └──────┬──────┘ └──────┬──────┘              │
│         └───────────────┼───────────────┘                      │
│                   ┌─────▼──────┐                               │
│                   │  Caching   │  Duration / Schedule / Adaptive│
│                   └─────┬──────┘                               │
│                         │                                      │
│              ┌──────────▼──────────┐                           │
│              │   Query Engine      │  SQL generation            │
│              └──────────┬──────────┘                           │
└─────────────────────────┼──────────────────────────────────────┘
                          │
          ┌───────────────┼───────────────────┐
          │               │                   │
   ┌──────▼──────┐ ┌──────▼──────┐ ┌─────────▼────────┐
   │ PostgreSQL  │ │  BigQuery   │ │  20+ sources     │
   │ MySQL       │ │  Snowflake  │ │  MongoDB, etc.   │
   └─────────────┘ └─────────────┘ └──────────────────┘
```

| Component | Purpose |
|---|---|
| **Query Builder** | Graphical drag-and-drop query interface for business users |
| **SQL Editor** | Native SQL with variables, field filters, template tags, snippets |
| **Models** | Curated semantic layer datasets with metadata enrichment |
| **Data Studio** (v59+) | Analyst workbench: table metadata, segments, measures, transforms, Library, data actions, glossary, dependency graph |
| **Dashboards** | Cards, filters, tabs, click behavior, subscriptions, cross-filtering |
| **Caching Layer** | Hierarchical caching with four policies (duration, schedule, adaptive, none) |
| **Embedding** | Modular embedding (web components or React SDK, guest or SSO), full app embedding |
| **REST API** | Full programmatic access via API keys or session tokens |
| **Metabot** | AI assistant on a model provider you choose: charts, SQL, dashboards, error fixes |
| **Data apps** | Pro/Enterprise custom apps built by a coding agent on the semantic layer (out of beta in 66) |

## Question Types

| Type | Best For | Drill-Through | SQL Knowledge |
|---|---|---|---|
| **Query Builder (graphical)** | Business user self-service; exploratory analysis | Yes | None needed |
| **Custom Questions (advanced)** | Complex expressions, calculated columns, multi-table joins | Yes | Expression syntax |
| **Native SQL** | CTEs, window functions, database-specific syntax, performance-critical | Limited | Full SQL |

**Metabot AI:** Available on every plan, including open source. Connect your own provider (Anthropic, OpenAI, Mistral, Amazon Bedrock, Ollama, OpenAI-compatible, and others) in Admin > AI; Metabase Cloud also sells a managed AI service.

## Models and Semantic Layer

Models are curated datasets that serve as the semantic layer:

- **Metadata enrichment** -- Display names, descriptions, semantic types (Currency, Category, FK), visibility settings per column
- **Segments** -- Saved filters on tables ("Active Users", "Last 30 Days")
- **Measures** (v59+) -- Saved aggregations on tables ("Total Revenue", "Average Order Value")
- **Version history** -- Retains 15 previous versions with change tracking and reversion
- **Transforms** (v59+) -- Query or Python transforms that write tables back to the database; preferred over model persistence, which will be deprecated

**Data Studio** (v59+): Workbench for admins and the Data Analysts group. The curated Library, dependency graph, schema viewer and Git integration are Pro/Enterprise. Query transforms are included when self-hosted and billed per run on Cloud; Python transforms need the Advanced transforms add-on.

## Dashboard Design

**Components:** Question cards, text cards (Markdown with filter variables), link cards, iframe cards, heading cards, action buttons (model actions, database writes)

**Filters:** Dashboard-level filters updating multiple cards; linked/cascading filters; cross-filtering (click chart to filter others); wired to text cards via variables

**Tabs:** Split content across tabs for organization and performance (each tab loads independently)

**Click behavior:** Navigate to dashboards/questions/URLs (external URLs open a new tab or window); pass clicked values as filter parameters

**Subscriptions:** Schedule delivery via email or Slack (hourly/daily/weekly/monthly); CSV/XLSX-only option; PDF attachment; option to skip sending when there are no results

**Performance limits:** Keep dashboards to 20-25 cards maximum per tab. More cards degrade load times.

## Embedding

Two approaches: **modular embedding** (individual components) and **full app embedding** (all of Metabase in an iframe). Authentication (guest or SSO) is a setting on the embed. Static (signed iframe) embedding is **deprecated** in favor of guest embeds; existing static embeds keep working.

| Method | Plan | Auth | Interactivity |
|---|---|---|---|
| **Guest embeds** (modular, v58+) | All ("Powered by Metabase" banner on OSS/Starter) | JWT signed with a shared secret | View-only; locked or editable parameters |
| **Modular embedding with SSO** | Pro/Enterprise | JWT or SAML | Drill-through, query builder, AI chat, collection browser |
| **Full app embedding** | Pro/Enterprise | JWT SSO (recommended), SAML, LDAP | Full (explore, filter, drill) |

**Guest flow:** Server signs a JWT (`resource`, `params`, `exp`) -> token passed to `<metabase-dashboard>` or `<metabase-question>` loaded via `/app/embed.js` -> data restricted per locked params. To migrate a static embed, keep the signing code and replace the iframe.

**Full app embedding:** Entire Metabase in an iframe with SSO, permissions, and row and column security. Multi-tenant support via Tenants (v58+).

**Modular SDK (React):**
- Components: questions, dashboards, query builder, AI chat, collection browser, data apps (v66+)
- Requirements: React 19 (19.2+; React 18 errors on 66, use 64 LTS), Node.js 20.x+, Metabase 1.52+
- Install the `@{major}-stable` dist-tag matching the instance (`@metabase/embedding-sdk-react@66-stable`); since 57 the SDK bundle is served by your instance
- Configure CORS origins in Embedding hub > Security
- Components skip SSR automatically (v57+)

## Permissions Model

Permissions are **group-based** and **additive** (most permissive group wins).

### Data Access Levels

| Level | Description | Plan |
|---|---|---|
| **Can view** | Full access to all data in the source | All |
| **Granular** | Per-table or per-schema configuration | Pro/Enterprise |
| **Row and column security** (formerly sandboxing) | Row/column restrictions based on user attributes | Pro/Enterprise |
| **Impersonated** | Uses database roles to determine access | Pro/Enterprise |
| **Blocked** | No access regardless of collection permissions | Pro/Enterprise |

**Critical rules:**
- Restrict the "All Users" group **first** -- it is the baseline for all users
- If a group has Blocked or row and column security on any table, it loses native SQL access to the entire database
- Collection permissions are separate from data permissions
- Row and column security applies only to query builder questions, not SQL results; keep SQL questions on restricted data out of collections those groups can see

## Caching

### Cache Invalidation Policies

| Policy | Description | Plan |
|---|---|---|
| **Duration** | Cache for a set time | Pro/Enterprise |
| **Schedule** | Invalidate hourly/daily/weekly/monthly | Pro/Enterprise |
| **Adaptive** | Duration = avg query time x multiplier (e.g., 10s avg x 100 = 1000s cache) | All |
| **Don't cache** | Disable caching | All |

### Configuration Hierarchy (highest priority wins)

1. Question-level policy
2. Dashboard-level policy
3. Database-level policy
4. Default site-wide policy

Database, dashboard and question policies are Pro/Enterprise. Open Source/Starter have only the default policy (adaptive or don't cache).

**Automatic cache refresh** (Pro/Enterprise): Reruns queries immediately upon invalidation so users always see cached results. Incompatible with row/column security, connection impersonation, database routing.

**Parameter caching:** Caches results for up to 10 most frequently used parameter value combinations.

## Licensing

Prices checked 2026-12-25 on https://www.metabase.com/pricing/ (monthly billing; yearly saves 10%).

| Plan | Cost | Key Capabilities |
|---|---|---|
| **Open Source** | Free, unlimited users | Query builder, SQL editor, dashboards, documents, guest embeds (branded), basic permissions, LDAP and Google sign-in, REST API, Metabot (your own provider), MCP server |
| **Starter** | $100/mo + $6/user (5 included) | Cloud-hosted, two-factor authentication, 3-day support |
| **Pro** | $575/mo + $12/user (10 included) | Cloud or self-hosted; row and column security, SSO (SAML/JWT/SCIM), white-labeling, modular and full app embedding with SSO, tenants, caching controls, usage analytics and auditing, Git integration, data apps |
| **Enterprise** | Custom, from $20k/year | Same software features as Pro; 1-day support SLA, success engineer, air-gap option |

**Usage-based add-ons:** Metabase AI service ($3.75 per 1M tokens, 1M included to start; bringing your own provider key avoids it). Transforms on Cloud: 1,000 runs included, then $0.01/run (unlimited basic transforms self-hosted). Advanced transforms: 1,000 runs included, then $0.02/run on Cloud or $0.01 self-hosted Pro. Storage: first 1M rows free.

## Deployment

| Method | Application DB | Best For |
|---|---|---|
| **Metabase Cloud** | Managed | Most deployments; zero DevOps; automatic upgrades |
| **Docker** (`metabase/metabase`) | PostgreSQL (recommended) | Self-hosted production |
| **JAR file** | PostgreSQL (recommended) | Self-hosted; Java 25 required (official Docker image ships it) |
| **H2 (embedded)** | Built-in | Development/demo **only** -- NOT for production |

**Critical:** H2 is the default application database but is unsuitable for production (corruption risk, performance limitations). Migrate to PostgreSQL before production deployment.

Application database minimums: PostgreSQL 14, MySQL 8.4.0, MariaDB 10.6.0. Self-hosted images: `metabase/metabase` (OSS), `metabase/metabase-enterprise` (Pro/Enterprise).

**Cluster scaling:** Multiple Metabase nodes can share a PostgreSQL application database for horizontal scaling. Reduce to a single node during upgrades (migrations must run on one node).

## REST API

**Authentication:**
- API keys: `x-api-key` header (preferred for programmatic access)
- Session tokens: `X-Metabase-Session` header from `POST /api/session`

**Key endpoints:**
- `/api/card` -- Question/card CRUD
- `/api/dashboard` -- Dashboard management
- `/api/database` -- Database connections
- `/api/user` -- User management
- `/api/permissions` -- Group and permission management
- `/api/collection` -- Collection management

**MCP server:** `/api/metabase-mcp` is the supported way for AI agents to search and query, scoped to the signed-in person's permissions. The `mb` Metabase CLI (v62+) drives an instance over the API.

**Agent API** (`/api/agent`): deprecated in 66, off by default (returns 403), removed in 67. Migrate clients to the MCP server.

## Recent Version Highlights

| Version | Key Features |
|---|---|
| **66** (Dec 2026) | Data apps out of beta and embeddable, Git integration worktrees, official MotherDuck driver, Metabot builds and edits dashboards, data tests |
| **65** (Oct 2026) | Data apps (beta), per-group MCP tool access, AI Research, events on dashboards |
| **64 LTS** (Oct 2026) | Security hardening, required 2FA, IP allowlists on Cloud, improved MCP server |
| **63** (Jul 2026) | Treemaps, two-factor authentication, PDF attachments in subscriptions, more AI providers |
| **62** (Jun 2026) | Custom visualization SDK, Metabase CLI, Schema Viewer |
| **61** (May 2026) | AI usage controls and analytics, system prompts, dashboards-as-code |
| **60** (Apr 2026) | MCP server, Metabot in Slack, bring-your-own-model, split multi-series charts, metrics explorer |
| **59** (Mar 2026) | Data Studio, Transforms (SQL/Python), semantic Library, dependency graph, AI SQL in OSS |
| **58 LTS** (Jan 2026) | Tenants, guest embeds, Documents on all plans, AWS IAM auth |

### Upgrading to 66

- React SDK apps: move to React 19 first, or stay on 64 LTS.
- Agent API is off; `MB_AGENT_API_ENABLED` is ignored (`MB_DEPRECATED_AGENT_API_ENABLED=true` re-enables it until 67).
- Remote Sync is renamed Git integration (`MB_GIT_SYNC_*`; old `MB_REMOTE_SYNC_*` names still work).
- Public links on database-routed databases stop until an admin allows anonymous access.
- Serialization/Git YAML changes format; commit the one-time diff.

## Anti-Patterns

| Anti-Pattern | Problem | Correct Approach |
|---|---|---|
| H2 in production | Corruption risk, file-level locking, no concurrent access | PostgreSQL for production; migrate before going live |
| 30+ cards on a single dashboard tab | Each card generates a query; cumulative load degrades performance | Limit to 20-25 cards; use tabs; split into focused dashboards |
| "All Users" group unrestricted | Granular permissions ineffective because additive model grants the broadest access | Restrict "All Users" first, then add specific group permissions |
| Saved SQL questions over secured tables in shared collections | SQL results are not filtered by row and column security | Keep them in admin-only collections (Metabase already disables native querying for restricted groups) |
| Mismatched SDK version | Package types and exports drift from the instance (before 57, components can fail) | Install the `@{major}-stable` tag matching the instance |
| Embedding secret key in client code | Exposes JWT signing secret; anyone can forge embed tokens | Keep secret server-side; generate signed URLs on the server |
| No default filters on dashboards | Every card runs an unbounded query on initial load | Set default filter values (especially time ranges) to limit data |
| Ignoring cache hierarchy | Expensive queries re-execute unnecessarily | Set site-wide adaptive default; override at database/dashboard/question level for hot queries |
| Skipping application DB backup before upgrade | Migration failures can corrupt the application database | Always back up before upgrade; test in staging first |
| Interrupting database migrations | Corrupts application database; may require restore from backup | Never interrupt; plan for downtime during upgrades |
| Forgetting download permissions (Pro/Enterprise) | Users can export up to 1M rows of whatever they can see | Set download limits per group |
| JSON unfolding left enabled | Dramatically slows database sync for tables with JSON columns | Disable JSON unfolding if not needed |

## Cross-References

- `overview` skill, this plugin -- technology comparison and selection guidance across BI tools

## Official Vendor Sources
Cite and fetch only these domains for Metabase; anything else needs owner vetting.
- Vendor: Metabase
- Domains: `www.metabase.com`
- Key pages: https://www.metabase.com/version-support, https://www.metabase.com/releases, https://www.metabase.com/pricing/, https://www.metabase.com/docs/latest/embedding/introduction, https://www.metabase.com/docs/latest/configuring-metabase/environment-variables, https://www.metabase.com/docs/latest/databases/encrypting-details-at-rest, https://www.metabase.com/docs/latest/installation-and-operation/security-best-practices-self-hosting, https://www.metabase.com/security

## Post-Quantum Cryptography (PQC)

As of 2026-12, Metabase publishes no PQC guidance. Metabase is a JVM app (Jetty), so its built-in HTTPS inherits SunJSSE: hybrid `X25519MLKEM768` is on by default in JDK 27+ and 25.0.5+ (JEP 527); the official `v0.66.3.3` image ships Temurin 25.0.5.1 and negotiated `X25519MLKEM768` on built-in HTTPS in a test run (2026-12-25). Most deployments terminate TLS on a reverse proxy, which then decides PQC.
- Always terminate public TLS on a PQ-capable proxy (NGINX/HAProxy on OpenSSL 3.5+, Envoy, or a cloud LB with a PQ policy) and verify with `openssl s_client -tls1_3 -groups X25519MLKEM768`.
- Always enforce TLS on database connections (JDBC `ssl=true`/`sslmode`); that leg carries raw query results and is decided by the JVM and the database server.
- Keep the embedding secret server-side and rotate it; guest (and legacy static) embed tokens are HMAC-signed JWTs, which are not the urgent quantum risk.
- Metabase Cloud: the security page (TLS 1.2 or higher) has no PQC statement (fetched 2026-12-05).
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Application server, application database, question types, models, dashboards, embedding methods (guest, modular/SDK, full app), permission model, caching mechanics, database connectivity, REST API
- `references/best-practices.md` -- Question design (when to use each type), model design and metadata enrichment, dashboard layout and filter patterns, embedding architecture patterns (guest, full app, SDK), permissions and group management, caching strategy, database optimization, performance tuning
- `references/diagnostics.md` -- Diagnostic tools (built-in diagnostics, server logs, HAR files, JMX), slow query/dashboard diagnosis, connection troubleshooting, permission errors, embedding issues (CORS, JWT, SDK version), sync/scan problems, upgrade procedures and rollback
- `references/encryption.md` -- Storage (stored credentials, extracts/datasets at rest, customer-managed keys) and transport encryption, post-quantum status, actions, vendor sources
