# FastAPI Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: where TLS terminates for FastAPI, forwarded headers, session/token secrets, outbound TLS, PQ status.

## Storage encryption

- FastAPI stores nothing itself and ships no encryption, session or key-management layer. Persisted data lives in your database/cache (at-rest encryption is theirs: see the database plugin skills).
- Starlette's `SessionMiddleware` (if used) keeps session data in a signed cookie keyed by `secret_key`: treat it as client-readable, not encrypted [UNVERIFIED: Starlette docs not fetched 2026-12-05].
- OAuth2/JWT secrets (HS256 secret or RS256/ES256 private key) and DB credentials: load from environment or a secret manager, never from code or the image.
- Password hashing is the app's choice (the FastAPI tutorial uses a library); prefer Argon2id.

## Transport encryption

- FastAPI's docs recommend a **TLS Termination Proxy** (Traefik, Caddy, Nginx, HAProxy) that decrypts HTTPS and forwards plain HTTP to Uvicorn; serving certificates directly from the app server is possible but makes renewal harder.
- Forwarded headers (`X-Forwarded-Proto/For/Host`) are not trusted by default; with FastAPI CLI use `--forwarded-allow-ips` set to the proxy addresses (`"*"` only when the app is reachable solely through the proxy).
- When uvicorn/hypercorn terminates TLS itself, protocol, ciphers and groups come from Python's `ssl` module and the OpenSSL it links (check `ssl.OPENSSL_VERSION`).
- Proxy-to-app hop is plain HTTP by default: keep it on a private network, or add TLS/mTLS (service mesh) when it crosses hosts.
- **Outbound:** `httpx`/`requests`, async DB drivers (asyncpg `ssl`, aiomysql) inherit Python/OpenSSL defaults; never disable verification (`verify=False`).

## Post-quantum status

- FastAPI has no PQC features or roadmap. Hybrid `X25519MLKEM768` is negotiated by default by an OpenSSL 3.5+ proxy, or by uvicorn when the interpreter links OpenSSL 3.5+.
- Python < 3.15 exposes only single-curve `SSLContext.set_ecdh_curve`; see the cli-scripting `python` skill (`references/pqc-security.md`) for `set_groups` (3.15) and OpenSSL config.
- Exposed: TLS key exchange (harvest-now-decrypt-later) and RS256/ES256 JWTs (PyJWT); ML-DSA JOSE (RFC 9964) library support is unconfirmed. HMAC-signed cookies/HS256 with a long secret are not materially weakened.

## Actions

1. Terminate TLS on an OpenSSL 3.5+ proxy (TLS 1.3) and verify the negotiated group there.
2. Set `--forwarded-allow-ips` to the proxy addresses; never `"*"` on a directly reachable app.
3. Keep JWT signing keys asymmetric, short-lived and rotated via JWKS; store all secrets outside the image.
4. Require TLS on database/cache drivers and keep the proxy-to-app hop private or encrypted.

## Verification gaps

- FastAPI docs do not cover uvicorn's `--ssl-*` options or TLS defaults as of 2026-12-05.
- Starlette `SessionMiddleware` signing details not re-fetched this round.

## Sources

- https://fastapi.tiangolo.com/deployment/https/ (fetched 2026-12-05)
- https://fastapi.tiangolo.com/deployment/concepts/ (located via search 2026-12-05, not fetched)
- https://fastapi.tiangolo.com/deployment/docker/ (located via search 2026-12-05, not fetched)
