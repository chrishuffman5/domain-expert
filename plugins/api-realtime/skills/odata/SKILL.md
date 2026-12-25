---
name: odata
description: "OData 4.x covering Entity Data Model, system query options ($filter, $select, $expand, $orderby, $apply), CSDL metadata, batch requests, functions/actions, and Microsoft/SAP ecosystem integration. Use for \"OData\", \"$filter\", \"$select\", \"$expand\", \"$orderby\", \"$apply\", \"$count\", \"$search\", \"$batch\", \"EDM\", \"CSDL\", \"$metadata\", \"OData query\", \"lambda operator\", \"any\", \"all\", \"navigation property\", \"deep insert\", \"Power BI OData\", \"SAP OData\", \"OData action\", \"OData function\"."
license: MIT
---

# OData 4.x

This skill covers OData (Open Data Protocol), the OASIS standard for RESTful data services. The current OASIS Standard is OData 4.01 (2020). OData 4.02 is a Committee Specification (20 October 2026), not yet an OASIS Standard. It has deep knowledge of:

- Entity Data Model (EDM): entity types, complex types, navigation properties, inheritance
- System query options: `$filter`, `$select`, `$expand`, `$orderby`, `$top`, `$skip`, `$count`, `$search`, `$apply`, `$format`
- CSDL metadata document (`$metadata`) and service document
- CRUD operations, deep insert, upsert
- Functions (side-effect-free) and Actions (side effects)
- Batch requests (`$batch` -- multipart and JSON formats)
- Lambda operators (`any`, `all`) for collection filtering
- Data aggregation via `$apply` (groupby, aggregate, filter, compute)
- Microsoft ecosystem: Azure, SharePoint, Dynamics 365, Power Platform
- SAP ecosystem: SAP Gateway, RAP and CAP, S/4HANA OData APIs

## Current Versions (checked 2026-12-25)

| Component | Latest | Note |
|---|---|---|
| OData protocol | 4.01 (OASIS Standard) | Build against 4.01; many services still speak 4.0 |
| OData 4.02 | Committee Specification 01, 2026-10-20 | Clarifications and small additions; check server support first |
| `Microsoft.AspNetCore.OData` | 9.7.1 | 10.0.0 is in preview |
| `Microsoft.OData.Core` | 9.1.2 | |
| `Microsoft.OData.ModelBuilder` | 2.0.0 | |

OData V2 and V3 use different literal and payload formats (`datetime'...'`, `guid'...'`, `d` wrappers). SAP Gateway V2 services and older SharePoint endpoints still use them, so check the version in `$metadata` before you write a query.

## How to Approach Tasks

1. **Classify** the request:
   - **Data model / schema design** -- Load `references/architecture.md` for EDM, CSDL, entity/complex types, navigation properties
   - **Query design / best practices** -- Load `references/best-practices.md` for query options, aggregation, batch, performance
   - **Troubleshooting / diagnostics** -- Load `references/diagnostics.md` for query errors, metadata issues, batch failures
   - **Cross-protocol comparison** -- Read the `overview` skill

2. **Gather context** -- OData version (4.0 vs 4.01), server framework (.NET, SAP, Java), consumer tooling (Power BI, Excel, custom client)

3. **Analyze** -- Apply OData-specific reasoning: query option composition, metadata-driven client generation, aggregation pipeline design.

4. **Recommend** -- Provide URL examples, CSDL snippets, and server configuration.

## Core Architecture

### Entity Data Model

**Entity Type**: structured type with a key (like a database table row). **Complex Type**: structured type without a key (embedded value). **Entity Set**: collection of entities (addressable via URL). **Singleton**: single entity instance.

### System Query Options

| Option | Purpose | Example |
|---|---|---|
| `$filter` | Filter by boolean expression | `$filter=Price gt 20` |
| `$select` | Return only specified properties | `$select=Name,Price` |
| `$expand` | Include related entities inline | `$expand=Items($select=Name)` |
| `$orderby` | Sort results | `$orderby=Price desc` |
| `$top` / `$skip` | Pagination | `$top=10&$skip=20` |
| `$count` | Include total count | `$count=true` |
| `$search` | Full-text search | `$search=widget` |
| `$apply` | Aggregation pipeline | `$apply=groupby((Category),aggregate($count as Count))` |

### Lambda Operators

`any` (at least one element matches) and `all` (every element matches):
```
$filter=Tags/any(t: contains(t, 'sale'))
$filter=Reviews/all(r: r/Rating ge 4)
```

### Metadata

`$metadata` endpoint exposes full schema as CSDL. Consumer tooling generates clients from this.

## Anti-Patterns

1. **No `$select` on large entity types** -- Returning every column when the client needs three. Always encourage `$select`.
2. **Unbounded `$expand`** -- `$expand=*` without limits can generate enormous responses. Restrict expansion depth.
3. **`$skip` on large datasets** -- Offset pagination degrades on large tables. Use server-driven paging with `@odata.nextLink`.
4. **Ignoring `@odata.nextLink`** -- Server-side paging is mandatory for large result sets. Clients must follow `@odata.nextLink`.
5. **Batch without changesets for atomic operations** -- Related modifications must be in a changeset for atomicity.
6. **Actions when Functions suffice** -- Side-effect-free operations should be Functions (GET), not Actions (POST).
7. **Open types without validation** -- Open types accept any property. Validate dynamic properties server-side.

## Official Vendor Sources
Cite and fetch only these domains for OData; anything else needs owner vetting.
- Vendor: OASIS OData TC (standard); Microsoft (ASP.NET Core OData, Microsoft Graph)
- Domains: `docs.oasis-open.org`, `www.oasis-open.org`, `www.odata.org`, `learn.microsoft.com`, `github.com/OData`
- Key pages: https://docs.oasis-open.org/odata/odata/v4.01/odata-v4.01-part1-protocol.html, https://docs.oasis-open.org/odata/odata/v4.02/odata-v4.02-part1-protocol.html, https://learn.microsoft.com/en-us/aspnet/core/security/enforcing-ssl
- SAP OData: cite SAP's own documentation only (`help.sap.com`, `cap.cloud.sap`).

## Post-Quantum Cryptography (PQC)

As of 2026-12, OData has no PQC aspect of its own; key exchange is decided by the HTTPS terminator (IIS/Kestrel on Windows SChannel, hybrid groups off by default; SAP or cloud gateways per vendor) and token signatures by the OAuth/JWT stack. ML-DSA for JOSE is standardized (RFC 9964, Proposed Standard, May 2026); library support is mostly unconfirmed.
- Always treat bulk `$batch` and Power BI/Excel OData feeds as high-value harvest-now-decrypt-later targets; put them behind a PQ-capable terminator.
- Always verify with `openssl s_client -tls1_3 -groups X25519MLKEM768`. See the `rest` skill for terminator options.
- Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- EDM, CSDL, entity/complex types, navigation properties, inheritance, URL structure, metadata
- `references/best-practices.md` -- Query composition, $apply aggregation, batch requests, functions/actions, deep insert, performance, versioning
- `references/diagnostics.md` -- Query syntax errors, $filter issues, $expand failures, batch errors, metadata problems, performance
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions, sources

## Cross-References

- `overview` skill -- OData vs REST/GraphQL comparisons
- `rest` skill -- REST design principles (OData builds on REST)
