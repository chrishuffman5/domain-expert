# Gatsby Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Gatsby outputs static files to `public/`; it holds no runtime data store. Everything in the output and browser bundle is public.
- Env vars: only `GATSBY_`-prefixed variables are exposed to browser code; unprefixed ones (e.g. `API_KEY`) stay in Node build/SSR code. Gatsby reads `.env.development` in development and `.env.production` for builds.
- Gatsby docs warn env files often contain secrets and should not be committed; add `.env.*` to `.gitignore` and set values in the host's settings.
- Source-plugin data pulled at build time lands in `.cache/` and `public/` unencrypted; never source private fields you do not render. [Guidance, not stated in the pages read]
- Keep auth tokens in `HttpOnly` `Secure` `SameSite` cookies set by your API, not `localStorage`. [Guidance, not stated in the pages read]

## Transport encryption

- Visitors: the static host/CDN terminates TLS. SSR/DSG pages run on the host's Node functions.
- Build: source plugins fetch CMS/API content over Node's TLS (Node's bundled OpenSSL).

## Post-quantum status

- Gatsby has no PQC features. Node 24.9.0 bundles OpenSSL 3.5.3 (default groups include `X25519MLKEM768`) and Gatsby 5.16 officially supports Node 24, so builds on that line offer hybrid key exchange to CMS endpoints. Visitor-side PQ is the CDN's and browser's decision.

## Actions

1. Grep built output for leaked secrets; rename any secret that carries `GATSBY_`.
2. Keep `.env.*` out of Git and in the host's secret settings.
3. Build on Node 24.9.0+ for PQ-capable build-time fetches.
4. Check the CDN in front of `public/` with `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- None for Node support: 22 was added in 5.15 and 24 in 5.16 (checked 2026-12-25).

## Sources

- https://www.gatsbyjs.com/docs/how-to/local-development/environment-variables/ (fetched 2026-12-05)
- https://www.gatsbyjs.com/docs/reference/release-notes/v5.16/ (fetched 2026-12-05)
- https://www.gatsbyjs.com/docs/reference/release-notes/v5.0/ (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
