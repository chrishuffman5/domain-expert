# Flask Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Flask 3.1 docs). Documentation baseline, not a runtime audit: verify against the running version.

Read this for: `SECRET_KEY` and session cookie signing, key rotation, cookie flags, TLS termination for Flask/gunicorn, PQ status.

## Storage encryption

Flask provides **signing, not encryption**, and stores no data itself (databases, caches and server-side session stores handle their own at-rest encryption).

- **Session cookie:** Flask's default session lives entirely in a cookie "securely signed" with `SECRET_KEY`; the client can read but not alter it, so never put secrets in `session`. `SECRET_KEY` default is `None` (sessions fail until set); generate with `python -c 'import secrets; print(secrets.token_hex())'`.
- **Rotation:** `SECRET_KEY_FALLBACKS` (added 3.1) lists old keys still accepted for unsigning; the default implementation tests the last entry first, so order oldest to newest and prune after a period. Extensions using `SECRET_KEY` may not honor fallbacks yet.
- `PERMANENT_SESSION_LIFETIME` bounds signature age for permanent sessions.
- Never commit `SECRET_KEY`; load from environment or a secret manager.
- Extensions (Flask-Login remember cookies, Flask-WTF CSRF tokens) derive from the same `SECRET_KEY`; password hashing comes from Werkzeug/extension helpers chosen by the app.

## Transport encryption

- Production TLS terminates at a reverse proxy/LB or at the WSGI server (gunicorn `--certfile/--keyfile`), using Python's `ssl` and its linked OpenSSL when Python terminates. The dev server's `ssl_context` is for development only.
- Cookie defaults to change: `SESSION_COOKIE_SECURE = False` by default (set `True` once served over HTTPS); `SESSION_COOKIE_HTTPONLY = True` by default; `SESSION_COOKIE_SAMESITE = None` by default (set `'Lax'`, recommended, or `'Strict'`). `PREFERRED_URL_SCHEME` defaults to `'http'`: set `'https'` for URL generation outside requests.
- Behind a proxy, wrap the app with Werkzeug's `ProxyFix` set to the exact hop count so `request.scheme` is correct.
- **Outbound:** `requests`/`httpx` and DB drivers inherit Python/OpenSSL defaults; never disable verification.

## Post-quantum status

- Flask has no PQC features or roadmap. Hybrid `X25519MLKEM768` comes from an OpenSSL 3.5+ proxy, or from gunicorn when the interpreter links OpenSSL 3.5+ (check `ssl.OPENSSL_VERSION`). See the cli-scripting `python` skill (`references/pqc-security.md`) for `ssl` group control.
- HMAC session signing with a long random key is symmetric and not materially weakened by quantum attacks.
- Exposed: TLS key exchange (harvest-now-decrypt-later) and RS256/ES256 JWTs (Flask-JWT-Extended, PyJWT); ML-DSA JOSE (RFC 9964) library support is unconfirmed.

## Actions

1. Terminate TLS on an OpenSSL 3.5+ proxy (TLS 1.3) and verify the negotiated group there.
2. Set `SESSION_COOKIE_SECURE = True`, `SESSION_COOKIE_SAMESITE = 'Lax'`, `PREFERRED_URL_SCHEME = 'https'` in production config.
3. Keep `SECRET_KEY` long, random and external; rotate with `SECRET_KEY_FALLBACKS` (Flask 3.1+).
4. Move sensitive session data to a server-side store over TLS; keep JWT signing keys asymmetric, short-lived, rotated.

## Verification gaps

- The config page states signing only; the underlying library (itsdangerous) and its HMAC algorithm were not re-fetched 2026-12-05.
- Gunicorn TLS options are documented by gunicorn, not Pallets (not fetched; needs owner vetting as a source).

## Sources

- https://flask.palletsprojects.com/en/stable/config/ (fetched 2026-12-05)
- https://flask.palletsprojects.com/en/stable/web-security/ (linked from config page, not fetched)
- https://flask.palletsprojects.com/en/stable/changes/ (located via search 2026-12-05, not fetched)
