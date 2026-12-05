# MCP Encryption and Post-Quantum Status

> Baseline from the MCP specification (revision 2025-11-25) fetched 2026-12-05. Documentation baseline, not a runtime audit: MCP is a protocol, so encryption is decided by each client, server and authorization server implementation.

## Storage encryption

- MCP itself stores nothing. What lands on disk is implementation state: client-held OAuth access and refresh tokens, client registration data, server-side session IDs, cached or logged tokens, and resumable SSE event buffers.
- Spec (Authorization, Token Theft): "Clients and servers **MUST** implement secure token storage and follow OAuth best practices" (OAuth 2.1 §7.1). No algorithm or keystore is prescribed; use the OS keychain or a KMS-backed secret store, never plaintext config files.
- Authorization servers **SHOULD** issue short-lived access tokens; for public clients they **MUST** rotate refresh tokens.
- stdio servers **SHOULD NOT** use the OAuth flow and instead "retrieve credentials from the environment": those secrets live in the host's MCP config (e.g. an `env` block) and inherit that file's protection.

## Transport encryption

- **stdio:** the client launches the server as a subprocess and exchanges JSON-RPC over stdin/stdout. No network and no transport crypto; protection is OS process isolation.
- **Streamable HTTP:** the spec's example endpoint is `https://...` but the transport section does not itself mandate TLS. Its Security Warning requires `Origin` validation (403 on invalid), says local servers **SHOULD** bind to 127.0.0.1 rather than 0.0.0.0, and **SHOULD** authenticate all connections. Session IDs **SHOULD** be "globally unique and cryptographically secure".
- **Authorization (HTTP transports):** all authorization server endpoints **MUST** be HTTPS; redirect URIs **MUST** be `localhost` or HTTPS; tokens go in the `Authorization: Bearer` header on every request and **MUST NOT** be in the query string; PKCE `S256` is required; servers **MUST** validate audience (RFC 8707) and **MUST NOT** pass tokens through.
- TLS version, cipher and key-exchange policy belong to whatever terminates HTTPS: the SDK runtime (Node.js, Python, Go, Java, ...), a reverse proxy, CDN or cloud load balancer.

## Post-quantum status

- The MCP spec defines no PQC requirements in revision 2025-11-25.
- Hybrid ML-KEM on Streamable HTTP depends on the terminator: OpenSSL 3.5+ (default list includes `X25519MLKEM768`), Node.js official builds v22.20+/v24.9+ (bundled OpenSSL 3.5), Go 1.24+ with `go.mod` `go` >= 1.24. Java waits on JEP 527 (Candidate, unscheduled).
- OAuth tokens are typically RS256/ES256 JWTs; ML-DSA JOSE support in authorization servers is not confirmed [UNVERIFIED]. Short token lifetimes limit the value of harvested tokens.

## Actions

1. Serve every remote MCP endpoint over HTTPS (TLS 1.3 preferred) even though the transport text does not mandate it; terminate on a hybrid-capable stack.
2. Store client tokens in an OS keychain or KMS-backed store; never log or cache bearer tokens on the server.
3. Validate `Origin`, bind local HTTP servers to 127.0.0.1, and authenticate every connection.
4. Keep stdio server secrets out of committed config; inject them from a secret manager at launch.
5. Verify a remote server: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).

## Verification gaps

- No minimum TLS version is stated for the Streamable HTTP transport itself; secure token storage is required but not specified.

## Sources

- https://modelcontextprotocol.io/specification/2025-11-25/basic/authorization (fetched 2026-12-05)
- https://modelcontextprotocol.io/specification/2025-11-25/basic/transports (fetched 2026-12-05)
- https://modelcontextprotocol.io/specification/2025-11-25/basic/security_best_practices (cited from `references/security.md`, not re-fetched)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04 by an earlier agent)
