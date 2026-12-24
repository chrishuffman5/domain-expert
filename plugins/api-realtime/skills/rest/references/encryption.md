# REST API Encryption and Post-Quantum Status

> Baseline from standards documents fetched or located 2026-12-05. Vendor-neutral: product specifics belong to the gateway, framework and cloud skills. Documentation baseline, not a runtime audit.

## Storage encryption

REST is an architectural style; the API layer stores:
- **API keys and client secrets.** Store only a hash (keyed hash/HMAC or a slow hash) server-side, show the key once, support rotation and per-key scopes.
- **Tokens and signing keys.** JWT/OAuth signing private keys in KMS/HSM, verification via JWKS; refresh tokens encrypted or hashed at rest. Follow the JWT BCP (RFC 8725: pin expected `alg`, reject `none`, validate `iss`/`aud`/`exp`) and the OAuth 2.0 Security BCP (RFC 9700).
- **Response caches** (CDN, gateway, `ETag` stores). Send `Cache-Control: no-store` on sensitive responses and `private` for per-user ones (HTTP caching, RFC 9111); `Vary: Authorization` when a shared cache must key on the caller.
- **Idempotency-key stores** keep the original response body: encrypt them at rest and expire them.
- **Logs**: never log `Authorization` headers, API keys in query strings, or request bodies with personal data.

## Transport encryption

- HTTPS only; redirect is not a control for API clients (credentials already sent). Reject plain HTTP rather than redirecting.
- TLS 1.2 minimum, TLS 1.3 preferred (RFC 9325 TLS recommendations). HSTS on browser-facing APIs.
- mTLS for service-to-service and high-value B2B clients; OAuth certificate-bound tokens where supported.
- TLS stack and version are decided by the terminator (gateway, LB, reverse proxy or framework runtime), and each hop (edge, gateway, backend) is a separate leg.

## Post-quantum status

- Key exchange: hybrid `X25519MLKEM768` is available when the terminator runs OpenSSL 3.5+, Go 1.24+ (with `go.mod` >= 1.24), BoringSSL or rustls; check the terminator's own skill.
- Token signatures: ML-DSA for JOSE/COSE is RFC 9964 (Proposed Standard, May 2026; `alg` `ML-DSA-44`, `ML-DSA-65`, `ML-DSA-87`). JOSE library and IdP support is [UNVERIFIED]; do not hand-roll it.
- PQ planning timelines: NIST IR 8547 (quantum-vulnerable public-key algorithms deprecated 2030, disallowed 2035).

## Actions

1. Fix key exchange first on every hop (edge and gateway-to-backend): TLS 1.3 on a hybrid-capable terminator.
2. Hash API keys at rest; keep signing keys in KMS/HSM with JWKS rotation and short token lifetimes.
3. `no-store` on sensitive responses; audit CDN/gateway caches and idempotency stores.
4. Track JOSE library/IdP support for RFC 9964 and plan the ML-DSA switch as a key rollover.

## Verification gaps

- RFC 8725 and RFC 9111 were cited from existing knowledge, not fetched this round.

## Sources

- https://www.rfc-editor.org/info/rfc9964/ (fetched 2026-12-05) - ML-DSA for JOSE and COSE
- https://www.rfc-editor.org/info/rfc9700/ (located via search 2026-12-05, not fetched) - OAuth 2.0 Security BCP
- https://www.rfc-editor.org/rfc/rfc9325.pdf (located via search 2026-12-05, not fetched) - TLS recommendations
- https://www.rfc-editor.org/info/rfc8725/ (not fetched) - JWT BCP
- https://www.rfc-editor.org/info/rfc9111/ (not fetched) - HTTP caching
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04 by an earlier agent)
