# GraphQL Best Practices

## DataLoader Pattern

### The N+1 Problem

When a list resolver returns N items and each item's field triggers an individual database query:
```js
// Naive — N+1 queries
const resolvers = { Post: { author: (post) => db.users.findById(post.authorId) } };
```

### DataLoader Solution

DataLoader batches multiple `.load(key)` calls within a single event loop tick:
```js
import DataLoader from 'dataloader';

function createLoaders(db) {
  return {
    users: new DataLoader(async (ids) => {
      const users = await db.users.findByIds(ids);
      const byId = new Map(users.map(u => [u.id, u]));
      return ids.map(id => byId.get(id) ?? null);
    }),
  };
}
```

### DataLoader Rules

- Batch function receives array of keys, must return array of same length in same order
- Missing records must return `null` (not omit) -- mismatch fails entire batch
- Cache is per-DataLoader instance (per-request scoped)
- Never share DataLoader across requests -- stale data and security risks

### Per-Request Pattern

```js
const server = new ApolloServer({ typeDefs, resolvers });
await startStandaloneServer(server, {
  context: async ({ req }) => ({
    db,
    loaders: createLoaders(db),
    user: await verifyToken(req.headers.authorization),
  }),
});
```

Since Apollo Server 4, `context` belongs to `startStandaloneServer` or `expressMiddleware`. Passing it to the `ApolloServer` constructor does nothing.

### DataLoader Options

```js
new DataLoader(batchFn, {
  cache: true,        // default; set false for write-heavy scenarios
  maxBatchSize: 100,  // limit batch size
});
```

## Caching

### Automatic Persisted Queries (APQ)

Client sends hash first; server returns `PersistedQueryNotFound` if unknown; client resends full query with hash; server stores mapping.

```json
{"extensions": {"persistedQuery": {"version": 1, "sha256Hash": "abc123..."}}}
```

Benefits: reduced request payload; subsequent requests use hash via GET (CDN-cacheable).

### Trusted Documents (Persisted Query Lists)

Pre-registered allowlist of operations, usually generated at client build time. Only registered operations execute. This is the strongest protection for an API that serves only your own clients. APQ is not an allowlist: any client can register a query, so it saves bandwidth but adds no security. GraphOS Router enforces safelisting through persisted query lists.

### Apollo Client Normalized Cache

Objects stored by `__typename:id`. Queries read from cache by following references:

```js
const client = new ApolloClient({
  cache: new InMemoryCache({
    typePolicies: {
      User: { keyFields: ['id'] },
      Post: { keyFields: ['id', 'version'] },
    },
  }),
});
```

### Fetch Policies

- `cache-first` (default): serve from cache, fetch on miss
- `cache-and-network`: serve cache immediately, also fetch to update
- `network-only`: always fetch, write to cache
- `no-cache`: always fetch, do not write to cache
- `cache-only`: never fetch; returns partial or no data on a miss

### Optimistic UI

In Apollo Client 4, import React hooks from `@apollo/client/react` instead of `@apollo/client`.

```js
const [updateUser] = useMutation(UPDATE_USER, {
  optimisticResponse: { updateUser: { __typename: 'User', id: userId, name: newName } },
});
```

## Federation Best Practices

### Subgraph Ownership

In Federation 2 any subgraph can contribute fields to an entity: it declares the type with the same `@key` and adds its fields. No `extend type` and no `@external` key field are needed; that was Federation 1. Give each *field* one owning subgraph, use `@shareable` when several resolve it, and `@external` only for fields named in `@requires` or `@provides`.

### Schema Checks in CI

```bash
rover subgraph check my-graph@current --schema ./schema.graphql --name users
```

Detects breaking changes before deployment. Run on every PR.

### Entity Resolution Performance

Keep `__resolveReference` lightweight. If it requires multiple DB queries, use DataLoader:
```js
User: {
  __resolveReference(ref, ctx) { return ctx.loaders.users.load(ref.id); },
}
```

### Composition Configuration

```yaml
federation_version: =2.15.0  # pin the exact composition version you tested; check the latest patch
subgraphs:
  users:
    routing_url: http://users-service/graphql
    schema:
      file: ./users.graphql
```

## Security Hardening

### Disable Introspection in Production

```js
new ApolloServer({ introspection: process.env.NODE_ENV !== 'production' });
```

### Query Depth Limiting

Prefer what your server maintains:

- GraphOS Router: `max_depth`, `max_height`, `max_aliases` and `max_root_fields` under `limits.router` in `router.yaml`. These need a GraphOS licence; `max_recursive_selections` does not
- Apollo Server: `maxRecursiveSelections: true` stops fragment bombs (off by default); add a depth rule yourself
- Strawberry: `QueryDepthLimiter` extension; Mercurius: `queryDepth` option; Hot Chocolate: built-in depth and cost limits

For graphql-js servers, `@escape.tech/graphql-armor` bundles depth, alias and cost rules. The older `graphql-depth-limit` package (last release 2017) is unmaintained; check graphql 17 support before you use it or any other rule package.

