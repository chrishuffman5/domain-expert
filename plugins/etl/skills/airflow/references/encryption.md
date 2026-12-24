# Apache Airflow Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (docs show Airflow 3.4.0 as stable). Documentation baseline, not a runtime audit: verify against the running version and image.

## Storage encryption

- **Connections and Variables**: passwords in the metadata DB are encrypted with Fernet, "symmetric ... authenticated cryptography" (Airflow docs name no cipher; the AES-128-CBC + HMAC detail comes from the Fernet spec, not fetched here).
  - Key: `[core] fernet_key` / `AIRFLOW__CORE__FERNET_KEY`. First startup writes a unique key into the generated `airflow.cfg`.
  - Changing the key without rotation breaks decryption. Rotate: set `new_key,old_key`, run `airflow rotate-fernet-key`, then set `new_key` only.
  - The Fernet page mentions connection and variable passwords only; it does not state that the connection `extra` JSON is encrypted. `[core] hide_sensitive_var_conn_fields` (default `True`) only masks sensitive keys in the UI and task logs.
- **Secrets backends** (Vault, AWS Secrets Manager, GCP Secret Manager, Azure Key Vault) keep credentials out of the metadata DB entirely; at-rest protection is then the backend's.
- **Metadata DB itself** (`[database] sql_alchemy_conn`, default SQLite): Airflow adds no encryption; use the database's own at-rest encryption (see the database plugin skills).
- **Task logs / XCom / remote logging buckets**: no Airflow-level encryption; rely on the storage target (S3/GCS/Blob SSE). Never put secrets in XCom.

## Transport encryption

- **API server / UI** (Airflow 3): TLS is off until both `[api] ssl_cert` and `[api] ssl_key` are set (defaults empty). `[api] ssl_ca_file` sets the CA. TLS versions are not stated.
- **Workers to Execution API**: point `[core] execution_api_server_url` at `https://.../execution/`; Task SDK client certs via `[api] client_ssl_cert` / `[api] client_ssl_key` (mTLS-capable).
- **Metadata DB**: TLS is configured in the SQLAlchemy URL or `[database] sql_alchemy_connect_args` (driver-specific, e.g. `sslmode=verify-full` for PostgreSQL); not on by default.
- **Hooks/operators**: every outbound connection uses the provider's client library, normally Python `ssl` over the interpreter's OpenSSL. Celery broker TLS lives in the Celery provider config.

## Post-quantum status

- No Airflow PQC statement on the pages read (2026-12-05).
- PQ key exchange is decided by the image's OpenSSL: 3.5+ offers hybrid `X25519MLKEM768` by default; 3.0 stays classical. Java/Go/Spark jobs launched from Airflow use their own runtimes.
- Fernet is symmetric (not Shor-exposed); the exposure is TLS on the metadata DB, secrets-backend and data-moving hook connections.

## Actions

1. Move credentials to a secrets backend; otherwise set an explicit `fernet_key` from a secret store and rotate with `airflow rotate-fernet-key`.
2. Enable TLS on the API server (`[api] ssl_cert`/`ssl_key`) and use an `https` `execution_api_server_url`; consider client certs for workers.
3. Require TLS with certificate verification on the metadata DB and every hook connection.
4. Check `python -c "import ssl; print(ssl.OPENSSL_VERSION)"` in scheduler, API server and worker images; prefer OpenSSL 3.5+ bases.

## Verification gaps

- Fernet behaviour when `fernet_key` is empty, connection `extra` encryption, TLS versions for the API server, and Celery broker TLS options: not stated in the pages read as of 2026-12-05 (the configuration reference was truncated before `[celery]`/`[logging]`).

## Sources

- https://airflow.apache.org/docs/apache-airflow/stable/security/secrets/fernet.html (fetched 2026-12-05)
- https://airflow.apache.org/docs/apache-airflow/stable/configurations-ref.html (fetched 2026-12-05, partial)
- https://airflow.apache.org/docs/apache-airflow/stable/howto/run-with-self-signed-certificate.html (fetched 2026-12-05)
