# Vue Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Vue stores nothing at rest. A Vue SPA bundle is public: any env var or key compiled into it is readable by every user.
- Vue's security guide does not address secret or token storage. Keep auth tokens in server-set `HttpOnly` `Secure` `SameSite` cookies rather than `localStorage`/Pinia persistence, where any XSS can read them. [Guidance, not stated by vuejs.org]
- Vue escapes template content by default; `v-html` and user-provided templates bypass it, and that is how XSS steals client-stored tokens.
- CSRF/XSSI are "primarily addressed on the backend"; coordinate CSRF tokens with the backend team.

## Transport encryption

- Client leg: the browser decides TLS and key exchange against your static host and every API origin called with `fetch`/axios.
- SSR (Vue `createSSRApp`/`renderToString` on Node, or Nuxt): the Node runtime's bundled OpenSSL or the proxy in front decides. For Nuxt, see the `nuxt` skill.
- Vite dev-server HTTPS is a dev convenience, not a production signal.

## Post-quantum status

- Vue has no PQC setting. For self-hosted Node SSR, Node 22.20.0 (OpenSSL 3.5.2) and 24.9.0 (OpenSSL 3.5.3) offer hybrid `X25519MLKEM768` by OpenSSL 3.5 default. Static hosts and CDNs decide for themselves (see the `cloud-platforms` skills).

## Actions

1. Ship no secrets in the client bundle; proxy privileged calls through a backend.
2. Prefer server-set `HttpOnly` cookies for auth; never render untrusted HTML with `v-html`.
3. Inventory every API origin and confirm each terminates TLS on a PQC-capable stack.
4. Test the deployed origin: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- vuejs.org security guide does not mention HTTPS, auth tokens or secret storage (2026-12-05).
- Vite env-var exposure rules are Vite's docs (separate project), not cited here.

## Sources

- https://vuejs.org/guide/best-practices/security.html (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05 in the astro batch)
