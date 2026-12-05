# Rust Web (Axum / Actix Web) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (rustls 0.23.47 on docs.rs). Documentation baseline, not a runtime audit: verify against `Cargo.lock`.

Read this for: which TLS backend/provider an Axum or Actix service actually uses, PQ key exchange defaults, FIPS builds, secrets and session handling.

## Storage encryption

Axum, Actix Web and Tokio store nothing encrypted on your behalf: no framework credentials store, encrypted config or field encryption.

- Secrets (TLS keys, JWT keys, DB URLs) come from env/files/secret managers you choose; never bake them into the static binary or the scratch image.
- Cookie sessions: use a crate that encrypts (AEAD) as well as signs when the cookie holds anything sensitive; signed-only cookies are client-readable. Session crates are third-party; vet them.
- Passwords: Argon2id/bcrypt/scrypt crates (third-party; vet); never plain SHA-2.
- At-rest encryption of databases, caches and volumes is the datastore's job (see the database plugin skills).

## Transport encryption

- The frameworks do not implement TLS. The backend decides: **rustls** (Axum via `axum-server`/`tokio-rustls`/`hyper-rustls`; Actix `rustls` feature; `reqwest` `rustls-tls`) or **native-tls/openssl** (system OpenSSL, SChannel, Security.framework).
- rustls implements TLS 1.2 and TLS 1.3 for clients and servers; TLS 1.2 is behind the default-on `tls12` feature. Pin TLS 1.3 with `with_protocol_versions(&[&rustls::version::TLS13])` for internal services.
- Default crypto provider is aws-lc-rs; `ring` is optional (`ring` feature). The `fips` feature (off by default) restricts to FIPS 140-3-approved cryptography via aws-lc-rs.
- Mixed providers are a common bug: `reqwest` and the server stack can pull different providers. Install one process-wide `CryptoProvider` and check `cargo tree -i ring` / `cargo tree -i aws-lc-rs`.
- mTLS: configure a client-certificate verifier on the rustls `ServerConfig` instead of `with_no_client_auth()`, and client certs on the client config.
- Behind a TLS-terminating proxy/LB, the proxy decides protocol and groups.

## Post-quantum status

- rustls + aws-lc-rs prefers hybrid `X25519MLKEM768` by default (`prefer-post-quantum` feature, on by default; only reorders `DEFAULT_KX_GROUPS`). A custom `kx_groups` list without it drops PQ.
- ring provider: PQ default not documented [UNVERIFIED]; openssl backend: PQ only with system OpenSSL 3.5+.
- rustls 0.23.44+ verifies ML-DSA certificates by default (private PKI only).
- Confirm per connection with `negotiated_key_exchange_group()` on `CommonState`.
- Details and snippets: `pqc-security.md`.

## Actions

1. Keep rustls on the aws-lc-rs provider at the newest 0.23.x; install a single process-wide provider.
2. Never hand-roll `kx_groups` without `X25519MLKEM768`; never disable `prefer-post-quantum`.
3. Pin TLS 1.3 for internal traffic; require mTLS between services.
4. With the Actix `openssl` feature or `native-tls`, confirm the system OpenSSL is 3.5+ (or switch to rustls).
5. Log `negotiated_key_exchange_group()` in staging; verify the proxy separately where it terminates TLS.

## Verification gaps

- ring provider ML-KEM support and roadmap not stated on docs.rs as of 2026-12-05.
- Whether ML-KEM is inside the FIPS-validated AWS-LC boundary is not stated in rustls docs.
- tokio.rs and actix.rs TLS pages not fetched this pass (budget); claims above rest on rustls docs.

## Sources

- https://docs.rs/rustls/latest/rustls/ (fetched 2026-12-05)
- https://docs.rs/rustls/latest/rustls/struct.CommonState.html (fetched 2026-12-05)
- https://docs.rs/crate/rustls/latest/source/src/crypto/aws_lc_rs/mod.rs (fetched 2026-12-04)
- https://github.com/rustls/rustls/releases (fetched 2026-12-04)
