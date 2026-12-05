# GraphQL Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

GraphQL (the spec) stores nothing; the server library and gateway do. Sensitive state the GraphQL layer holds:
- **Persisted queries / trusted documents.** Apollo Server stores its APQ registry "within its local in-memory cache" by default, with no TTL on the in-memory store; `persistedQueries: { cache, ttl }` or the top-level `cache` option moves it to an external `KeyValueCache` (Redis, Memcached). Any client can register an APQ entry, so APQ is a bandwidth feature, not an allowlist. Trusted documents (an operation allowlist by document ID) are the security control; graphql.org notes they "can't be used for public APIs".
- **Response caches** (`@apollo/server-plugin-response-cache`, CDN-cached GET/APQ responses). graphql.org: if using HTTP caching, "ensure sensitive data is cached privately (or not at all)". Mark per-user fields `@cacheControl(scope: PRIVATE)` or `maxAge: 0`.
- **External cache backends** (Redis, Memcached) carry the persisted-query registry and cached responses: encryption at rest and in transit is that backend's setting (see the database plugin's `redis` / `memcached` skills).
- **JWT signing/verification keys** for the auth context: keep private keys in KMS/HSM and publish a JWKS; GraphQL never needs the private key.
- Client side: Apollo Client's normalized cache is in memory; persisting it (e.g. to localStorage) stores response data unencrypted on the device.

## Transport encryption

- graphql.org: "use HTTPS to encrypt data" and set request timeouts. TLS versions, ciphers and key exchange are not specified by GraphQL; the HTTPS/WSS terminator (Apollo Router/Gateway, reverse proxy, cloud LB or the Node/.NET/Python runtime) decides them.
- Federation: client to router and router to each subgraph are separate TLS legs; require HTTPS on subgraph URLs (`http://` subgraphs in examples are dev-only).
- Subscriptions: `wss://` (graphql-ws) or SSE over HTTPS through the same terminator as queries.

## Post-quantum status

- No PQC aspect in GraphQL itself or in the graphql.org / Apollo pages read. Hybrid ML-KEM depends on the terminator: Node 22.20.0+ bundles OpenSSL 3.5.2 (hybrid by default); .NET on Windows SChannel has hybrid groups off by default.
- Token signatures: ML-DSA for JOSE is RFC 9964 (Proposed Standard, May 2026; `ML-DSA-44/65/87`); GraphQL server/JWT library support [UNVERIFIED].

## Actions

1. Enforce HTTPS/WSS on every leg, including router-to-subgraph; terminate on a TLS 1.3 stack with `X25519MLKEM768` available.
2. Use trusted documents for first-party APIs; do not treat APQ as an allowlist.
3. Never cache per-user responses in shared caches; enable TLS and at-rest encryption on Redis/Memcached APQ/response caches.
4. Keep JWT keys in KMS/HSM with JWKS rotation so an ML-DSA move is a key rollover.

## Verification gaps

- Apollo docs do not state in-memory cache size or eviction policy. Other server libraries (Mercurius, Yoga, Strawberry, Hot Chocolate) were not checked this round.

## Sources

- https://graphql.org/learn/security/ (fetched 2026-12-05)
- https://www.apollographql.com/docs/apollo-server/performance/apq (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05) - Node runtime that Apollo Server embeds
- https://www.rfc-editor.org/info/rfc9964/ (fetched 2026-12-05)
