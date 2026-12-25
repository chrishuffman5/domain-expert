# Nuxt Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
- **runtimeConfig:** keys outside `public` are server-only. `runtimeConfig.public` is added to every page payload and is writable on the client: never put secrets there. Override at runtime with `NUXT_`-prefixed env vars (`NUXT_PUBLIC_*` for public keys); keys must be declared in `nuxt.config`.
- Never render private config or pass it to `useState`; Nuxt warns this exposes it to the client.
- **Sessions (built in, 4.6+):** `nuxt/server` `useSession` seals an encrypted cookie with a secret derived from `runtimeConfig.appSecret` (`NUXT_APP_SECRET`, 32+ characters).
- **Sessions (recipe):** the documented recipe uses the `nuxt-auth-utils` module, which stores session data in sealed, encrypted cookies keyed by `NUXT_SESSION_PASSWORD` (example value has at least 32 characters). Algorithm and cookie flags are not stated on the recipe page.
- **Tokens in the browser:** keep them in HttpOnly, Secure, SameSite cookies handled by Nitro server routes, not `localStorage` or `useState`.
- Nuxt itself encrypts nothing at rest; `.output/`, `.env` and the host's secret store hold the secrets.

## Transport encryption
- **Dev:** `devServer.https` (boolean, default `false`) with `key`/`cert` file paths.
- **Production:** the Nitro preset decides. Node presets serve the app from Node (put a TLS proxy in front or let the platform terminate); serverless and edge presets inherit the provider's TLS (see `cloud-platforms:aws`, `cloud-platforms:azure`, `cloud-platforms:gcp` for their edges).
- **Outbound:** `$fetch`/`useFetch` from server routes use the runtime's TLS (Node's bundled OpenSSL on Node presets).
- **Client leg:** the browser decides the key exchange.

## Post-quantum status
- No Nuxt PQC settings. Node v22.20.0 bundles OpenSSL 3.5.2 and v24.9.0 bundles 3.5.3; OpenSSL 3.5 offers hybrid `X25519MLKEM768` by default, so Node presets on those lines get PQ on Node-terminated and outbound TLS.
- Provider presets: PQ depends on the provider's edge; check the relevant cloud-platforms skill.

## Actions
1. Audit `runtimeConfig.public` and `NUXT_PUBLIC_*` for secrets; rotate any that shipped.
2. Generate a long random `NUXT_SESSION_PASSWORD` (32+ characters) and store it in the host's secret store.
3. Pin Node presets to Node >= 22.20 or >= 24.9, or terminate TLS at a PQ-capable proxy.
4. Test inbound and outbound legs: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect your.site:443`.

## Verification gaps
- Seal algorithm and cookie attributes of `nuxt-auth-utils` not stated on nuxt.com (2026-12-05).

## Sources
- https://nuxt.com/docs/guide/going-further/runtime-config (fetched 2026-12-05)
- https://nuxt.com/docs/guide/recipes/sessions-and-authentication (fetched 2026-12-05)
- https://nuxt.com/docs/api/nuxt-config (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (verified repo-wide 2026-12-05, not re-fetched)
