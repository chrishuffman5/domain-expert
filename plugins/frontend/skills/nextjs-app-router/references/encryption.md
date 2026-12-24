# Next.js App Router Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Hosting, Docker pinning and platform TLS are in the `nextjs` skill's `references/encryption.md`.

## Storage encryption
- **Server Actions / Server Functions:** closed-over variables in inline `'use server'` functions are encrypted before going to the client, with a new key per action on each build. Multi-instance self-hosting needs one shared `NEXT_SERVER_ACTIONS_ENCRYPTION_KEY` (base64, 16/24/32-byte AES key; embedded in the build output). Do not rely on this encryption to hide secrets: keep them out of closures.
- **Action IDs:** encrypted, non-deterministic, regenerated per build (cached at most 14 days). They are not access control; every action is reachable by direct POST.
- **RSC payload:** props passed from Server to Client Components are serialized in plain form to the browser. Return DTOs from a `server-only` Data Access Layer; use `experimental.taint` (`experimental_taintUniqueValue`, `experimental_taintObjectReference`) as a backstop.
- **Env vars:** server-only unless prefixed `NEXT_PUBLIC_`, which inlines the value into client JS at build time.
- **Tokens:** read session tokens with `cookies()` (HttpOnly, Secure, SameSite) in the DAL; never pass them as props or keep them in `localStorage`.

## Transport encryption
- App Router features add no TLS of their own. Inbound TLS is the host's or reverse proxy's; `fetch()` in Server Components and Route Handlers is a TLS client of the Node runtime regardless of `cache`/`revalidate`.
- Server Actions accept only POST and compare `Origin` to `Host`/`X-Forwarded-Host`; behind proxies, list extra hosts in `experimental.serverActions.allowedOrigins`.

## Post-quantum status
- No App Router PQC settings. Browser-to-edge: the browser and host decide (Vercel offers `X25519MLKEM768`). Server-to-backend: Node v22.20.0+ (OpenSSL 3.5.2) and v24.9.0+ (3.5.3) offer hybrid `X25519MLKEM768` by default.
- JWT/webhook signing in Route Handlers is classical RSA/ECDSA; ML-DSA for JOSE is RFC 9964, library support unconfirmed.

## Actions
1. Audit `'use client'` props and Server Action return values for private fields.
2. Re-check authentication and authorization inside every Server Action and Route Handler.
3. Set a shared 32-byte `NEXT_SERVER_ACTIONS_ENCRYPTION_KEY` for multi-instance deployments.
4. Remove secrets from `NEXT_PUBLIC_*` and from action closures.
5. Keep signing keys for JWTs/webhooks rotatable for a later ML-DSA move.

## Verification gaps
- AES mode for closure encryption not stated on the pages read (2026-12-05).

## Sources
- https://nextjs.org/docs/app/guides/data-security (fetched 2026-12-05)
- https://nextjs.org/docs/app/guides/self-hosting (fetched 2026-12-05)
- https://nextjs.org/docs/app/guides/environment-variables (fetched 2026-12-05)
- https://vercel.com/docs/cdn-security/encryption (fetched 2026-12-05)
- https://react.dev/reference/rsc/use-server (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (verified repo-wide 2026-12-05, not re-fetched)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04 by an earlier agent)