### Query Complexity Analysis

Assign cost to each field. Reject queries exceeding threshold:
```js
import { createComplexityRule, simpleEstimator } from 'graphql-query-complexity';
const rule = createComplexityRule({
  maximumComplexity: 1000,
  variables: request.variables ?? {}, // from the current request
  estimators: [simpleEstimator({ defaultComplexity: 1 })],
});
```

Build the rule per request, because the cost can depend on variables such as `first: $n`.

`graphql-validation-complexity` has had no release since 2020; do not start with it.

### Input Validation

Validate arguments in resolvers. Use custom scalars for type enforcement (`EmailAddress`, `NonNegativeInt`).

### Rate Limiting

Request count alone is insufficient for GraphQL. Use complexity-based rate limiting: parse query, calculate complexity score per field, reject above threshold.

## Error Handling

### Error Response Format

```json
{
  "data": {"user": null},
  "errors": [{
    "message": "User not found",
    "locations": [{"line": 2, "column": 3}],
    "path": ["user"],
    "extensions": {"code": "USER_NOT_FOUND", "status": 404}
  }]
}
```

### HTTP Status Codes

The GraphQL over HTTP specification ties the status code to the response media type:

| Case | `application/graphql-response+json` | `application/json` (legacy) |
|---|---|---|
| Parse, validation or variable error (no `data`) | 4xx | Often 200 |
| Executed, with or without field errors | 2xx | 200 |
| Server failure before execution | 5xx | 5xx |

Clients should send `Accept: application/graphql-response+json, application/json;q=0.9` and still read `errors` on a 2xx response. Apollo Server returns 400 for parse, validation and variable errors.

### Error Classification with extensions.code

Use `extensions.code` for machine-readable error types: `BAD_USER_INPUT`, `UNAUTHENTICATED`, `FORBIDDEN`, `NOT_FOUND`, `INTERNAL_SERVER_ERROR`.

### Partial Data Return

GraphQL can return both `data` and `errors` simultaneously. A failed field returns null while other fields succeed. Design schemas to handle this gracefully.

### Never Expose Internal Errors

```js
const server = new ApolloServer({
  formatError: (err) => {
    if (err.extensions?.code === 'INTERNAL_SERVER_ERROR') {
      return { message: 'Internal server error', extensions: { code: 'INTERNAL_SERVER_ERROR' } };
    }
    return err;
  },
});
```

## Schema Evolution

### Non-Breaking Changes

- Adding fields and types
- Making required arguments optional
- Adding optional arguments

### Potentially Breaking Changes

- Adding an enum value, a union member or an interface implementation: old clients can receive a value they do not handle. Ask clients to code a default case first.
- Adding a default value to an argument

### Breaking Changes (Avoid or Deprecate)

- Removing fields: use `@deprecated(reason: "Use newField instead")` for 90-180 days
- Changing field types
- Changing argument types
- Making optional arguments required, or adding a required argument
- Making a non-null output field nullable

### Deprecation Tracking

Monitor deprecated field usage:
```js
const myPlugin = {
  async requestDidStart() {
    return {
      async executionDidStart() {
        return { willResolveField({ info }) {
          if (info.parentType.getFields()[info.fieldName]?.deprecationReason) {
            trackDeprecatedUsage(info.parentType.name, info.fieldName);
          }
        }};
      },
    };
  },
};
```

## Performance Tuning

### JIT Compilation (Mercurius)

```js
fastify.register(mercurius, { jit: 1 }); // enable after 1st request
```

Helps most when execution overhead dominates, for example large lists with cheap resolvers. It does little when resolvers wait for I/O. Measure before and after.

### Response Caching

```js
import responseCachePlugin from '@apollo/server-plugin-response-cache';
const server = new ApolloServer({
  plugins: [responseCachePlugin({
    sessionId: async ({ request }) => request.http.headers.get('authorization') ?? null, // required to cache PRIVATE data
  })],
});
```

### Field-Level Cache Hints

```graphql
type User @cacheControl(maxAge: 3600, scope: PRIVATE) {
  id: ID!
  name: String! @cacheControl(maxAge: 86400, scope: PRIVATE)
  email: String! @cacheControl(maxAge: 0, scope: PRIVATE)
}
```

Always state `scope`. Apollo Server 6 rejects a schema that leaves it out, because the implicit default was `PUBLIC`.

### Batched Queries

Apollo Client supports query batching (`BatchHttpLink`) -- multiple queries in one HTTP request. Apollo Server rejects batches unless you set `allowBatchedHttpRequests: true`; cap the batch size when you do. Reduces connection overhead but increases response latency (waits for slowest query).

### Projection and Filtering (Hot Chocolate)

```csharp
[UseProjection]
[UseFiltering]
[UseSorting]
public IQueryable<Post> GetPosts(AppDbContext db) => db.Posts;
```

Translates GraphQL queries to efficient SQL (only selects requested columns). The attribute order matters: paging, projection, filtering, sorting. Current versions inject registered services without `[Service]`.
