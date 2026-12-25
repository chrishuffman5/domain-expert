---
name: graphql
description: "GraphQL covering schema design, type system, execution model, Apollo Server/Client, Federation 2.x, Relay, DataLoader, persisted queries, subscriptions, and performance optimization. Use for \"GraphQL\", \"Apollo Server\", \"Apollo Client\", \"Federation\", \"subgraph\", \"supergraph\", \"DataLoader\", \"N+1\", \"schema design\", \"SDL\", \"resolver\", \"mutation\", \"subscription\", \"Relay\", \"Strawberry\", \"Hot Chocolate\", \"Mercurius\", \"graphql-yoga\", \"persisted queries\", \"introspection\", \"GraphQL Codegen\", \"Pothos\", \"TypeGraphQL\". Do NOT use for framework-specific integration details (e.g. wiring a resolver into an existing Express or Django app) — use the relevant framework skill in the `backend` plugin for that."
license: MIT
---

# GraphQL

This skill covers GraphQL, the query language for APIs. GraphQL is spec-based; the current edition is September 2026. It has deep knowledge of:

- Type system (scalars, objects, interfaces, unions, enums, inputs)
- Execution model (parsing, validation, execution, null propagation)
- Schema design (schema-first vs code-first, Relay connections, input types)
- Server implementations (Apollo Server 6, Mercurius, graphql-yoga, Strawberry, Hot Chocolate)
- Apollo Client normalized cache, fetch policies, optimistic UI
- Federation 2.x (subgraphs, entity resolution, Rover CLI, Apollo Router)
- DataLoader pattern for N+1 prevention
- Subscriptions (WebSocket and SSE transport)
- Persisted queries, caching, and security hardening

## Current Versions (checked 2026-12-25)

| Component | Latest | Note |
|---|---|---|
| GraphQL specification | September 2026 | Follows September 2025 and October 2021 |
| GraphQL over HTTP | September 2026 release | Defines `application/graphql-response+json` and status codes |
| `graphql` (graphql-js) | 17.1.0 | Node 22, 24, 26+; v16 is still used by many libraries |
| `@apollo/server` | 6.0.1 | Node 22.18+, graphql 17.1+, ESM only. v5 ends 2027-06-10; v4 ended 2026-01-26 |
| `@apollo/client` | 4.3.12 | React hooks moved to `@apollo/client/react`; `rxjs` is a peer dependency |
| Federation / Apollo Router / Rover | 2.15 (LTS) / 2.19.2 / 1.1.0 | Router 2.16.0+ for federation 2.15 |
| `graphql-yoga` | 6.2.1 | Node 22.15+ |
| `mercurius` | 16.14.3 | Fastify 5 |
| Strawberry | 0.350.0 | Python 3.11+ |
| Hot Chocolate | 16.8.3 | |
| `graphql-ws` | 6.5.0 | WebSocket subscriptions |
| `dataloader` / `@pothos/core` / `@graphql-codegen/cli` | 2.2.3 / 4.18.2 / 8.0.0 | |

**What the recent spec editions added:** September 2025 brought OneOf input objects (`@oneOf`), schema coordinates, `@deprecated` on arguments and input fields, and descriptions on executable documents. September 2026 allows directives on directive definitions. `@defer` and `@stream` are in neither edition; support is library-specific.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Schema design / type system** -- Load `references/architecture.md` for type system, execution model, schema patterns
   - **Performance / best practices** -- Load `references/best-practices.md` for DataLoader, caching, Federation, security, error handling
   - **Troubleshooting / diagnostics** -- Load `references/diagnostics.md` for N+1 queries, validation errors, cache issues, subscription problems
   - **Cross-protocol comparison** -- Read the `overview` skill for GraphQL vs REST, gRPC, etc.

2. **Gather context** -- Server library, client library, schema approach (SDL vs code-first), federation vs monolith, client platform

3. **Analyze** -- Apply GraphQL-specific reasoning. Consider schema evolution, query complexity, resolver architecture, and caching implications.

4. **Recommend** -- Provide actionable guidance with SDL snippets, resolver examples, and server configuration.

5. **Verify** -- Suggest validation steps (introspection queries, GraphiQL or Apollo Sandbox, Rover schema checks).

## Core Architecture

### Type System

Six named type kinds: Scalar (Int, Float, String, Boolean, ID + custom), Object, Interface, Union, Enum, Input. Wrapping types: Non-Null (`!`) and List (`[]`). Non-null on arguments means required.

### Execution Model

1. **Lexing** -- query string tokenized
2. **Parsing** -- tokens parsed into AST
3. **Validation** -- AST validated against schema (field existence, type compatibility, argument types)
4. **Execution** -- resolver tree traversed; sibling query fields resolve concurrently; root mutation fields execute serially

