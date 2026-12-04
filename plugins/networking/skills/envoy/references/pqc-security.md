# Envoy Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Envoy's TLS is provided by **BoringSSL** (or BoringSSL-FIPS in FIPS builds). Hybrid ML-KEM key exchange is selected through the `ecdh_curves` list in `TlsParameters` of the TLS transport socket, separately for downstream (client-facing) and upstream (backend) contexts. Control planes (Istio, Consul, Envoy Gateway, OpenShift Service Mesh) set the same field on your behalf.

## Quantum exposure inventory

| Use of public-key crypto | Envoy config | Quantum risk | Urgency |
|---|---|---|---|
| Downstream TLS termination (edge/ingress, gateway listeners) | `DownstreamTlsContext.common_tls_context.tls_params` | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| Upstream TLS / mTLS to clusters | `UpstreamTlsContext.common_tls_context.tls_params` | HNDL on the backend leg; Envoy's upstream max TLS version can default to 1.2 | **Urgent** across untrusted networks |
| Service mesh mTLS (sidecar to sidecar, SPIFFE identities) | Set by Istio/Consul via SDS | HNDL of east-west traffic; identity forgery later | **Urgent** for key exchange; workload cert signatures lower |
| Certificates via SDS, validation contexts | `tls_certificate`, `validation_context` | RSA/ECDSA forgery later; mesh CA roots are long-lived | Lower; plan CA rotation |
| xDS control-plane gRPC (TLS to management server) | bootstrap `transport_socket` on xDS cluster | HNDL of configuration and secrets pushed over xDS | Medium-high: SDS can carry private keys |
| JWT authn filter | `jwt_authn` JWKS | Token forgery later | Low; follows IdP |
| QUIC/HTTP3 listeners | `QuicDownstreamTransport` | Same as TLS 1.3 key exchange | Urgent where used |

## Vendor PQC status

- Envoy exposes TLS group selection through `TlsParameters.ecdh_curves`; Consul's PQC guide verifies hybrid support by checking that the Envoy `config_dump` contains `ecdh_curves` with `X25519MLKEM768` and `X25519`. [HashiCorp Consul docs]
- Observed working builds (not a minimum-version guarantee): Envoy **1.37.6, 1.38.4, 1.39.1** (BoringSSL) and **1.38.4, 1.39.1** BoringSSL-FIPS (`fips1403` image variants) negotiate `X25519MLKEM768`. "An ordinarily compatible Envoy version is not sufficient evidence of hybrid support." [HashiCorp Consul docs]
- Envoy's upstream TLS maximum can default to TLS 1.2, which silently disables PQ groups on the backend leg; pin TLS 1.3. [HashiCorp Consul docs]
- Default `ecdh_curves` when unset: `X25519` and `P-256` (non-FIPS), `P-256` (FIPS), i.e. no PQ group unless configured. [UNVERIFIED for current releases: confirm in the `common.proto` docs of your Envoy version]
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
        tls_maximum_protocol_version: TLSv1_3        # required: upstream max may default to 1.2
        ecdh_curves: ["X25519MLKEM768", "X25519"]
```

### Control planes

- **Consul 2.1+**: set both mesh TLS group lists to `X25519MLKEM768` and `X25519` and pin TLS 1.3 (see Consul "Configure post-quantum TLS").
- **Istio / OpenShift Service Mesh**: enable PQC on the `Istio` resource per the Red Hat "Installing service mesh with post-quantum cryptography" chapter, then attach gateways. Istio's own mesh-wide setting name is out of scope here; see the `istio` skill. [UNVERIFIED field names]
- **Envoy Gateway**: configure TLS settings on `ClientTrafficPolicy` (downstream) and `BackendTLSPolicy`/`BackendTrafficPolicy` (upstream). Whether an `ecdhCurves` field accepts `X25519MLKEM768` in your release: [UNVERIFIED].

## Verification

```bash
# 1. Config actually applied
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

- No published Envoy minimum version for ML-KEM support; rely on testing (HashiCorp says observed combinations only).
- No ML-DSA certificate support documented. [UNVERIFIED]
- Default `ecdh_curves` does not include a PQ group as far as documented; confirm per release. [UNVERIFIED]

## Sources

- https://developer.hashicorp.com/consul/docs/secure/encryption/post-quantum (fetched 2026-12-04)
- https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/gateways/ossm-configuring-quantum-secure-gateways (fetched 2026-12-04)
- https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install (located 2026-12-04 via search)
- https://www.envoyproxy.io/docs/envoy/latest/api-v3/extensions/transport_sockets/tls/v3/common.proto (TlsParameters reference; not re-fetched 2026-12-04)
- https://boringssl.googlesource.com/boringssl.git/+/refs/heads/fips-20260721/docs/tls_named_groups.md (located 2026-12-04 via search) - BoringSSL named groups
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024, PQ/T hybrid key agreement for TLS 1.3
