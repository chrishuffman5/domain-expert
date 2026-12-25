# Metabase Encryption and Post-Quantum Status

> Baseline from Metabase documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Metabase version (OSS, Pro/Enterprise self-hosted, or Metabase Cloud).

## Storage encryption

- **Stored data-source credentials:** set `MB_ENCRYPTION_SECRET_KEY` (at least 16 characters; docs suggest `openssl rand -base64 32`) and Metabase encrypts saved database connection details in the application database with AES256 + SHA512. The self-hosting guide says it also covers MFA secrets.
- **Not on unless configured:** without the key, connection details are stored unencrypted. Setting the key on an existing instance requires running `enable-encryption` once; Metabase will not start with a key set on an unencrypted application DB and never encrypts existing data on its own.
- **Newer releases:** set `MB_DISABLE_LEGACY_STARTUP_ENCRYPTION=true` on 58.33.1+, 63.16.9+ or 64+.
- **Rotation:** back up, stop Metabase, run `rotate-encryption-key` with the current key in `MB_ENCRYPTION_SECRET_KEY` and the new key as the parameter; pass `""` to remove encryption. Losing the key means re-entering every connection in Admin.
- **Sessions:** `MB_SESSION_SECRET_KEY` (16+ random characters) signs stored session-key hashes, so DB access alone cannot mint sessions; changing it logs everyone out.
- **Everything else** (questions, dashboards, cached results in the app DB, backups): encrypt the application database, warehouse and backup storage at the infrastructure layer.
- **Metabase Cloud:** sensitive data (connection strings, settings) encrypted at row level with AES256/SHA512; "key management is in place" with no detail; BYOK not offered on the page read.

## Transport encryption

- **Browser/API:** terminate TLS at a proxy/LB (recommended), set `MB_SITE_URL=https://<host>` and `MB_REDIRECT_ALL_REQUESTS_TO_HTTPS=true`, send `X-Forwarded-Proto: https`, and restrict the HTTP port to the proxy.
- **Built-in HTTPS (Jetty):** `MB_JETTY_SSL=true`, `MB_JETTY_SSL_PORT`, `MB_JETTY_SSL_KEYSTORE` (Java KeyStore), `MB_JETTY_SSL_KEYSTORE_PASSWORD`. No documented truststore, mTLS, TLS-version or cipher settings; TLS comes from the bundled JVM (SunJSSE).
- **Application DB and data sources:** docs say use TLS with certificate validation for both; per-driver SSL options (JDBC) are on the SSL certificate page.
- **Metabase Cloud:** TLS 1.2 or higher.

## Post-quantum status

- No Metabase PQC statement (security page and self-hosting guide fetched 2026-12-05).
- Built-in Jetty HTTPS inherits the JDK: hybrid ML-KEM is on by default in JDK 27+ and 25.0.5+ (JEP 527). The official `v0.66.3.3` image ships Temurin 25.0.5.1, and a test run of its built-in HTTPS negotiated `X25519MLKEM768` over TLS 1.3 with no extra settings (2026-12-25).
- Put a PQ-capable proxy (OpenSSL 3.5+, which offers X25519MLKEM768 by default) in front for the browser leg. JDBC legs stay classical unless the JDK, the JDBC driver and the database all negotiate a hybrid group.
- At-rest AES256 is symmetric (not the urgent quantum target).

## Actions

1. Set `MB_ENCRYPTION_SECRET_KEY` (32+ random bytes), run `enable-encryption` on existing instances, and store/back up the key outside the app DB host.
2. Terminate TLS on a proxy, force HTTPS redirects, and block direct access to the Jetty port.
3. Enable SSL with certificate validation on the application DB and every data-source connection.
4. Encrypt app-DB, warehouse and backup volumes at the infrastructure layer.
5. Verify the public endpoint: `openssl s_client -connect metabase.example.com:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Default TLS versions/ciphers of the built-in Jetty listener, Metabase Cloud BYOK and hosting details: not stated on the pages read as of 2026-12-05.

## Sources

- https://www.metabase.com/docs/latest/databases/encrypting-details-at-rest (fetched 2026-12-05)
- https://www.metabase.com/docs/latest/installation-and-operation/security-best-practices-self-hosting (fetched 2026-12-05)
- https://www.metabase.com/docs/latest/configuring-metabase/customizing-jetty-webserver (fetched 2026-12-05)
- https://www.metabase.com/security (fetched 2026-12-05)
- https://www.metabase.com/docs/latest/databases/ssl-certificates (located via search 2026-12-05, not fetched)
