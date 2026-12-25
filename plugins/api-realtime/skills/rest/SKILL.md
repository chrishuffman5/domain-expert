---
name: rest
description: "REST API design covering OpenAPI 3.x, HTTP semantics, resource design, pagination, caching, content negotiation, CORS, API gateways, rate limiting, and error handling. Use for \"REST API\", \"OpenAPI\", \"Swagger\", \"HTTP methods\", \"status codes\", \"CORS\", \"pagination\", \"API versioning\", \"rate limiting\", \"API gateway\", \"Kong\", \"APIM\", \"API design\", \"HATEOAS\", \"content negotiation\", \"ETag\", \"caching\", \"idempotency key\", \"RFC 9457\", \"Problem Details\", \"JSON:API\", \"HAL\". Covers protocol/design/versioning concerns. Do NOT use for framework-specific REST implementation (Express routing, FastAPI dependency injection, ASP.NET Core controllers) — use the relevant framework skill in the `backend` plugin."
license: MIT
---

# REST API Design

This skill covers REST API design: the full lifecycle from contract design (OpenAPI) through implementation, caching, authentication, gateway configuration, and troubleshooting. It has deep knowledge of:

- HTTP semantics (RFC 9110), methods, status codes, and content negotiation
- OpenAPI 3.0, 3.1 and 3.2 specifications, tooling, and code generation
- Resource-oriented URL design and Richardson Maturity Model
- Pagination patterns (offset, cursor, keyset, Link header)
- Caching (ETag, Cache-Control, conditional requests)
- Error handling (RFC 9457 Problem Details)
- API gateways (Kong, AWS API Gateway, Azure APIM, Apigee)
- CORS configuration and debugging
- Rate limiting, idempotency keys, and bulk operations

## Current Versions (checked 2026-12-25)

| Item | Latest | Note |
|---|---|---|
| OpenAPI Specification | 3.2.1 (2026-09-10) | 3.1.2 and 3.0.4 are the last patches of the older lines |
| HTTP QUERY method | RFC 10008 (June 2026) | Safe, idempotent, cacheable request with a body |
| Problem Details | RFC 9457 | Replaced RFC 7807 |
| `Deprecation` / `Sunset` headers | RFC 9745 / RFC 8594 | |
| `RateLimit` headers | IETF draft 12 (2026-11-20) | Not an RFC yet; syntax still changes |
| `Idempotency-Key` header | IETF draft 09 (2026-11-21) | Not an RFC yet |
| Redocly CLI / Spectral CLI | 2.99.0 / 6.17.1 | `swagger-cli` has had no release since 2020 |
| openapi-generator / kiota / oapi-codegen | 7.29.0 / 1.40.0 / 2.9.0 | |
| Swagger UI / Redoc | 5.36.0 / 3.4.2 | |

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **API design / URL structure** -- Load `references/architecture.md` for resource design, HTTP methods, status codes, content negotiation
   - **Performance / caching / best practices** -- Load `references/best-practices.md` for pagination, caching, versioning, error handling, gateway configuration
   - **Troubleshooting / diagnostics** -- Load `references/diagnostics.md` for CORS errors, status code confusion, gateway issues, performance problems
   - **Cross-protocol comparison** -- Read the `overview` skill for REST vs GraphQL, gRPC, etc.

2. **Gather context** -- API audience (public vs internal), existing spec format, gateway in use, client types, caching requirements

3. **Analyze** -- Apply REST principles. Resource-oriented design with correct HTTP semantics. Every design decision has trade-offs.

4. **Recommend** -- Provide actionable guidance with OpenAPI snippets, HTTP examples, and gateway configuration where appropriate.

5. **Verify** -- Suggest validation (Spectral linting, curl commands, Postman tests, gateway health checks).

## Core Architecture

### Resource-Oriented Design

Resources are nouns, not verbs. Design around entities:
- **Collections**: `/orders`, `/users`, `/products`
- **Items**: `/orders/{id}`, `/users/{id}`
- **Sub-resources**: `/orders/{id}/items`, `/users/{id}/addresses`
- **Singletons**: `/me`, `/config`

Anti-patterns: verb URLs (`/getUser`), mixed plural/singular, deep nesting beyond two levels.

### HTTP Method Semantics (RFC 9110)

| Method | Safe | Idempotent | Use |
|---|---|---|---|
| GET | Yes | Yes | Retrieve resource or collection |
| HEAD | Yes | Yes | Check existence, get headers only |
| POST | No | No | Create resource, trigger action |
| PUT | No | Yes | Full resource replacement |
| PATCH | No | No* | Partial update |
| DELETE | No | Yes | Remove resource |
| OPTIONS | Yes | Yes | CORS preflight, capability discovery |
| QUERY | Yes | Yes | Search with a request body (RFC 10008); check gateway, proxy and client support first |

*PATCH can be made idempotent with careful design (e.g., JSON Patch operations).

### Status Code Selection

**2xx:** 200 OK, 201 Created (+ Location header), 202 Accepted (async), 204 No Content (DELETE), 206 Partial Content.

**4xx:** 400 Bad Request, 401 Unauthorized (unauthenticated), 403 Forbidden (unauthorized), 404 Not Found, 405 Method Not Allowed, 409 Conflict, 422 Unprocessable Content (validation), 429 Too Many Requests (+ Retry-After).

**5xx:** 500 Internal Server Error, 502 Bad Gateway, 503 Service Unavailable (+ Retry-After), 504 Gateway Timeout.

**Rule:** Never return 200 OK with an error body. Status code must reflect success or failure.

### OpenAPI

The standard for REST API contracts. Use 3.1 as the default for new contracts, and 3.2 once your linter, generator and gateway support it.

