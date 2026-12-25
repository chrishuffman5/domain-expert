# cert-manager Post-Quantum Cryptography (PQC)

Last verified: 2026-12-25 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

cert-manager is an orchestrator: the signing algorithm is decided by the **issuer** (ACME CA, Vault, Venafi/CyberArk, a private CA via an external issuer) and the key algorithm by `spec.privateKey.algorithm`, which cert-manager generates with Go's crypto libraries. Standards background is in the `pki` skill's PQC reference.

## 1. Quantum exposure inventory

| Area | Crypto | Quantum risk |
|---|---|---|
| Workload TLS keys (`spec.privateKey`) stored in Secrets | RSA / ECDSA / Ed25519 | Forgery-later on auth; HNDL is decided by the workload's or ingress's TLS stack |
| `CA` and `SelfSigned` issuers (in-cluster CA keys in Secrets) | Signatures over leaf certs | Forgery-later; in-cluster roots are often long-lived |
| External issuers (ACME, Vault, Venafi, AWS PCA, step-issuer, EJBCA, Google CAS) | Issuer's CA signature | Depends on the issuer's PQC support |
| trust-manager bundles | Distribution of trust anchors | Needed to roll out a PQC root; no crypto of its own |
| cert-manager webhook / controller to API server, ACME client to CA | TLS (Go crypto/tls) | HNDL on control-plane traffic |
| istio-csr, csi-driver(-spiffe) | Workload identity certs | Forgery-later; short-lived |

## 2. Vendor PQC status

- **Private key algorithms**: 1.22 accepts `RSA`, `ECDSA`, `Ed25519`, and `MLDSA` (FIPS 204; `size` 44/65/87, default 44; always PKCS#8), the last behind the alpha `MLDSAPrivateKeys` feature gate, off by default; enable it on both controller and webhook. No SLH-DSA or ML-KEM key option.
- **Supported issuers**: SelfSigned and CA (and Kubernetes CSRs signed by them, with extra requirements). ACME, Vault, CyberArk (Venafi) and external issuers are not supported: cert-manager forwards the CSR unchanged and the CA decides. csi-driver, csi-driver-spiffe, istio-csr, trust-manager and approver-policy do not support ML-DSA yet.
- **Consumers**: tested on 2026-10-15, ingress-nginx, Envoy Gateway v1.9.2, kgateway v2.4.6, Istio 1.30.5 and Envoy 1.37.9 could not load ML-DSA certificates; OpenSSL 3.5+, NGINX on OpenSSL 3.5+, Go 1.27.1 and Envoy 1.40.0 could. Migrate with a parallel canary Certificate, never in place.
- **TLS of cert-manager's own components**: built with Go; Go 1.24+ enables X25519MLKEM768 by default when the module's `go.mod` declares 1.24 or later. v1.21.0 declares `go 1.26.0`, so controller/webhook TLS offers hybrid ML-KEM by default.

## 3. Configuration

Releases up to 1.21 have nothing to toggle for PQC certificates; the `MLDSA` algorithm needs 1.22+ and the alpha `MLDSAPrivateKeys` gate (test clusters only). Do the following:

```yaml
# Prefer ECDSA and short lifetimes; rotate the key every renewal
apiVersion: cert-manager.io/v1
kind: Certificate
spec:
  duration: 720h          # 30 days
  renewBefore: 240h
  privateKey:
    algorithm: ECDSA
    size: 384             # Google advises moving server keys off P-256
    rotationPolicy: Always
```

- Enable hybrid ML-KEM where TLS actually terminates: ingress controllers (ingress-nginx/nginx on OpenSSL 3.5+, Envoy/Istio on BoringSSL, Traefik/Caddy on Go 1.24+), not in cert-manager.
- Use trust-manager to distribute a future PQC private root alongside the classical root, so workloads trust both during migration.
- For in-cluster `CA`/`SelfSigned` issuers, never give the CA certificate an ECDSA P-256 key if browsers trust it: Chrome intends to stop trusting P-256 CA keys from 2027-03-15 (Google, 2026-12-03); whether privately installed roots are in scope is [UNVERIFIED]. Use P-384 or RSA for new hierarchies.
- For in-cluster `CA` issuers, keep the CA keypair outside the cluster (Vault, KMS, external issuer) and plan its replacement before 2030 (NIST IR 8547).

## 4. Verification

```bash
kubectl get secret api-tls -o jsonpath='{.data.tls\.crt}' | base64 -d | openssl x509 -noout -text | grep -E "Public Key Algorithm|Signature Algorithm"
openssl s_client -connect api.example.com:443 -groups X25519MLKEM768 -brief </dev/null 2>&1 | grep -i group   # ingress key exchange
cmctl status certificate api-tls -n production
```

## 5. Interim hardening

- Always set `rotationPolicy: Always` and short `duration`; an algorithm switch then rolls out on the next renewal.
- Never run long-lived `SelfSigned` roots for production; use an external issuer whose roadmap includes ML-DSA.
- Keep Secrets encrypted at rest with a KMS provider (AES-256) to limit key exposure.
- Inventory: `kubectl get certificates -A -o wide` plus Secrets scanning gives a CBOM starting point.

## 6. Gaps and roadmap

- ML-DSA private keys are alpha in 1.22 (feature gate `MLDSAPrivateKeys`). Production use waits for the gate to reach beta/GA (graduation tracked in cert-manager issue #8929).
- Issuer plugins must also support PQC CSR/signing paths.

## Sources

- https://github.com/cert-manager/cert-manager/blob/master/pkg/apis/certmanager/v1/types_certificate.go (read 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/master/internal/controller/feature/features.go (read 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/v1.21.0/go.mod (read 2026-12-05)
- https://cert-manager.io/docs/releases/ (read from github.com/cert-manager/website 2026-12-25)
- https://cert-manager.io/docs/usage/post-quantum/ (read from github.com/cert-manager/website 2026-12-25)
- https://cert-manager.io/docs/reference/api-docs/ (located 2026-12-04, not fetched)
- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html (fetched 2026-12-04)
- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
