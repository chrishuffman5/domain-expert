# React Server Components Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- React itself stores nothing at rest. Secrets belong in server components and server-only modules; anything a client component receives is serialized into the RSC payload and is public.
- Server Function arguments are "fully client-controlled": validate them and authorize the caller in every function (react.dev).
- React's experimental taint APIs (`experimental_taintUniqueValue`, `experimental_taintObjectReference`) block marked values/objects from reaching client code; Next.js enables them with `experimental.taint: true`. Treat taint as a second layer, not a filter.
- Next.js: env vars are server-only unless prefixed `NEXT_PUBLIC_`; `import 'server-only'` turns a client import into a build error. Next.js encrypts closed-over Server Action variables with a per-build key (32-byte AES by default); multi-instance self-hosting must set `NEXT_SERVER_ACTIONS_ENCRYPTION_KEY` (base64, 16/24/32-byte decoded). Next.js says not to rely on that encryption alone.
- Auth tokens: keep them in server-set `HttpOnly` `Secure` `SameSite` cookies read via `cookies()`, never `localStorage` or client props. [Guidance, not stated as a rule in the pages read]

## Transport encryption

- RSC payloads and Server Function POSTs ride the page's TLS connection. The browser decides its side of key exchange; the server or edge running the RSC runtime decides the other.
- Self-hosted Node: TLS comes from Node's bundled OpenSSL (or the proxy in front). Hosted platforms terminate TLS at their edge (see the `cloud-platforms` skills).
- Server-side `fetch` from server components inherits the runtime's TLS stack for the server-to-API/database leg.
- Next.js Server Actions compare `Origin` to `Host`/`X-Forwarded-Host`; list proxies in `experimental.serverActions.allowedOrigins`.

## Post-quantum status

- React and Next.js have no PQC settings. Node 22.20.0 bundles OpenSSL 3.5.2 and Node 24.9.0 bundles OpenSSL 3.5.3, whose default groups include hybrid `X25519MLKEM768`, for both listener and outbound `fetch`.
- Action ID and closure encryption are symmetric (AES); the quantum-exposed part is TLS key exchange.
- ML-DSA for JOSE exists (RFC 9964); JS library support is [UNVERIFIED].

## Actions

1. Keep secrets in a `server-only` data access layer; never prefix them `NEXT_PUBLIC_`.
2. Authenticate and authorize inside every Server Function; return minimal DTOs.
3. Set a shared `NEXT_SERVER_ACTIONS_ENCRYPTION_KEY` when self-hosting several instances, and rotate it.
4. Run Node 22.20.0+/24.9.0+ or a PQC-capable proxy; test with `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- React docs do not describe transport or cookie defaults; RSC payload transport is the framework's.
- JOSE ML-DSA library support in the JS ecosystem not checked.

## Sources

- https://react.dev/reference/rsc/use-server (fetched 2026-12-05)
- https://nextjs.org/docs/app/guides/data-security (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05 in the astro batch)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04 by an earlier agent)
