# Angular Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Angular stores nothing server-side and has no at-rest encryption feature. Its security guide states it does not cover authentication or authorization, so token storage is the app's choice.
- Everything in the built bundle (including `environment.ts` values) is public. Never put API keys, client secrets or private keys there.
- Prefer server-set `HttpOnly; Secure; SameSite` session cookies over tokens in `localStorage`/`sessionStorage`, which any XSS can read. [Guidance, not stated on angular.dev]
- `HttpClient` XSRF: reads cookie `XSRF-TOKEN` and sends header `X-XSRF-TOKEN` on mutating same-origin requests; rename with `withXsrfConfiguration({ cookieName, headerName })`, disable with `withNoXsrfProtection()`. The backend must set the cookie or the protection is ineffective. On Angular before 21.2.19 or 22.1.0, the root-provided `HttpClient` (no `provideHttpClient()` call) has no XSRF protection: upgrade, or call `provideHttpClient()`.
- Reduce XSS (the main token-theft path) with CSP nonces (`ngCspNonce` or `CSP_NONCE`), `security.autoCsp` for static hosting, and Trusted Types (`trusted-types angular; require-trusted-types-for 'script'`).

## Transport encryption

- Dev server: `ng serve --ssl` (default false) with `--ssl-cert`/`--ssl-key`.
- Browser `HttpClient` calls use the browser's TLS; the browser decides protocol and key exchange.
- SSR (`@angular/ssr` on Node): TLS comes from Node's bundled OpenSSL, or from the proxy/platform that terminates TLS. SSR-time `HttpClient` calls also use Node TLS.

## Post-quantum status

- No Angular PQC setting exists. Node 22.20.0 bundles OpenSSL 3.5.2 and Node 24.9.0 bundles OpenSSL 3.5.3; OpenSSL 3.5 default groups include hybrid `X25519MLKEM768`, so the SSR server and its outbound calls offer it on those lines.
- The browser side is the browser's decision. Static hosting: the CDN decides.

## Actions

1. Keep secrets out of the bundle; call secure server APIs instead.
2. Use `HttpOnly` `Secure` `SameSite` cookies plus the built-in XSRF pair; avoid tokens in web storage.
3. Run SSR on Node 22.20.0+/24.9.0+ or terminate TLS at a PQC-capable proxy.
4. Ship CSP nonces and Trusted Types.
5. Verify the deployed origin: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- angular.dev gives no token-storage or HTTPS-requirement guidance (security page, 2026-12-05).

## Sources

- https://angular.dev/best-practices/security (fetched 2026-12-05)
- https://angular.dev/cli/serve (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
