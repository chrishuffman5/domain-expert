# Express Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: session/cookie storage and secrets, TLS termination in front of Express, `https.createServer` and outbound TLS, PQ status.

## Storage encryption

Express stores nothing itself; framework-adjacent state lives in session middleware and cookies.

- **express-session:** keeps data server-side, only the session ID in the cookie. Its default in-memory store "is not designed for a production environment": use a persistent session store and secure that store (Redis/database TLS and at-rest encryption are the store's job).
- **cookie-session:** serializes the entire session into the cookie; "the cookie data will be visible to the client". Treat it as readable: never place secrets in it. The `keys` option is for signing; expressjs.com does not describe it as encryption.
- **Cookie flags:** set `secure` (HTTPS only) and `httpOnly`; scope with `domain`/`path`; rename the default session cookie (`name: 'sessionId'`).
- Session secrets and JWT keys belong in a secret manager or environment, not in source; rotate by listing old keys after the new one where the middleware supports key arrays.

## Transport encryption

- Express recommends TLS for any sensitive data and "in general" Nginx (or another reverse proxy/LB) to handle TLS. Behind a proxy set `app.set('trust proxy', ...)` to the exact hop count or addresses so `req.secure` and secure cookies work.
- When Express serves TLS itself (`https.createServer(options, app)`), protocol versions, ciphers and groups come from Node.js `tls` and its bundled OpenSSL. Node 22.20+/24.9+ bundle OpenSSL 3.5; Node 20 bundles OpenSSL 3.0. Details: cli-scripting `nodejs` skill `references/pqc-security.md`.
- Helmet sets `Strict-Transport-Security`; tune `max-age` yourself (the page gives no default).
- **Outbound:** `fetch` (undici), `https.request`, axios and database drivers inherit the same Node TLS defaults; never set `rejectUnauthorized: false` or `NODE_TLS_REJECT_UNAUTHORIZED=0` in production.
- Test the endpoint with a TLS scanner (expressjs.com suggests `nmap`/`sslyze`).

## Post-quantum status

- Express has no PQC features or roadmap. Hybrid `X25519MLKEM768` is negotiated by default when Node bundles OpenSSL 3.5+ (22.20+, 24.9+), or at an OpenSSL 3.5+ proxy in front.
- Never set a classical-only `ecdhCurve` (e.g. `'X25519:P-256'`) in server options: it removes the hybrid group. Leave it unset/`'auto'` or list `X25519MLKEM768` first.
- Exposed: TLS key exchange (harvest-now-decrypt-later) and RS256/ES256 JWTs (`jsonwebtoken`, `jose`); ML-DSA JOSE (RFC 9964) library support is unconfirmed. Session-cookie HMAC signing is symmetric and not materially weakened.

## Actions

1. Run a Node line bundling OpenSSL 3.5+ (22.20+ or 24.9+) or terminate TLS on an OpenSSL 3.5+ proxy; prefer TLS 1.3.
2. Replace the in-memory session store with a persistent store over TLS; mark cookies `secure` + `httpOnly`.
3. Set `trust proxy` precisely and enable HSTS via Helmet or the proxy.
4. Keep JWT signing keys asymmetric, short-lived and rotated via JWKS.
5. Audit code for `rejectUnauthorized: false`, hard-coded `ecdhCurve`, and secrets in cookie-session.

## Verification gaps

- expressjs.com makes no statement on Node/OpenSSL versions or TLS defaults; Node 22.20/24.9 OpenSSL 3.5 bundling is carried from the `nodejs` skill and batch brief (nodejs.org release notes not re-fetched 2026-12-05).
- Whether `cookie-session` encrypts data: not stated on the security best-practices page.

## Sources

- https://expressjs.com/en/advanced/best-practice-security/ (fetched 2026-12-05)
- https://expressjs.com/en/resources/middleware/session/ (located via search 2026-12-05, not fetched)
- https://expressjs.com/en/resources/middleware/cookie-session/ (located via search 2026-12-05, not fetched)
