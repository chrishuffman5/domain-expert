# Istio Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Red Hat OpenShift Service Mesh (OSSM) statements apply to OSSM 3.3, which is Istio 1.28-based.

## Storage encryption

- Istio holds no application data at rest. Its sensitive state lives in Kubernetes objects: the mesh CA key (istiod self-signed root, or a plugged-in `cacerts` Secret), gateway TLS Secrets, and Istio CRDs. Their at-rest protection is the cluster's etcd encryption (see the `kubernetes` skill; KMS v2 recommended).
- Workload private keys are generated locally by the Istio agent with a CSR, then handed with the istiod-signed certificate to Envoy over the SDS API. They are not stored as Kubernetes Secrets.
- The self-signed root is stored in the `istio-ca-secret` Secret (RSA by default; 1.31.6+/1.32.2+ can generate ECDSA with `CITADEL_SELF_SIGNED_CA_ECC_CURVE=P256|P384`). Default workload certificate TTL is 24h.

## Transport encryption

- Mesh traffic: mTLS between Envoy sidecars / ztunnels with istiod-issued SPIFFE certificates. Mesh-wide `PeerAuthentication` with an unset mode defaults to **`PERMISSIVE`** (accepts plaintext and mTLS); `STRICT` makes workloads accept only mTLS.
- Istio configures **TLS 1.2 as the minimum** version for both client and server. TLS is terminated by Envoy (sidecars/gateways), ztunnel (Rust, ambient) and istiod (Go `crypto/tls`, xDS and CA) [per-component library UNVERIFIED in this pass].
- Gateways: TLS settings per `Gateway` server and `DestinationRule`; mesh-wide defaults under `meshConfig.tlsDefaults`.
- Known insecure default: PERMISSIVE mode, plus any port excluded from capture, carries plaintext.

## Post-quantum status

- As of 2026-12, Istio 1.32+ supports hybrid `X25519MLKEM768` by default on all TLS connections; ztunnel prefers it by default from 1.31.6 and 1.32.2. Classical curves remain accepted.
- `COMPLIANCE_POLICY=pqc` (1.27+, opt-in, experimental) enforces TLS 1.3, `TLS_AES_128_GCM_SHA256`/`TLS_AES_256_GCM_SHA384`, and `X25519MLKEM768` for Envoy/ztunnel mTLS, Envoy downstream/upstream TLS (gateways), and the xDS server. In ambient mode set it on both pilot and ztunnel.
- `meshConfig.tlsDefaults.ecdhCurves` (1.26+) covers gateway/egress TLS; mesh mTLS has no curve setting. PQC enforcement is not available on FIPS-mode OpenShift. No ML-DSA certificates.
- Details: `pqc-security.md`.

## Actions

1. Move every namespace to `STRICT` mTLS after migration; never leave mesh-wide `PERMISSIVE` in production.
2. To require PQC, set `COMPLIANCE_POLICY=pqc` on istiod (and ztunnel), after confirming every external client of a gateway supports `X25519MLKEM768`.
3. Enable etcd encryption at rest (KMS v2) so the mesh CA key and gateway certificate Secrets are not stored in plaintext; prefer a plugged-in intermediate CA with the root offline.
4. Raise the gateway TLS floor to 1.3 where clients allow it.

## Verification gaps

- The default curve list of each component on 1.31 and earlier Envoy proxies was not checked.

## Sources

- https://istio.io/latest/blog/2026/pqc-update/ (published 2026-12-09)
- https://istio.io/latest/news/releases/1.32.x/announcing-1.32.2/ (2026-12-17)
- https://istio.io/latest/docs/concepts/security/ (fetched 2026-12-05, first 100k characters)
- https://istio.io/latest/news/releases/1.27.x/announcing-1.27/change-notes/ (fetched 2026-12-05)
- https://istio.io/latest/docs/ops/deployment/security-model/ (located via search 2026-12-05, not fetched)
- https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install (fetched 2026-12-04)