### Resolver Signature

```js
function resolver(parent, args, context, info) { }
```

`parent`: resolved value of parent field. `args`: field arguments. `context`: shared per-request (DB, loaders, user). `info`: field name, return type, schema, path.

### Schema-First vs Code-First

| Approach | Advantages | Libraries |
|---|---|---|
| Schema-first (SDL) | Readable contract, federation-compatible | graphql-tools, Apollo Server |
| Code-first | Type safety, single source of truth | Pothos, TypeGraphQL (2.0 still a release candidate), Strawberry, Hot Chocolate. Nexus has had no release since 2022; avoid it for new work |

### Key Server Implementations

| Library | Language | Notes |
|---|---|---|
| Apollo Server 6 | Node.js | Rich plugin ecosystem, GraphOS integration |
| Mercurius | Node.js (Fastify) | Optional JIT compilation, built-in loaders |
| graphql-yoga | Node.js/Deno/Bun | Framework-agnostic, Fetch API, SSE subscriptions |
| Strawberry | Python | Type hints, FastAPI integration |
| Hot Chocolate | .NET | Source-generated types, EF Core projections |

Benchmark with your own schema. Published requests-per-second figures depend on the resolver work and rarely carry over.

## Anti-Patterns

1. **Not using DataLoader** -- Every list with related fields needs DataLoader. Without it, N items cause N database queries.
2. **Sharing DataLoader across requests** -- DataLoaders must be per-request. Sharing causes stale data and security leaks.
3. **No query depth/complexity limits** -- A single deeply-nested query can bring down the server. Set limits in production, and also cap aliases and batch size.
4. **Introspection enabled in production** -- Unless required for tooling, disable introspection to prevent schema exposure.
5. **Mutations without input types** -- Use `input CreatePostInput` instead of individual arguments. Cleaner, more evolvable.
6. **Removing fields without deprecation** -- Use `@deprecated(reason: "...")` with a 90-180 day migration period before removal.
7. **N+1 via nested pagination** -- Paginated connections inside lists are especially vulnerable. Batch at the DataLoader level.
8. **Returning raw database errors** -- Sanitize errors. Use `extensions.code` for machine-readable error classification.

## Official Vendor Sources
Cite and fetch only these domains for GraphQL; anything else needs owner vetting.
- Vendor: GraphQL Foundation (spec and learn docs); Apollo GraphQL for Apollo Server/Client/Router/Federation
- Domains: `graphql.org`, `spec.graphql.org`, `http-spec.graphql.org`, `www.graphql-js.org`, `github.com/graphql`, `www.apollographql.com`, `github.com/apollographql`
- Key pages: https://graphql.org/learn/security/, https://spec.graphql.org/, https://http-spec.graphql.org, https://www.apollographql.com/docs/apollo-server/migration, https://www.apollographql.com/docs/apollo-server/performance/apq
- Other server libraries (Mercurius, Yoga, Strawberry, Hot Chocolate): cite only their own official sites after confirming ownership.

## Post-Quantum Cryptography (PQC)

As of 2026-12, GraphQL has no PQC aspect of its own: key exchange is decided by the HTTPS/WSS terminator (gateway, router, proxy or the server runtime) and token signatures by the JWT library. ML-DSA for JOSE is standardized (RFC 9964, Proposed Standard, May 2026); library support is mostly unconfirmed.
- Always check both legs in federated setups (client to router, router to each subgraph); every subgraph hop is a separate TLS handshake.
- Always run subscriptions over `wss://` through the same PQ-capable terminator as queries.
- Keep JWTs short-lived and keys rotated via JWKS so a later ML-DSA switch is a key rollover. See the `rest` skill for terminator options and verification.
- Read `references/encryption.md` for storage (APQ/response caches, JWT keys) and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Type system, execution model, schema design, Relay connections, Federation 2.x architecture, subscription model, server implementations
- `references/best-practices.md` -- DataLoader pattern, caching (APQ, normalized cache), Federation best practices, security hardening, error handling, schema evolution, performance tuning
- `references/diagnostics.md` -- N+1 detection, validation errors, null propagation issues, cache problems, subscription failures, Federation composition errors
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions, sources

## Cross-References

- `overview` skill -- cross-protocol comparisons
- `websocket` skill -- WebSocket transport for GraphQL subscriptions

## Diagnostic Scripts

Ready-made endpoint-audit script (read-only introspection) in `scripts/`.

- `scripts/01-schema-introspection-audit.sh` -- Introspection exposure check and schema surface review
