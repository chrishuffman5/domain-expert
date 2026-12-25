# Angular Signals Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Signals store nothing persistently: they are in-memory reactive values in the user's browser tab, readable by the user and by any XSS.
- Never hold API secrets, private keys or long-lived refresh tokens in a signal, `computed()`, `linkedSignal()` or `resource()` value; anything the bundle can read is public.
- Persisting signal state to `localStorage`/`sessionStorage` (for example via an `effect()`) writes it unencrypted; keep auth tokens in server-set `HttpOnly` `Secure` `SameSite` cookies instead. [Guidance, not stated on angular.dev]
- `httpResource()` goes through `HttpClient`, so the `XSRF-TOKEN` cookie / `X-XSRF-TOKEN` header protection and interceptors from the `angular` skill apply (the root-provided client has XSRF protection from 21.2.19 / 22.1.0).

## Transport encryption

- Signals do no networking. `resource()` uses whatever loader you write; `httpResource()` uses `HttpClient`, which uses the browser's TLS (or Node's TLS during SSR). See `angular` `references/encryption.md`.

## Post-quantum status

- No cryptography in signals. PQ key exchange is decided by the browser and by the server or proxy that terminates TLS for each `httpResource()` origin; SSR on Node 22.20.0+/24.9.0+ bundles OpenSSL 3.5 (details in the `angular` skill).

## Actions

1. Audit `effect()`s that write signal state to web storage; drop tokens and PII from them.
2. Inventory every `resource()`/`httpResource()` origin for TLS and PQ checks.
3. Keep secrets server-side; expose only short-lived, scoped data to signals.

## Verification gaps

- angular.dev does not address storage of signal state or tokens (2026-12-05).

## Sources

- https://angular.dev/best-practices/security (fetched 2026-12-05)
- https://nodejs.org/en/blog/release/v22.20.0 (fetched 2026-12-05)
