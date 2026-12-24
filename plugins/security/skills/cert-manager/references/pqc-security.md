# cert-manager Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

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

- **Private key algorithms**: released v1.21 accepts `RSA`, `ECDSA`, and `Ed25519`. The main branch adds `MLDSA` (FIPS 204; `size` 44/65/87, default 44; always PKCS#8) behind the alpha `MLDSAPrivateKeys` feature gate, off by default, marked "Alpha: v1.22"; enable it on both controller and webhook. No SLH-DSA or ML-KEM key option (verified in source 2026-12-05).
- Roadmap: ML-DSA private keys design `design/20261007.mldsa-private-keys.md` and GitHub issue #8929 in the cert-manager repo; 1.22 is listed as upcoming (~Nov 2026) on the supported-releases page as of 2026-12-05.
- **Issuer-dependent PQC**: a PQC certificate requires both a PQC key type in cert-manager and an issuer that signs with ML-DSA. Issuers that can sign ML-DSA today include EJBCA 9.1+, DigiCert Private CA, and Venafi/CyberArk (via their own APIs; integration through cert-manager not confirmed) [UNVERIFIED]. ACME public CAs (Let's Encrypt) issue classical only.
- **TLS of cert-manager's own components**: built with Go; Go 1.24+ enables X25519MLKEM768 by default when the module's `go.mod` declares 1.24 or later. v1.21.0 declares `go 1.26.0` and main `go 1.27.3`, so controller/webhook TLS offers hybrid ML-KEM by default (verified 2026-12-05).

## 3. Configuration

Released versions (≤1.21) have nothing to toggle for PQC certificates; the `MLDSA` algorithm needs the alpha `MLDSAPrivateKeys` gate (1.22+, test clusters only). Do the following:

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

- ML-DSA private keys are alpha (feature gate `MLDSAPrivateKeys`, targeted at 1.22); not in released 1.21. Production use waits for the gate to reach beta/GA.
- Issuer plugins must also support PQC CSR/signing paths.

## Sources

- https://github.com/cert-manager/cert-manager/blob/master/pkg/apis/certmanager/v1/types_certificate.go (read 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/master/internal/controller/feature/features.go (read 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/v1.21.0/go.mod (read 2026-12-05)
- https://cert-manager.io/docs/releases/ (read from github.com/cert-manager/website 2026-12-05)
- https://cert-manager.io/docs/reference/api-docs/ (located 2026-12-04, not fetched)
- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html (fetched 2026-12-04)
- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
