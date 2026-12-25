# Rust Web -- Versions and Breaking Changes

Checked in December 2026. Rust ships a new stable release every six weeks and supports only the newest one. The current release is 1.101.0 (2026-12-24). Its Docker image tag was not published yet on 2026-12-25, so the Dockerfiles here use `rust:1.100-slim`.

## Current crates

| Crate | Version | Minimum Rust |
|---|---|---|
| `axum` | 0.8.9 | 1.80 |
| `actix-web` / `actix-ws` | 4.25.0 / 0.5.0 | 1.89 |
| `tokio` | 1.55.0 | 1.85 |
| `tower-http` | 0.7.1 | 1.65 |
| `sqlx` | 0.9.1 | 1.94 |
| `sea-orm` | 2.0.4 | 1.94 |
| `diesel` / `diesel-async` | 2.4.1 / 0.10.1 | 1.88 |
| `reqwest` | 0.13.5 | 1.85 |
| `jsonwebtoken` | 12.0.0 | 1.88 |
| `thiserror` | 2.0.24 | 1.77 |

## Axum 0.7 to 0.8

| Change | Action |
|---|---|
| Path syntax is `/{id}` and `/{*path}` | Replace `/:id` and `/*path`. The old syntax panics at startup, so one test that builds the router finds it |
| `FromRequest` and `FromRequestParts` use native `async fn` | Remove `#[async_trait]` from custom extractors |
| `Option<Path<T>>` rejects bad values | Do not use it to ignore parse errors |
| `ws::Message` holds `Bytes` and `Utf8Bytes` | Add `.into()` to `String` and `Vec<u8>` values |
| `Host` extractor moved to `axum-extra` | Change the import |
| Handlers and services must be `Sync` | Wrap `!Sync` state |

Most crates that extend Axum pin one minor version. If a trait bound fails for no clear reason, run `cargo tree -d` and look for two `axum` or `tower-http` versions.

## Actix Web 4.x

- `actix-web-actors` is deprecated. Move WebSocket code to `actix-ws`.
- `middleware::from_fn` replaces most custom `Transform` implementations.
- 4.22: `Json` and `Form` return 415 for a wrong content type.
- 4.25: 405 is returned only for a method mismatch. Other failed guards return 404. `ServiceRequest` debug output now hides `Authorization`, `Proxy-Authorization` and `Cookie` values.

## tower-http 0.6 to 0.7

- `TimeoutLayer::new` is deprecated. Use `TimeoutLayer::with_status_code`.
- `CsrfLayer`, `RequestBodyDeadlineLayer`, and `ResponseBodyDeadlineLayer` are new.
- `ServeFile` and `ServeDir` return 404 for a file path with a trailing slash.

## SQLx 0.8 to 0.9

- `query*()` functions take `&'static str` or `AssertSqlSafe(...)`. The compiler now stops `format!()` queries.
- Combined runtime and TLS features such as `runtime-tokio-native-tls` are gone. Enable one `runtime-*` and one `tls-*` feature.
- Regenerate `.sqlx/` after the upgrade. Nullability inference for some Postgres queries changed.
- `PgConnectOptions::options()` escapes values itself. Remove manual escaping.

## reqwest 0.12 to 0.13

- `rustls` with aws-lc is the default TLS backend. The `rustls-tls` feature is now `rustls`.
- Certificates are checked with the platform verifier, so a `scratch` image needs CA certificates.
- `.query()` and `.form()` need the `query` and `form` features.

## jsonwebtoken 9 to 12

- 10: a crypto provider is required. Enable `aws_lc_rs` or `rust_crypto`.
- 11: `insecure_disable_signature_validation` is removed.
- 12: empty HMAC keys are rejected, and so are tokens with unknown critical headers.

## Sources

- https://docs.rs/crate/axum/latest
- https://docs.rs/crate/actix-web/latest
- https://docs.rs/crate/tower-http/latest
- https://docs.rs/crate/sqlx/latest
- https://docs.rs/crate/reqwest/latest
- https://docs.rs/crate/jsonwebtoken/latest
- https://docs.rs/tokio/latest/tokio/sync/struct.Mutex.html
