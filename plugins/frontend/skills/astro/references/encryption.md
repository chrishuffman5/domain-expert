# Astro Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Static builds store nothing server-side. Everything in client bundles is public.
- Env vars: only `PUBLIC_`-prefixed vars reach client code (Vite rule). With `astro:env`, each var sets `context` (`client`/`server`) and `access` (`public`/`secret`); server secrets are excluded from the final bundle and imported from `astro:env/server`. Secret client variables are not supported ("no safe way to send this data to the client").
- Secrets are validated when anything is imported from `astro:env/server`; set `validateSecrets: true` to validate at startup.
- Sessions are stored on the server in a storage driver (Node, Cloudflare and Netlify adapters configure one automatically; others need `sessionDrivers.*` or a custom Unstorage driver). The docs describe serialization with devalue, not encryption: encryption at rest is the driver backend's (Redis, KV, filesystem) job.
- Keep auth tokens in server-set `HttpOnly` `Secure` `SameSite` cookies, not `localStorage`. [Guidance, not stated in the Astro pages read]

## Transport encryption

- Static output: the CDN/host terminates TLS. On-demand rendering, Server Islands and Actions run on the adapter runtime: `@astrojs/node` uses Node's bundled OpenSSL; Vercel/Netlify/Cloudflare adapters use the platform edge.
- Dev server HTTPS is Vite configuration, not an Astro feature. [Not verified this round]

## Post-quantum status

- Astro has no PQC setting. With `@astrojs/node`, Node 22.20.0 (OpenSSL 3.5.2) and 24.9.0 (OpenSSL 3.5.3) offer hybrid `X25519MLKEM768` by OpenSSL 3.5 default; platform adapters and CDNs decide for themselves; the browser decides its side.

## Actions

1. Declare secrets with `access: "secret"`, `context: "server"`; never prefix secrets with `PUBLIC_`.
2. Point sessions at a driver whose backend encrypts at rest and uses TLS.
3. Run `@astrojs/node` on Node 22.23.4+ (Astro 7) or 24.9.0+, or behind a PQC-capable proxy.
4. Test the deployed host: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

## Verification gaps

- Session cookie attributes and session-data encryption are not stated on the sessions page. Observed on 7.5.3 with `@astrojs/node` 11.2.2 (2026-12-25): `astro-session` set with `HttpOnly; Secure; SameSite=Lax`.

## Sources

- https://docs.astro.build/en/guides/environment-variables/ (fetched 2026-12-05)
- https://docs.astro.build/en/guides/sessions/ (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05)
