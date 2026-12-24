# htmx Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- htmx's only storage is the history cache: page HTML snapshots in `localStorage`, unencrypted. `htmx.config.historyCacheSize` defaults to 10; set it to 0 to store none, or mark sensitive pages `hx-history="false"` so they are never cached.
- Tokens: htmx sends the browser's cookies; keep sessions in server-set `HttpOnly` `Secure` `SameSite` cookies. [Guidance, not stated in the htmx docs read]
- CSRF: send the token with `hx-headers` (e.g. `X-CSRF-TOKEN`) on an element that gets replaced (hx-boost does not update `<html>`/`<body>`), or use the framework's hidden form input.

## Transport encryption

- htmx issues ordinary browser requests (`hx-get`, `hx-post`, SSE, WebSocket extensions); TLS is the browser plus whatever server/proxy terminates it.
- Limit where requests go: `htmx.config.selfRequestsOnly`, the `htmx:validateUrl` event, and a CSP such as `default-src 'self'`.
- Reduce injection risk: escape all user content, `hx-disable` on untrusted regions, `allowScriptTags`/`allowEval` (both default true) set to false where possible.

## Post-quantum status

- Nothing to configure in htmx. The browser decides its side; PQ key exchange is the backend runtime's or reverse proxy's job (see `nginx`).

## Actions

1. Set `historyCacheSize: 0` or `hx-history="false"` on pages showing PII or secrets.
2. Enable `selfRequestsOnly` and a strict CSP.
3. Disable `allowEval`/`allowScriptTags` unless needed.
4. Inventory every endpoint origin (including `wss://`) for TLS/PQ checks at the proxy.

## Verification gaps

- `selfRequestsOnly` default not shown in the security section read (2026-12-05).

## Sources

- https://htmx.org/docs/#security (fetched 2026-12-05)
