# Remix / React Router Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- `createCookie`/`createCookieSessionStorage` with `secrets` sign cookies for integrity; the docs say "signed" and never "encrypted". Treat cookie-session data as readable by the client and keep secrets out of it. [Readability inferred; not stated]
- Rotation: add a new secret to the front of `secrets`; the first signs outgoing cookies, older ones still verify.
- Other storages: `createMemorySessionStorage` (dev/test), `createFileSessionStorage` (Node), `createWorkersKVSessionStorage`, `createArcTableSessionStorage`, or custom `createSessionStorage` (cookie holds only the session ID). Encryption at rest is the backend's job.
- The docs' `createCookie` example sets `path: "/"`, `sameSite: "lax"`, `httpOnly: true`, `secure: true`; library defaults are not documented. Set them explicitly.
- Loaders/actions run on the server, so secrets in `process.env` stay there unless returned in loader data. Never return tokens to the client or store them in `localStorage`.

## Transport encryption

- Loaders, actions and `<Form>` posts use the page's TLS connection. The browser decides its side; the adapter runtime decides the other: Node/Express servers use Node's bundled OpenSSL or the proxy in front; edge adapters use the platform's TLS (see the `cloud-platforms` skills).
- Loader `fetch` calls to APIs/databases inherit the server runtime's TLS stack.

## Post-quantum status

- React Router has no PQC setting. Node 22.20.0 (OpenSSL 3.5.2) and 24.9.0 (OpenSSL 3.5.3) offer hybrid `X25519MLKEM768` by OpenSSL 3.5 default for the listener and outbound `fetch`.
- Cookie signing is symmetric (HMAC); TLS key exchange is the quantum-exposed part.

## Actions

1. Use long random `secrets` from server env vars, set cookie attributes explicitly, and rotate by prepending.
2. Put sensitive session data in server-side storage (custom `createSessionStorage`), not the cookie.
3. Run Node 22.20.0+/24.9.0+ or a PQC-capable proxy/edge.
4. Test the deployed origin: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- Signing algorithm and default cookie attributes not stated on the sessions page (2026-12-05).

## Sources

- https://reactrouter.com/explanation/sessions-and-cookies (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05 in the astro batch)
