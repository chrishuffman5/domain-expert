# Envoy Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Envoy's TLS is provided by **BoringSSL** (or BoringSSL-FIPS in FIPS builds). Hybrid ML-KEM key exchange is selected through the `ecdh_curves` list in `TlsParameters` of the TLS transport socket, separately for downstream (client-facing) and upstream (backend) contexts. Control planes (Istio, Consul, Envoy Gateway, OpenShift Service Mesh) set the same field on your behalf.

## Quantum exposure inventory

| Use of public-key crypto | Envoy config | Quantum risk | Urgency |
|---|---|---|---|
| Downstream TLS termination (edge/ingress, gateway listeners) | `DownstreamTlsContext.common_tls_context.tls_params` | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| Upstream TLS / mTLS to clusters | `UpstreamTlsContext.common_tls_context.tls_params` | HNDL on the backend leg; upstream max TLS version defaults to 1.2 through 1.40.x | **Urgent** across untrusted networks |
| Service mesh mTLS (sidecar to sidecar, SPIFFE identities) | Set by Istio/Consul via SDS | HNDL of east-west traffic; identity forgery later | **Urgent** for key exchange; workload cert signatures lower |
| Certificates via SDS, validation contexts | `tls_certificate`, `validation_context` | RSA/ECDSA forgery later; mesh CA roots are long-lived | Lower; plan CA rotation |
| xDS control-plane gRPC (TLS to management server) | bootstrap `transport_socket` on xDS cluster | HNDL of configuration and secrets pushed over xDS | Medium-high: SDS can carry private keys |
| JWT authn filter | `jwt_authn` JWKS | Token forgery later | Low; follows IdP |
| QUIC/HTTP3 listeners | `QuicDownstreamTransport` | Same as TLS 1.3 key exchange | Urgent where used |

## Vendor PQC status

- Envoy exposes TLS group selection through `TlsParameters.ecdh_curves`; Consul's PQC guide verifies hybrid support by checking that the Envoy `config_dump` contains `ecdh_curves` with `X25519MLKEM768` and `X25519`. [HashiCorp Consul docs]
- Observed working builds (not a minimum-version guarantee): Envoy **1.37.6, 1.38.4, 1.39.1** (BoringSSL) and **1.38.4, 1.39.1** BoringSSL-FIPS (`fips1403` image variants) negotiate `X25519MLKEM768`. "An ordinarily compatible Envoy version is not sufficient evidence of hybrid support." [HashiCorp Consul docs]
- **Envoy 1.40.0 (2026-10-13)** added `X25519MLKEM768` to the default ECDH curves for upstream and downstream TLS, FIPS builds included; set runtime flag `envoy.reloadable_features.pqc_default_ecdh_curves` to `false` to revert, or set `ecdh_curves` explicitly. It adds about 1 KB to ClientHello/ServerHello. [Envoy 1.40.0 release notes; Envoy TLS arch overview]
- Upstream TLS maximum: through 1.40.x `tls_maximum_protocol_version` defaults to **TLSv1_2 for clients** and TLSv1_3 for servers, so the upstream PQ curve default is inert until you raise the maximum. The main branch (unreleased; shown by the `latest` docs) changes the client default to TLSv1_3, revertible with `envoy.reloadable_features.default_client_tls_max_version_is_1_3`. [Envoy source, v1.40.2 and main]
- Default `ecdh_curves` before 1.40: `X25519` and `P-256` (non-FIPS), `P-256` (FIPS), i.e. no PQ group unless configured. The `common.proto` reference fetched 2026-12-05 still prints these pre-1.40 defaults; the 1.40.0 release notes and TLS arch overview supersede it. `common.proto` also lists `compliance_policies` (`CNSA2_202603`: ML-KEM-1024 only for key agreement; `CNSA1_202603`: ML-KEM-1024 or P-384). [Envoy docs]
- Red Hat OpenShift Service Mesh 3.2.1+/3.3 documents quantum-secure gateways (Envoy-based) where a non-PQ client fails with "ssl/tls alert handshake failure" when PQ-only groups are configured. [Red Hat docs]
- Consul 2.1+ supports PQ TLS for its Envoy data plane via mesh config. [HashiCorp]
- **PQC certificates (ML-DSA)**: no Envoy documentation found for ML-DSA certificate serving or validation. [UNVERIFIED: no vendor statement]
- **FIPS**: a FIPS build negotiating ML-KEM "does not establish that the configuration meets your compliance requirements" (HashiCorp). Check the BoringCrypto module certificate in use.

## Configuration

### Downstream (client-facing)

```yaml
transport_socket:
  name: envoy.transport_sockets.tls
  typed_config:
    "@type": type.googleapis.com/envoy.extensions.transport_sockets.tls.v3.DownstreamTlsContext
    common_tls_context:
      tls_params:
        tls_minimum_protocol_version: TLSv1_2
        tls_maximum_protocol_version: TLSv1_3
        ecdh_curves: ["X25519MLKEM768", "X25519", "P-256"]   # PQ hybrid first, classical fallback
      tls_certificate_sds_secret_configs:
      - name: server_cert
```