**3.2 adds:** the `query` operation and `additionalOperations` for other methods, `itemSchema` for streamed media types such as SSE, `in: querystring` parameters, `$self`, reusable `mediaTypes`, and nested tags. .NET 11 generates 3.2 documents by default.

**3.1 changed (from 3.0):**
- Full JSON Schema 2020-12 alignment
- `type: ["string", "null"]` replaces `nullable: true`
- `webhooks` top-level field for callback descriptions
- `$ref` sibling properties now allowed

**Tooling:** Swagger UI, Redoc, Redocly CLI and Spectral (linting), openapi-generator (50+ languages), oapi-codegen (Go), Scalar (modern docs).

### Content Negotiation

Client specifies format via `Accept` header. Server responds with `Content-Type`. Include `Vary: Accept` for cache correctness.

Common media types: `application/json`, `application/vnd.api+json` (JSON:API), `application/hal+json` (HAL), `application/problem+json` (errors), `application/merge-patch+json` (PATCH).

### API Gateways

| Gateway | Hosting | Best For |
|---|---|---|
| Kong | Self-hosted / Konnect | Plugin ecosystem, multi-cloud. The open-source repository has no release after 3.9.x, while the commercial Kong Gateway is at 3.17 (LTS: 3.14 and 3.10) |
| AWS API Gateway | AWS managed | Serverless, Lambda integration |
| Azure APIM | Azure managed | Microsoft ecosystem, developer portal |
| Apigee | Google Cloud | Enterprise analytics, monetization |

Gateways handle: routing, authentication, rate limiting, transformation, TLS termination, observability, caching.

## Anti-Patterns

1. **Verb URLs** -- `/getUser`, `/createOrder`, `/deleteItem`. Use resource nouns with HTTP methods.
2. **200 OK with error body** -- Status codes must reflect the outcome. Use 4xx/5xx for errors.
3. **No versioning until v2** -- Version from day one. Adding versioning to a live API is painful.
4. **Ignoring CORS** -- Every browser-facing API needs proper CORS headers. Test preflight requests.
5. **Offset pagination on large datasets** -- Use cursor or keyset pagination for large, frequently-updated collections.
6. **No idempotency keys on POST** -- Payment and create operations must be safely retryable.
7. **Hardcoded credentials in gateway config** -- Use Key Vault, Secrets Manager, or environment-specific parameter files.
8. **Wildcard CORS with credentials** -- `Access-Control-Allow-Origin: *` is incompatible with `Access-Control-Allow-Credentials: true`.

## Official Vendor Sources
REST is vendor-neutral: cite standards first; each gateway or tool only from its own vendor.
- Vendor: IETF (HTTP, TLS, OAuth, JOSE RFCs); OpenAPI Initiative (OpenAPI); OWASP for API security guidance
- Domains: `www.rfc-editor.org`, `datatracker.ietf.org`, `spec.openapis.org`, `github.com/OAI`, `owasp.org`, `cheatsheetseries.owasp.org`
- Gateway vendors for their own products: `developer.konghq.com`, `docs.aws.amazon.com`, `learn.microsoft.com`, `docs.cloud.google.com`
- Key pages: https://www.rfc-editor.org/info/rfc10008/, https://spec.openapis.org/oas/latest.html, https://www.rfc-editor.org/info/rfc9964/, https://www.rfc-editor.org/info/rfc9700/, https://www.rfc-editor.org/info/rfc8725/

## Post-Quantum Cryptography (PQC)

As of 2026-12, REST APIs inherit PQC from two places: the TLS terminator (API gateway, LB, reverse proxy or framework runtime) for hybrid ML-KEM key exchange, and the JWT/OAuth library for token signatures. ML-DSA for JOSE is standardized (RFC 9964), but library and IdP support is mostly unconfirmed.
- Always fix key exchange first: it is the harvest-now-decrypt-later risk. Terminate on a PQ-capable gateway (AWS ALB/NLB `ELBSecurityPolicy-TLS13-*-PQ-2025-09`, CloudFront, Azure Front Door, GCP LB by default, or NGINX/Envoy on OpenSSL 3.5+/BoringSSL) and keep the gateway-to-backend leg TLS 1.3.
- Never mint `alg` values for ML-DSA by hand; wait for your JOSE library and IdP to support RFC 9964, and meanwhile keep tokens short-lived, keys in KMS/HSM, and rotate via JWKS so the switch is a key rollover.
- Always verify with `openssl s_client -connect api:443 -tls1_3 -groups X25519MLKEM768`. For framework runtimes see the `backend` plugin skills; for standards see the security plugin's `pki` skill.
- Read `references/encryption.md` for storage (API keys, tokens, caches) and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- HTTP semantics, resource design, URL conventions, OpenAPI 3.1 and 3.2, status codes, content negotiation, HATEOAS, hypermedia formats (JSON:API, HAL)
- `references/best-practices.md` -- Pagination patterns, caching (ETag, Cache-Control), versioning strategies, error handling (RFC 9457), API gateways, rate limiting, idempotency keys, CORS, bulk operations, async patterns
- `references/diagnostics.md` -- CORS errors, 401 vs 403 confusion, content-type mismatches, pagination edge cases, gateway troubleshooting, rate limiting diagnostics, performance issues
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions, sources

## Cross-References

- `overview` skill -- cross-protocol comparisons
- `backend` plugin -- framework-specific REST implementation

## Diagnostic Scripts

Ready-made contract-validation script (read-only) in `scripts/`.

- `scripts/01-openapi-lint.sh` -- OpenAPI structural validity and REST design-smell lint
