# React Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption
- React stores nothing encrypted itself. Anything in component state, props, context or the JS bundle is readable by the user and by any injected script.
- **Tokens:** prefer HttpOnly, Secure, SameSite cookies set by your backend; `localStorage`/`sessionStorage` tokens are readable by any XSS.
- **Bundle env vars:** build-tool prefixes (`VITE_*`, `NEXT_PUBLIC_*`) are inlined into client JS; treat them as public.
- **Server Functions (RSC):** arguments are fully client-controlled; validate them and authorize the caller. Experimental taint APIs (`experimental_taintUniqueValue`, `experimental_taintObjectReference`) block secrets from reaching client code. Closure encryption is a framework feature (see `nextjs`), not React's.

## Transport encryption
- React adds no transport. The browser negotiates TLS with the static host and every API origin; the dev server (Vite or the framework's) handles local HTTPS.
- SSR/RSC servers inherit their runtime's TLS (Node's bundled OpenSSL when on Node).

## Post-quantum status
- No React PQC surface. The browser decides the client key exchange; hybrid `X25519MLKEM768` is used only where the server offers it (browser support is documented by browser vendors, not React).
- Node SSR: Node v22.20.0 (OpenSSL 3.5.2) and v24.9.0 (3.5.3) offer `X25519MLKEM768` by default.
- PQC algorithms in WebCrypto `crypto.subtle` are not available as a cross-browser standard [UNVERIFIED].

## Actions
1. Move tokens out of `localStorage` into HttpOnly Secure SameSite cookies.
2. Remove client-side RSA "encryption" of passwords/tokens; rely on TLS.
3. Audit build-time public env vars for secrets.
4. Check each origin the bundle calls (static host, API, auth, analytics) for hybrid PQ in DevTools Security.

## Verification gaps
- react.dev does not discuss token storage or TLS; storage guidance above is general web practice, not a React vendor statement.

## Sources
- https://react.dev/reference/rsc/use-server (fetched 2026-12-05)
- https://react.dev/reference/react/experimental_taintUniqueValue (located via nextjs.org data-security guide 2026-12-05, not fetched)
- https://nodejs.org/en/blog/release/v22.20.0 and https://nodejs.org/en/blog/release/v24.9.0 (verified repo-wide 2026-12-05, not re-fetched)
