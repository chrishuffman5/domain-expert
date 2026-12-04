# Rust Web (Axum / Actix Web): Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Axum (via `axum-server`/`tokio-rustls`/`hyper-rustls`), Actix Web (`rustls` or `openssl` feature), and `reqwest` clients do not implement TLS themselves. PQC is decided by the **TLS backend crate and its crypto provider**:

- **rustls + aws-lc-rs provider** (rustls default provider): hybrid PQ key exchange available and preferred.
- **rustls + ring provider**: X25519MLKEM768 is documented as available with the aws-lc-rs provider; no ML-KEM in the ring provider found [UNVERIFIED].
- **native-tls / openssl crate**: inherits the system OpenSSL (3.5+ needed for ML-KEM groups) or SChannel/Security.framework.

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| HTTPS termination in-process (rustls `ServerConfig`) | TLS 1.3 key exchange | Harvest-now-decrypt-later | High |
| Outbound `reqwest` / `hyper` / `tonic` / `sqlx` TLS | TLS key exchange | Harvest-now-decrypt-later | High |
| mTLS between services | ECDSA/RSA/Ed25519 certs | Forgery later | Medium |
| JWT (`jsonwebtoken`, `josekit`) | HS256 (symmetric, fine with 256-bit secret) / RS256 / ES256 / EdDSA | Asymmetric tokens forgeable later | Medium |
| Release/crate signing | Ed25519/ECDSA | Long-lived trust | Medium |

## Vendor PQC status

- **rustls 0.23.22+**: ML-KEM key exchange moved from the `rustls-post-quantum` crate into rustls itself; the `prefer-post-quantum` cargo feature controls whether ML-KEM hybrid is preferred. Source: rustls-post-quantum README.
- **rustls latest 0.23.x (aws-lc-rs provider)**: `DEFAULT_KX_GROUPS = [X25519MLKEM768, SECP384R1, X25519, SECP256R1]` (hybrid first). `ALL_KX_GROUPS` additionally contains `SECP256R1MLKEM768`, `MLKEM768`, `MLKEM1024`. Pure `MLKEM768` is not in the default list ("by default MLKEM768 is only offered in hybrid with X25519"). With the `fips` feature, defaults are filtered to FIPS-approved groups. Source: rustls `src/crypto/aws_lc_rs/mod.rs`.
- **rustls 0.23.37** added ML-KEM-1024 key exchange. Source: rustls GitHub releases.
- **rustls 0.23.44** (Sep 2026): ML-DSA certificate verification enabled by default in the aws-lc-rs provider; intended for private PKIs (not in public WebPKI). Source: rustls GitHub releases; Phoronix (secondary).
- **AWS-LC FIPS 3.0** is the first FIPS 140-3 validated module to include ML-KEM, per AWS (relevant when building rustls with `fips`). Source: AWS Security Blog.
- **AWS SDK for Rust**: service crates published after 2025-08-29 enable and prefer PQ TLS by default. Source: AWS SDK PQ TLS guide.
- **JWT:** ML-DSA for JOSE/COSE is published as RFC 9964; `jsonwebtoken` ML-DSA support not found [UNVERIFIED].

## Configuration

```toml
# Cargo.toml: keep the aws-lc-rs provider (default for rustls 0.23)
rustls = { version = "0.23", default-features = true }      # includes aws_lc_rs
# Never switch to ring-only purely for build convenience if PQ key exchange matters.
```

```rust
// Server: use the provider defaults; don't hand-roll kx_groups unless needed.
let provider = rustls::crypto::aws_lc_rs::default_provider();
let config = rustls::ServerConfig::builder_with_provider(provider.into())
    .with_protocol_versions(&[&rustls::version::TLS13])?
    .with_no_client_auth()
    .with_single_cert(certs, key)?;
```

- If you construct a custom `CryptoProvider` with explicit `kx_groups`, include `rustls::crypto::aws_lc_rs::kx_group::X25519MLKEM768` first.
- Check `cargo tree -i ring` and `cargo tree -i aws-lc-rs` to see which provider each TLS stack actually uses; `reqwest` with `rustls-tls` and `axum-server` may pull different providers. Install a process-wide default with `CryptoProvider::install_default` to avoid mismatch.
- Actix Web with the `openssl` feature: PQ depends on linked OpenSSL; set groups via `SslAcceptorBuilder::set_groups_list("X25519MLKEM768:X25519:P-256")` [method name per `openssl` crate; UNVERIFIED].
- Upgrade rustls to the newest 0.23.x; security fixes in 0.23.46 touched key-share handling.

## Verification

```bash
cargo tree -e features -i rustls | grep -E 'aws_lc_rs|ring|prefer-post-quantum'
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>/dev/null | grep -i 'group\|Temp Key'
```

In code, `ServerConnection::negotiated_key_exchange_group()` exposes the group after handshake [UNVERIFIED method name; check docs.rs for your rustls version]. Log it once per connection in staging.

## Interim hardening

- TLS 1.3 only for internal services.
- Use HS256 with a 256-bit random secret only for single-service tokens; for multi-party tokens use asymmetric keys with short lifetimes and JWKS rotation.
- Behind a load balancer that terminates TLS, PQC is decided there; verify the LB, not the app.

## Gaps and roadmap

- ML-DSA server certificates are not usable on the public web; use only in private PKI.
- ring provider PQ roadmap not found [UNVERIFIED].

## Sources

- https://docs.rs/crate/rustls/latest/source/src/crypto/aws_lc_rs/mod.rs (fetched 2026-12-04)
- https://docs.rs/crate/rustls/latest/source/src/manual/defaults.rs (fetched 2026-12-04)
- https://docs.rs/crate/rustls-post-quantum/0.2.4 (fetched 2026-12-04)
- https://github.com/ctz/rustls/releases (fetched 2026-12-04)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04)
- https://aws.amazon.com/blogs/security/aws-lc-fips-3-0-first-cryptographic-library-to-include-ml-kem-in-fips-140-3-validation (fetched 2026-12-04, search listing only)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04)
- https://phoronix.com/news/Rustls-0.23.44-Released (secondary) (fetched 2026-12-04)