### Upstream (to backends / mesh peers)

```yaml
transport_socket:
  name: envoy.transport_sockets.tls
  typed_config:
    "@type": type.googleapis.com/envoy.extensions.transport_sockets.tls.v3.UpstreamTlsContext
    sni: backend.internal
    common_tls_context:
      tls_params:
        tls_minimum_protocol_version: TLSv1_3
        tls_maximum_protocol_version: TLSv1_3        # required: upstream max defaults to 1.2 through 1.40.x
        ecdh_curves: ["X25519MLKEM768", "X25519"]
```

### Control planes

- **Consul 2.1+**: set both mesh TLS group lists to `X25519MLKEM768` and `X25519` and pin TLS 1.3 (see Consul "Configure post-quantum TLS").
- **Istio / OpenShift Service Mesh**: enable PQC on the `Istio` resource per the Red Hat "Installing service mesh with post-quantum cryptography" chapter, then attach gateways. Istio's own mesh-wide setting name is out of scope here; see the `istio` skill. [UNVERIFIED field names]
- **Envoy Gateway**: configure TLS settings on `ClientTrafficPolicy` (downstream) and `BackendTLSPolicy`/`BackendTrafficPolicy` (upstream). `ClientTrafficPolicy.spec.tls.ecdhCurves` and `EnvoyProxy.spec.backendTLS.ecdhCurves` take curve name lists; whether your release accepts `X25519MLKEM768` there: [UNVERIFIED].

## Verification

```bash
# 1. Config actually applied (on 1.40+ an unset ecdh_curves means the PQ default;
#    upstream contexts also need tls_maximum_protocol_version: TLSv1_3)
curl -s localhost:9901/config_dump | grep -A3 ecdh_curves

# 2. Negotiation counters increase on new connections
curl -s localhost:9901/stats | grep -E 'ssl\.(handshake|versions\.TLSv1\.3|curves\.X25519MLKEM768)'

# 3. Client test with OpenSSL 3.5+ (and the classical fallback)
openssl s_client -tls1_3 -groups X25519MLKEM768:X25519 -connect gw.example.com:443 </dev/null 2>/dev/null | grep -i group
openssl s_client -tls1_3 -groups X25519 -connect gw.example.com:443 </dev/null 2>/dev/null | grep -i group

# 4. PQ-only gateway test from Red Hat docs (OQS curl image)
podman run --rm docker.io/openquantumsafe/curl curl -vk --curves X25519MLKEM768 https://$INGRESS_ADDR/headers
```

Accepted config and working traffic do not prove hybrid negotiation; only the `ssl.curves.X25519MLKEM768` counter or a handshake capture does (HashiCorp).

## Interim hardening

- Upgrade to an Envoy build verified to negotiate ML-KEM; pin image digests and re-verify after each upgrade.
- Pin `tls_maximum_protocol_version: TLSv1_3` on upstream contexts today, so enabling PQ groups later is a one-line change.
- Protect the xDS/SDS channel (mTLS to the control plane, private network); it can carry private keys.
- Keep workload certificate TTLs short (mesh defaults are hours); this already limits signature exposure.
- Prefer AES-256-GCM for long-confidentiality flows via `cipher_suites` (TLS 1.2) or BoringSSL TLS 1.3 defaults.

## Gaps and roadmap

- PQ curves by default from Envoy 1.40.0 (downstream; upstream also needs TLS 1.3 enabled); for earlier releases there is no published minimum version for explicit `X25519MLKEM768`, so rely on testing (HashiCorp lists observed combinations only).
- No ML-DSA certificate support documented. [UNVERIFIED]
- Whether FIPS builds include the PQ default in every 1.40.x patch: release notes say yes; confirm with `config_dump` and stats on your image.

## Sources

- https://developer.hashicorp.com/consul/docs/secure/encryption/post-quantum (fetched 2026-12-04)
- https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/gateways/ossm-configuring-quantum-secure-gateways (fetched 2026-12-04)
- https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install (located 2026-12-04 via search)
- https://www.envoyproxy.io/docs/envoy/v1.40.0/version_history/v1.40/v1.40.0 (PQ default ECDH curves; fetched 2026-12-05)
- https://www.envoyproxy.io/docs/envoy/latest/intro/arch_overview/security/ssl (TLS overview, PQ default, revert flag; fetched 2026-12-05)
- https://www.envoyproxy.io/docs/envoy/latest/api-v3/extensions/transport_sockets/tls/v3/common.proto (TlsParameters, compliance policies; fetched 2026-12-05)
- https://boringssl.googlesource.com/boringssl.git/+/refs/heads/fips-20260721/docs/tls_named_groups.md (located 2026-12-04 via search) - BoringSSL named groups
- https://github.com/envoyproxy/envoy/blob/v1.40.2/source/common/tls/context_config_impl.cc (client version and curve defaults; fetched 2026-12-25)
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024, PQ/T hybrid key agreement for TLS 1.3
