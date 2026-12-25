# htmx Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- htmx 4 core stores no page snapshots; the optional `hx-history-cache` extension stores them in `sessionStorage`.
- htmx 2.x (2.0.5+) keeps history snapshots in `sessionStorage`, unencrypted (older releases used `localStorage`). `htmx.config.historyCacheSize` defaults to 10; set it to 0 to store none. On 2.x, or with the 4 extension, mark sensitive pages `hx-history="false"`.
- Tokens: htmx sends the browser's cookies; keep sessions in server-set `HttpOnly` `Secure` `SameSite` cookies. [Guidance, not stated in the htmx docs read]
- CSRF: send the token with `hx-headers` (e.g. `X-CSRF-TOKEN`) with `:inherited` on htmx 4 if set on an ancestor; if the token rotates, put it on an element that gets replaced, or use the framework's hidden form input.

## Transport encryption

- htmx issues ordinary browser requests (`hx-get`, `hx-post`, SSE, WebSocket extensions); TLS is the browser plus whatever server/proxy terminates it.
- Limit where requests go: `htmx.config.mode` (4, default `same-origin`) or `htmx.config.selfRequestsOnly` and the `htmx:validateUrl` event (2.x), plus a CSP such as `default-src 'self'`.
- Reduce injection risk: escape all user content, `hx-ignore` (2.x: `hx-disable`) on untrusted regions; on 2.x set `allowScriptTags`/`allowEval` (both default true) to false where possible.

## Post-quantum status

- Nothing to configure in htmx. The browser decides its side; PQ key exchange is the backend runtime's or reverse proxy's job (see `nginx`).

## Actions

1. On 2.x (or with `hx-history-cache`), set `historyCacheSize: 0` or `hx-history="false"` on pages showing PII or secrets.
2. Keep same-origin requests (the default) and use a strict CSP.
3. On 2.x, disable `allowEval`/`allowScriptTags` unless needed.
4. Inventory every endpoint origin (including `wss://`) for TLS/PQ checks at the proxy.

## Verification gaps

- None open for request-origin defaults (checked against both source trees, 2026-12-25).

## Sources

- https://htmx.org/docs/#security (fetched 2026-12-05)
- https://htmx.org/docs/whats-new-in-htmx-4 (fetched 2026-12-25)
