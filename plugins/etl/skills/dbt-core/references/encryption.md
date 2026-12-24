# dbt Core Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your adapter and driver versions.

## Storage encryption

- **dbt Core encrypts nothing itself.** It runs on your host and writes plain files.
- **`profiles.yml`** (looked up via `--profiles-dir`, the project root, then `~/.dbt/`, the recommended location) holds connection settings; docs show literal passwords in examples. Use `{{ env_var('ADAPTER_PASSWORD') }}` instead.
- **`.env` files** are auto-loaded from the working directory (v1.12+, VS Code extension, dbt v2); shell variables win. Add `.env` to `.gitignore` (new `dbt init` projects on v1.12+ do this).
- **`DBT_ENV_SECRET_`** prefix scrubs a variable from logs and error messages.
- **`target/` artifacts and `logs/dbt.log`** contain compiled SQL and can contain data from seeds, tests and `run_query`. Protect them with disk encryption and CI artifact retention limits.
- Data at rest in the warehouse is the warehouse's encryption (see the database plugin).

## Transport encryption

- dbt compiles SQL; the **adapter's driver** opens the warehouse connection, so TLS settings are adapter-specific profile keys; check each adapter's setup page under docs.getdbt.com.
- Driver stacks differ: Python `ssl`/OpenSSL for pure-Python drivers; ODBC, JVM or Go drivers bring their own TLS.

## Post-quantum status

- No dbt Labs PQC statement on the pages read (2026-12-05).
- PQ key exchange is decided per adapter driver: OpenSSL 3.5+ offers hybrid `X25519MLKEM768` by default; OpenSSL 3.0, JDK JSSE (needs JDK 27+ or 25.0.5+, JEP 527) and ODBC drivers on other stacks are classical unless their own docs say otherwise.
- The warehouse connection carries query results, seeds and snapshots: that is the harvest-now-decrypt-later exposure.

## Actions

1. Keep secrets out of `profiles.yml` with `env_var()`, `DBT_ENV_SECRET_` names and a gitignored `.env`; prefer key-pair or OAuth auth with rotation.
2. Require verified TLS in every target's adapter settings (no `sslmode=disable`/`prefer`).
3. Check `python -c "import ssl; print(ssl.OPENSSL_VERSION)"` in the image running `dbt build`, and identify drivers that do not use Python's OpenSSL.
4. Restrict and expire `target/` and `logs/` in CI artifacts.

## Verification gaps

- Adapter-level TLS defaults were not fetched in this pass; check the adapter's setup page.

## Sources

- https://docs.getdbt.com/docs/core/connect-data-platform/connection-profiles (fetched 2026-12-05)
- https://docs.getdbt.com/docs/build/environment-variables (fetched 2026-12-05)
