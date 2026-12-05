# Istio: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Istio terminates and originates TLS in three places: Envoy (sidecars, waypoints, ingress/egress gateways; BoringSSL), ztunnel (ambient L4; Rust), and istiod (xDS and CA gRPC server; Go). PQC is decided per component, and Istio exposes it through one mesh-wide switch: `COMPLIANCE_POLICY`.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Workload <-> workload mTLS (sidecar Envoy, ztunnel HBONE) | ECDHE key exchange + SPIFFE X.509 certs | Harvest-now-decrypt-later (HNDL) of all east-west traffic | Urgent: key exchange |
| Ingress gateway downstream TLS (internet clients) | Envoy TLS | HNDL of north-south traffic | Urgent |
| Egress / upstream TLS to external services (DestinationRule `SIMPLE`/`MUTUAL`) | Envoy TLS | HNDL | Urgent |
| Proxy -> istiod xDS and CSR (port 15012) | Go gRPC TLS | HNDL of config and cert-signing requests | Urgent |
| Mesh root CA / intermediate CA (`cacerts`, istiod self-signed root, cert-manager/istio-csr, external CA) | RSA/ECDSA signatures | Forgery later; long-lived roots matter | Medium |
| Workload certs (default 24h) | RSA/ECDSA | Short-lived, low | Low |
| JWT validation (RequestAuthentication) | RS256/ES256 verification of external IdP tokens | Forgery later; decided by the IdP | Low/medium |

## Vendor PQC status

- **Istio 1.27** added a `pqc` value to `COMPLIANCE_POLICY`. It enforces TLS 1.3, cipher suites `TLS_AES_128_GCM_SHA256` and `TLS_AES_256_GCM_SHA384`, and key exchange `X25519MLKEM768`. It applies to:
  - mTLS between Envoy proxies and ztunnels;
  - regular TLS on the downstream and upstream of Envoy proxies (e.g. gateways);
  - the Istio xDS server.
  In ambient mode, set it on **both** the pilot (istiod) and ztunnel containers.
- **Istio 1.26 and earlier** (including 1.25): no PQC option. The 1.26 change notes contain no PQC entry.
- **`meshConfig.tlsDefaults.ecdhCurves`**: Red Hat's OpenShift Service Mesh 3.3 docs (Istio 1.28) use it with `X25519MLKEM768` for ingress/egress gateways and external-service TLS. Red Hat notes it does **not** affect mesh-internal mTLS, which `COMPLIANCE_POLICY` covers.
- **Default**: PQC is opt-in. Without the compliance policy, Envoy uses its default curve list [UNVERIFIED whether recent Envoy defaults include `X25519MLKEM768`].
- **Signatures**: no ML-DSA workload or CA certificates in Istio.
- **FIPS**: Red Hat states PQC is not available on FIPS-mode OpenShift clusters, because `X25519MLKEM768` is not yet submitted for FIPS validation. Upstream Istio's `fips-140-2` compliance policy is a separate value and cannot be combined with `pqc` [UNVERIFIED].
- **Distributions**: OpenShift Service Mesh 3.3 (Istio 1.28) supports PQC GA with explicit configuration. The Google roadmap lists "GKE service mesh" PQC for 2026/2027.

## Configuration

IstioOperator / Helm values (upstream, 1.27+):

```yaml
# istiod
pilot:
  env:
    COMPLIANCE_POLICY: "pqc"
# ambient only: also ztunnel
ztunnel:
  env:
    COMPLIANCE_POLICY: "pqc"
meshConfig:
  tlsDefaults:
    ecdhCurves:
      - X25519MLKEM768
```

```bash
istioctl install --set values.pilot.env.COMPLIANCE_POLICY=pqc \
  --set values.ztunnel.env.COMPLIANCE_POLICY=pqc \
  --set 'meshConfig.tlsDefaults.ecdhCurves[0]=X25519MLKEM768'
```

On OpenShift Service Mesh 3.x, put the same values under `spec.values` of the `Istio` resource (see the `openshift` skill).

Operational notes:
- The policy is mesh-wide, not per workload (Red Hat). Gateways that need classical-compatible TLS for old internet clients need a separate control plane with different `tlsDefaults`.
- Enforcing TLS 1.3 + `X25519MLKEM768` on gateway downstream rejects clients without ML-KEM support. Most browsers support it, but older curl/OpenSSL < 3.5, Java, and IoT clients do not. Test client populations before enabling on public gateways.
- Restart proxies (`kubectl rollout restart`) after changing istiod env so new Envoy configs and certificates take effect. Existing connections keep their negotiated parameters.

## Verification

```bash
# Gateway (OpenSSL 3.5+ client)
openssl s_client -connect <gateway-ip>:443 -servername app.example.com -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
# Confirm a classical-only client is rejected under the policy
openssl s_client -connect <gateway-ip>:443 -servername app.example.com -tls1_3 -groups X25519 </dev/null

# Envoy config and stats
istioctl proxy-config secret <pod> -n <ns>
kubectl exec <pod> -c istio-proxy -- pilot-agent request GET config_dump | grep -i -A3 ecdh_curves
kubectl exec <pod> -c istio-proxy -- pilot-agent request GET stats | grep -E 'ssl\.curves'
# istiod env
kubectl -n istio-system get deploy istiod -o jsonpath='{.spec.template.spec.containers[0].env}' | tr ',' '\n' | grep -A1 COMPLIANCE
```

Look for `ssl.curves.X25519MLKEM768` counters increasing on fresh connections.

## Interim hardening (Istio <= 1.26)

- Upgrade to 1.27+. It is the only upstream path to PQC.
- Enforce STRICT mTLS so no east-west traffic is plaintext. Set `meshConfig.meshMTLS.minProtocolVersion: TLSV1_3`.
- Keep workload cert TTL short (default 24h). Rotate an intermediate CA rather than relying on a long-lived self-signed root. Plug in an external CA (cert-manager istio-csr, Vault) so a future ML-DSA root can be swapped centrally.
- Front public gateways with a PQC-capable cloud load balancer or CDN if you cannot upgrade Istio.

## Gaps and roadmap

- No ML-DSA/SLH-DSA certificate support for the mesh CA or workloads [UNVERIFIED for Istio 1.28+].
- Mesh-wide only; no per-namespace or per-gateway PQC toggle besides separate control planes.
- Not available on FIPS-mode OpenShift. Upstream FIPS builds are [UNVERIFIED].

## Sources

- Istio 1.27.0 change notes (Security: PQC option for `COMPLIANCE_POLICY`): https://istio.io/latest/news/releases/1.27.x/announcing-1.27/change-notes/ (fetched 2026-12-05)
- Istio 1.26.0 change notes (no PQC entry): https://istio.io/latest/news/releases/1.26.x/announcing-1.26/change-notes/ (fetched 2026-12-04)
- Red Hat OpenShift Service Mesh 3.3, "Post-quantum cryptography": https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install (fetched 2026-12-04)
- Red Hat blog, "OpenShift Service Mesh 3.3 adds post-quantum cryptography": https://www.redhat.com/de/blog/openshift-service-mesh-33-adds-post-quantum-cryptography (fetched 2026-12-04)
- Red Hat Developer, "Quantum-secure gateways in OpenShift Service Mesh" (secondary, vendor developer blog): https://developers.redhat.com/articles/2025/12/18/quantum-secure-gateways-openshift-service-mesh (listed; not fetched)
- Google Cloud blog, "PQC in plaintext: Google Cloud's post-quantum cryptography roadmap": https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04)
