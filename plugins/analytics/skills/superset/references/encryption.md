# Apache Superset Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Superset admin docs, "Securing Your Superset Installation for Production"). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Metadata database secrets:** `SECRET_KEY` "is used to sign all session cookies and encrypt sensitive information in the metadata database"; the security guide describes it as key material for stored DB credentials "(Fernet/AES)". Generate with a CSPRNG (docs example: `openssl rand -base64 42`); never ship the default.
- **Rotation:** mandatory after known or suspected compromise and when someone with access leaves. Procedure: set the old key as `PREVIOUS_SECRET_KEY` and the new one as `SECRET_KEY`, then run `superset re-encrypt-secrets` (checked against 6.1.0 on 2026-12-25).
- **Other secrets:** `GUEST_TOKEN_JWT_SECRET` signs embedded-dashboard guest tokens (rotate quarterly and after incidents); in 6.x the async-query token secret is `GLOBAL_ASYNC_QUERIES_JWT_SECRET`. 7.0 (release candidate) replaces it with `WEBSOCKET_JWT_SECRET`, which the websocket server can rotate with `PREVIOUS_JWT_SECRET`. Rotating a guest or 6.x async secret invalidates outstanding tokens.
- **Everything else** (metadata DB tables, Redis cache/results backend, Celery broker, uploaded CSVs) is stored by those backing services; Superset adds no at-rest encryption. Use the managed DB/Redis at-rest encryption and a secret manager for `superset_config.py` values.

## Transport encryption

- Superset "should always be deployed behind a reverse proxy" (Nginx, Traefik) or load balancer terminating HTTPS; "enforce TLS 1.2 or higher with strong, industry-standard cipher suites". Gunicorn/Flask behind it inherit Python's OpenSSL (see the backend `flask` skill).
- HSTS via proxy or Talisman. In 6.1.0 `config.py`, `TALISMAN_ENABLED` defaults to **`True`** (env var of the same name). The vendor securing guide still says it is disabled by default since 4.0; trust `config.py` and check response headers.
- Cookies: set `SESSION_COOKIE_SECURE = True`, `SESSION_COOKIE_HTTPONLY = True`, `SESSION_COOKIE_SAMESITE = 'Lax'` (`'None'` for iframe embedding requires Secure).
- Redis: docs example sets `ssl` and `ssl_cert_reqs='required'`. Metadata DB TLS is not covered in the guide: set it in `SQLALCHEMY_DATABASE_URI` driver parameters.
- Data-source connections: TLS is per SQLAlchemy driver in each database URI/extra parameters (e.g. `sslmode=verify-full` for PostgreSQL).

## Post-quantum status

- Superset has no PQC statement. Browser-side PQ key exchange depends on the proxy/LB (e.g. NGINX on OpenSSL 3.5+, where `X25519MLKEM768` is in the default group list); driver-side PQ depends on each driver's linked TLS library.
- Fernet (AES-128-CBC + HMAC-SHA256) for stored credentials and HMAC-signed cookies/JWTs are symmetric and not the urgent quantum target; the exposure is TLS key exchange (harvest-now-decrypt-later) on browser and warehouse legs.

## Actions

1. Terminate TLS on an OpenSSL 3.5+ proxy (TLS 1.2 minimum, 1.3 preferred) and verify the negotiated group.
2. Set a strong unique `SECRET_KEY` from a secret manager; re-encrypt stored credentials when rotating.
3. Enable Talisman or proxy HSTS and the secure cookie flags.
4. Require verified TLS on every database URI, the metadata DB and Redis/Celery.
5. Rotate `GUEST_TOKEN_JWT_SECRET` quarterly.

## Verification gaps

- `SQLALCHEMY_ENCRYPTED_FIELD_TYPE_ADAPTER` (custom field encryption) was not on the page read.
- Fernet internals (AES-128-CBC + HMAC) come from the Fernet spec, not Superset docs.

## Sources

- https://superset.apache.org/admin-docs/security/securing_superset/ (fetched 2026-12-05)
- https://superset.apache.org/admin-docs/configuration/configuring-superset/ (key rotation; checked 2026-12-25 against the 6.1.0 source of the page)
- https://github.com/apache/superset/blob/6.1.0/superset/config.py (Talisman default, checked 2026-12-25)
- https://superset.apache.org/docs/security/ (located via search 2026-12-05, not fetched)
