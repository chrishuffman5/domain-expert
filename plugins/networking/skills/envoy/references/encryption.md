# Envoy Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: where Envoy keeps keys, TLS defaults on listeners and clusters, certificate validation defaults, FIPS builds, hybrid ML-KEM defaults.

## Storage encryption

- Envoy stores no application data at rest. What it holds is configuration (bootstrap, xDS), certificates and private keys, access logs and the admin interface state.
- Private keys come from `TlsCertificate.private_key` (a `DataSource`: file path or inline) or a `pkcs12` bundle; `password` decrypts an encrypted private key. Dynamic secrets arrive over SDS, and file-based SDS secrets are watched for rotation.
- Envoy docs do not describe any encryption of secrets at rest. Protect key files with file permissions, a secrets manager feeding SDS, or a `private_key_provider` (BoringSSL private key method; Envoy names TPMs and TLS accelerators as examples) so the key never sits in Envoy's memory or disk.
- `private_key_provider.fallback` defaults to false; leave it false if the point of the provider is that the key stays in hardware.

## Transport encryption

- TLS library: BoringSSL by default; `--config=boringssl-fips` builds BoringSSL-FIPS (Linux x86_64 only; `--version` shows `BoringSSL-FIPS`). OpenSSL builds exist but are not covered by the Envoy security policy and lose HTTP/3. Envoy 1.40.0 removed AWS-LC as a selectable library.
- `TlsParameters` defaults through 1.40.x: minimum TLSv1_2 for both sides; maximum TLSv1_3 for servers (downstream) but **TLSv1_2 for clients (upstream)**. Pin `tls_maximum_protocol_version: TLSv1_3` on upstream contexts. The main branch (next release) raises the client maximum to TLSv1_3.
- **Insecure default:** certificate verification on upstream and downstream connections is off unless the validation context sets trusted CAs, and `trusted_ca` alone checks the chain but not the subject name. Always add SAN matching (`match_typed_subject_alt_names`) for upstreams.
- Other permissive defaults: if no certificate matches SNI Envoy can fall back to the first certificate; expired OCSP responses are accepted by default; session tickets are supported on server connections.
- mTLS: upstream contexts can present a client certificate; downstream client verification uses `validation_context` (`require_client_certificate` on the downstream context).
- ECDSA server certificates must be P-256, P-384 or P-521. Upstream contexts take a single certificate.
- Admin interface (`:9901`) is plain HTTP: bind it to localhost or a protected network, never expose it, because `/config_dump` can reveal secrets metadata.
- xDS/SDS to the control plane is gRPC: give the xDS cluster its own TLS transport socket, since SDS can carry private keys.
- `compliance_policies` in `TlsParameters` offers `CNSA2_202603` (ML-KEM-1024 only) and `CNSA1_202603` (ML-KEM-1024 or P-384).

## Post-quantum status

- Envoy 1.40.0 (2026-10-13) puts `X25519MLKEM768` in the default ECDH curves for downstream and upstream TLS, FIPS builds included. Upstream connections still stop at TLS 1.2 by default, so they negotiate it only with the maximum raised to TLSv1_3. Revert with runtime flag `envoy.reloadable_features.pqc_default_ecdh_curves: false` or an explicit `ecdh_curves`.
- Before 1.40 the defaults are `X25519`, `P-256` (FIPS: `P-256`): list `X25519MLKEM768` explicitly. The `common.proto` page still prints the old defaults; trust the 1.40.0 release notes.
- No ML-DSA certificate support is documented.
- Details, YAML, control-plane notes and verification: `references/pqc-security.md`.

## Actions

1. Upgrade to Envoy 1.40+ and raise the upstream maximum to TLSv1_3 (or set `ecdh_curves: ["X25519MLKEM768", "X25519", "P-256"]` on every TLS context), and check `ssl.curves.X25519MLKEM768` rises in `/stats`.
2. Turn on upstream certificate verification: `trusted_ca` plus SAN matching on every `UpstreamTlsContext`.
3. Pin `tls_minimum_protocol_version: TLSv1_2` (TLSv1_3 where clients allow) and `tls_maximum_protocol_version: TLSv1_3` on both legs.
4. Secure the xDS/SDS channel with mTLS, and keep the admin listener on localhost.
5. Keep private keys out of the bootstrap file: SDS from a secrets manager or a `private_key_provider`.

## Verification gaps

- Encryption of secrets at rest is not described in Envoy docs (2026-12-05).
- Whether QUIC (HTTP/3) listeners use the same PQ default was not stated separately.

## Sources

- https://www.envoyproxy.io/docs/envoy/latest/intro/arch_overview/security/ssl (TLS overview, verification defaults, FIPS, PQ default; fetched 2026-12-05)
- https://www.envoyproxy.io/docs/envoy/latest/api-v3/extensions/transport_sockets/tls/v3/common.proto (TlsParameters, private keys, compliance policies; fetched 2026-12-05)
- https://www.envoyproxy.io/docs/envoy/v1.40.0/version_history/v1.40/v1.40.0 (PQ default, AWS-LC removal; fetched 2026-12-05)
- https://github.com/envoyproxy/envoy/blob/v1.40.2/api/envoy/extensions/transport_sockets/tls/v3/common.proto (1.40 version defaults; fetched 2026-12-25)
- https://github.com/envoyproxy/envoy/pull/47225 (PR adding the PQ default and runtime flag; fetched 2026-12-05)
