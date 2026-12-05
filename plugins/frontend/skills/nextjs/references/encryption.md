# Next.js Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
- **Server Action closures:** Next.js encrypts closed-over variables before sending them to the client; a new key per action is generated on every build, so actions only work for that build. Vercel warns not to rely on this encryption alone for sensitive values.
- **`NEXT_SERVER_ACTIONS_ENCRYPTION_KEY`:** set it when self-hosting multiple instances (otherwise "Failed to find Server Action"). Base64 value decoding to 16, 24 or 32 bytes (AES key sizes; 32 is the default). Generate with `openssl rand -base64 32`. The key is **embedded in the build output**, so `.next/` and container images are secret-bearing artifacts.
- **Environment variables:** server-only by default. `NEXT_PUBLIC_*` values are inlined into client JavaScript at `next build` and frozen there: never put a secret behind that prefix. Only the Data Access Layer should read `process.env`.
- **Tokens in the browser:** keep session tokens in HttpOnly, Secure, SameSite cookies read via `cookies()` on the server; never in `localStorage` or client props. Use `server-only` and `experimental.taint` as extra guards.
- **Vercel platform:** custom certificate keys from `vercel certs issue` are encrypted at rest; Secret env vars are write-only after saving and redacted from build logs when 32+ characters. Algorithms are not stated.

## Transport encryption
- **Dev:** `next dev --experimental-https` creates a locally trusted mkcert certificate; or pass `--experimental-https-key/-cert/-ca`. Development only.
- **`next start` / standalone:** no TLS flags; plain HTTP from the Node server. Vercel recommends a reverse proxy (e.g. nginx) in front, which then owns TLS and its PQ settings (see the `networking:nginx` skill).
- **Vercel:** HTTPS always (308 redirect, cannot be disabled), TLS 1.2 and 1.3, forward-secret AEAD ciphers only, HSTS (preloaded on `*.vercel.app`), ECH automatic where available.
- **Outbound:** `fetch` from Server Components, Route Handlers, Server Actions and `proxy.ts` uses the Node runtime's TLS (OpenSSL).
- **Client leg:** the browser decides the key exchange with whatever edge terminates TLS.

## Post-quantum status
- Next.js has no PQC settings. On Vercel the edge offers `X25519MLKEM768`, negotiated automatically by Chrome 131+, Firefox 132+, Safari 26+.
- Self-hosted: the Node runtime (or the proxy in front) decides. Node v22.20.0 bundles OpenSSL 3.5.2 and v24.9.0 bundles 3.5.3; OpenSSL 3.5 includes `X25519MLKEM768` in its default groups.
- Closure encryption uses symmetric AES keys (16/24/32 bytes); prefer the 32-byte default.

## Actions
1. Grep for `NEXT_PUBLIC_` and remove any secret; rotate anything already shipped in a bundle.
2. Multi-instance self-host: set a 32-byte `NEXT_SERVER_ACTIONS_ENCRYPTION_KEY`, treat build output as secret, rotate per release.
3. Pin Docker/standalone base images to Node >= 22.20 or >= 24.9, or terminate TLS at a PQ-capable proxy.
4. Store auth tokens only in HttpOnly Secure SameSite cookies; re-check auth inside every Server Action.
5. Probe the deployed origin: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect your.site:443`.

## Verification gaps
- Cipher mode for closure encryption, and Vercel at-rest algorithms, not stated on the pages read (2026-12-05).
- Edge Runtime outbound TLS on non-Vercel hosts not documented [UNVERIFIED per host].

## Sources
- https://nextjs.org/docs/app/guides/data-security (fetched 2026-12-05)
- https://nextjs.org/docs/app/guides/self-hosting (fetched 2026-12-05)
- https://nextjs.org/docs/app/guides/environment-variables (fetched 2026-12-05)
- https://nextjs.org/docs/app/api-reference/cli/next (fetched 2026-12-05)
- https://vercel.com/docs/cdn-security/encryption (fetched 2026-12-05)
- https://vercel.com/docs/environment-variables/sensitive-environment-variables (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (bundled OpenSSL versions; verified repo-wide 2026-12-05, not re-fetched)
