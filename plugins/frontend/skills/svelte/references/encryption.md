# Svelte / SvelteKit Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- SvelteKit 3 env vars: defined in `src/env` with `defineEnvVars`; "all variables are considered private" by default and come from `$app/env/private`, which "cannot be imported into code that runs in the browser". Opt in with `public: true` (`$app/env/public`). `static: true` inlines the value at build time.
- The legacy `$env/static/private` (and other `$env/*`) modules were deprecated in SvelteKit 3 and will be removed in SvelteKit 4; SvelteKit 2 apps still use them (explicit env vars arrived experimentally in 2.62).
- `cookies.set` defaults: `httpOnly: true`, `secure: true` (both `false` during development), `path: '/'`. Keep session tokens there, not in `localStorage`.
- SvelteKit stores no session data itself; session/database encryption at rest is your backend's job.

## Transport encryption

- The adapter decides: `adapter-node` serves through Node's bundled OpenSSL (or the proxy in front); `adapter-vercel`/`adapter-cloudflare`/`adapter-netlify` through the platform edge (see the `cloud-platforms` skills); `adapter-static` through whatever host serves the files.
- Server `load`, `+server.js` and remote-function `fetch` calls inherit the server runtime's TLS. The browser decides its side of the client leg.
- Vite dev-server HTTPS is a dev convenience, not a production signal.

## Post-quantum status

- Svelte/SvelteKit have no PQC setting. Node 22.20.0 (OpenSSL 3.5.2) and 24.9.0 (OpenSSL 3.5.3) offer hybrid `X25519MLKEM768` by OpenSSL 3.5 default for `adapter-node` listener and outbound `fetch`.

## Actions

1. Keep secrets private (default) in `$app/env/private` (SvelteKit 3) or `$env/*/private` (SvelteKit 2); never mark them `public: true`.
2. Keep `cookies.set` defaults (`httpOnly`, `secure`) and set `sameSite` explicitly.
3. Run `adapter-node` on Node 22.20.0+/24.9.0+ or behind a PQC-capable proxy.
4. Test the deployed origin: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- `sameSite` default for `cookies.set` not stated on the `@sveltejs/kit` reference (2026-12-05).
- Whether a forbidden `$app/env/private` import fails at build or runtime not stated.

## Sources

- https://svelte.dev/docs/kit/environment-variables (fetched 2026-12-05)
- https://svelte.dev/docs/kit/$env-static-private (fetched 2026-12-05)
- https://svelte.dev/docs/kit/@sveltejs-kit (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05 in the astro batch)
