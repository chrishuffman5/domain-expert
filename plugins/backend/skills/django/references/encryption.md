# Django Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Django 6.0 docs). Documentation baseline, not a runtime audit: verify against the running version.

Read this for: `SECRET_KEY` and signing, session storage, password hashing, HTTPS settings behind a proxy, PQ status.

## Storage encryption

Django provides **signing and hashing, not encryption**. It has no built-in field- or database-level encryption; at-rest encryption is the database's or volume's job (see the database plugin skills).

- **Signing:** `django.core.signing` (`Signer`, `TimestampSigner`, `signing.dumps`) uses `SECRET_KEY` with `algorithm='sha256'` by default. Signed values are JSON + base64, **readable by anyone**: tamper-evident only. JSON (not pickle) is used so a leaked key does not become code execution.
- **Key rotation:** move the old key into `SECRET_KEY_FALLBACKS` (validates, never signs) and remove it "in a timely manner". Load `SECRET_KEY` from the environment or a file, never source control; database passwords deserve the same protection.
- **Sessions:** default backend is the database (`django_session`), stored "in an encoded format": not encrypted. `signed_cookies` backend: "signed but not encrypted", readable by the client, not invalidated on logout, replayable until `SESSION_COOKIE_AGE`. Keep `SESSION_COOKIE_HTTPONLY = True`.
- **Passwords:** default `PASSWORD_HASHERS[0]` is `PBKDF2PasswordHasher` (PBKDF2-SHA256; iterations raised each release, value not stated on the page). `Argon2PasswordHasher` (Argon2id, needs `django[argon2]`) and `ScryptPasswordHasher` are available; put the preferred one first and keep the others for upgrade-on-login.
- Cache servers often have weak authentication: restrict them to app servers; cached data is stored as the backend keeps it, with no Django-level encryption.

## Transport encryption

- Django does not terminate TLS. The web server/proxy (nginx, cloud LB) or the WSGI/ASGI server (gunicorn, uvicorn) does, using Python's `ssl` (OpenSSL) when it terminates itself.
- Settings once HTTPS is in front: `SECURE_SSL_REDIRECT = True` (or redirect at the proxy), `SESSION_COOKIE_SECURE = True`, `CSRF_COOKIE_SECURE = True`, `SECURE_HSTS_SECONDS` / `SECURE_HSTS_INCLUDE_SUBDOMAINS` / `SECURE_HSTS_PRELOAD` (or HSTS at the web server).
- `SECURE_PROXY_SSL_HEADER`: set only when a proxy you control always sets/strips the header; Django warns that getting it wrong causes CSRF vulnerabilities.
- **Outbound:** database drivers (psycopg `sslmode`, mysqlclient `ssl`), email (`EMAIL_USE_TLS`/`EMAIL_USE_SSL`) and `requests`/`httpx` each configure their own TLS; the deployment checklist does not cover database TLS.
- Insecure defaults to know: cookie `Secure` flags are off and `SECURE_SSL_REDIRECT` is off until you set them; `manage.py check --deploy` reports them.

## Post-quantum status

- Django docs have no PQC content. Hybrid `X25519MLKEM768` comes from the TLS terminator: OpenSSL 3.5+ nginx/LB, or a Python whose `ssl` links OpenSSL 3.5+ (check `ssl.OPENSSL_VERSION`). See the cli-scripting `python` skill (`references/pqc-security.md`) for `ssl` group control.
- HMAC-SHA256 signing with a long random `SECRET_KEY` and PBKDF2/Argon2 password hashes are symmetric constructions, not materially weakened by quantum attacks.
- Exposed: TLS key exchange (harvest-now-decrypt-later) and any RS256/ES256 JWTs (SimpleJWT, PyJWT); ML-DSA JOSE (RFC 9964) library support is unconfirmed.

## Actions

1. Terminate TLS on an OpenSSL 3.5+ proxy/LB (TLS 1.3) and verify the negotiated group there.
2. Run `manage.py check --deploy`; set secure cookie flags, HSTS and a correct `SECURE_PROXY_SSL_HEADER`.
3. Keep `SECRET_KEY` long, random, out of source control; rotate via `SECRET_KEY_FALLBACKS`.
4. Never store secrets in signed cookies or sessions expecting confidentiality; use server-side sessions and encrypt sensitive columns in the database layer or app.
5. Require TLS on database and cache connections in settings; encrypt database volumes and backups.

## Verification gaps

- Default PBKDF2 iteration count for 6.0 not stated on the passwords page as of 2026-12-05.
- No vendor statement on built-in field encryption (none exists in core; third-party packages need vetting).

## Sources

- https://docs.djangoproject.com/en/6.0/topics/signing/ (fetched 2026-12-05)
- https://docs.djangoproject.com/en/6.0/topics/http/sessions/ (fetched 2026-12-05)
- https://docs.djangoproject.com/en/6.0/topics/auth/passwords/ (fetched 2026-12-05)
- https://docs.djangoproject.com/en/6.0/howto/deployment/checklist/ (fetched 2026-12-05)
- https://docs.djangoproject.com/en/6.0/topics/security/ (fetched 2026-12-05)
- https://docs.djangoproject.com/en/6.0/ref/settings/ (located via search 2026-12-05, not fetched)
