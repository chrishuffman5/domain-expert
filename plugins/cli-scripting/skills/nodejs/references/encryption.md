# Node.js Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify with `node -p process.versions.openssl`.

## Storage encryption

- The runtime stores no data of its own. App-level at-rest encryption uses `node:crypto` (AES-256-GCM via `createCipheriv`) or WebCrypto (`crypto.subtle`), with keys from a KMS or secret manager, never hard-coded.
- Secrets on disk around Node: `.env` files, `~/.npmrc` auth tokens (plaintext), and npm cache. Keep `.npmrc` tokens out of repos and images; use CI-injected, scoped tokens.
- Node has no built-in credential vault; OS keychains require third-party modules.

## Transport encryption

- `node:tls`, `node:https`, and `fetch` (Undici) use the OpenSSL statically bundled in official builds. Third-party builds that link an external OpenSSL inherit the system version and crypto policy instead.
- OpenSSL by line: Node 20 bundles OpenSSL 3.0.x (EOL); Node 22.20.0+ bundles OpenSSL 3.5.2 (moved off 3.0.x because 3.0 support ends September 2026); Node 24.9.0+ bundles OpenSSL 3.5 [UNVERIFIED on nodejs.org].
- Certificate verification is on by default. Never set `NODE_TLS_REJECT_UNAUTHORIZED=0` or `rejectUnauthorized: false`; add private CAs with `NODE_EXTRA_CA_CERTS`.
- Set `minVersion: 'TLSv1.3'` for internal servers you control.

## Post-quantum status

- Node 22.20+ and 24.9.0+: hybrid `X25519MLKEM768` supported and preferred by default (`ecdhCurve: 'auto'`).
- Node 24.7.0+ adds ML-KEM and ML-DSA in `node:crypto` and WebCrypto.
- Node 20 has no PQ TLS and is EOL. Node 26's bundled OpenSSL version is not yet confirmed from nodejs.org.
- Read `pqc-security.md` for the exposure inventory, version matrix, API usage, and verification.

## Actions

1. Run Node 22.20+ or 24.9+ (or 26) and assert `process.versions.openssl >= 3.5` in CI and container images.
2. Retire Node 20 and any `--shared-openssl` build linked to OpenSSL < 3.5, or front it with a PQ-capable proxy.
3. Remove `NODE_TLS_REJECT_UNAUTHORIZED=0`, `rejectUnauthorized: false`, and classical-only `ecdhCurve` pins.
4. Keep npm tokens and `.env` secrets out of images and repos; prefer runtime secret injection.

## Verification gaps

- Node 26 bundled OpenSSL: not listed on the nodejs.org v26.0.0 archive page as of 2026-12-05 [UNVERIFIED].
- Node 24.9.0 OpenSSL 3.5 bundling: nodejs.org 24.9.0 release note not fetched this round (fetch budget).

## Sources

- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
- https://nodejs.org/en/about/previous-releases (fetched 2026-12-05)
- https://nodejs.org/en/download/archive/v26.0.0 (fetched 2026-12-05)
- https://nodejs.org/api/tls.html (located via search 2026-12-05, not fetched)
- https://openssl-library.org/news/openssl-3.5-notes (verified in earlier rounds, not re-fetched)
