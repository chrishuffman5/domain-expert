# cert-manager Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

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

- **Private key algorithms**: the documented `PrivateKeyAlgorithm` values are `RSA`, `ECDSA`, and `Ed25519`. No ML-DSA, SLH-DSA, or ML-KEM option was found in cert-manager documentation as of 2026-12-04 [UNVERIFIED: API reference page could not be re-fetched in this pass; confirm on your version's API docs].
- No PQC roadmap found in cert-manager documentation as of 2026-12-04.
- **Issuer-dependent PQC**: a PQC certificate requires both a PQC key type in cert-manager and an issuer that signs with ML-DSA. Issuers that can sign ML-DSA today include EJBCA 9.1+, DigiCert Private CA, and Venafi/CyberArk (via their own APIs; integration through cert-manager not confirmed) [UNVERIFIED]. ACME public CAs (Let's Encrypt) issue classical only.
- **TLS of cert-manager's own components**: built with Go; Go 1.24+ enables X25519MLKEM768 by default when the module's `go.mod` declares 1.24 or later [UNVERIFIED for specific cert-manager releases].

## 3. Configuration

Nothing to toggle for PQC certificates today. Do the following:

```yaml
# Prefer ECDSA and short lifetimes; rotate the key every renewal
apiVersion: cert-manager.io/v1
kind: Certificate
spec:
  duration: 720h          # 30 days
  renewBefore: 240h
  privateKey:
    algorithm: ECDSA
    size: 256
    rotationPolicy: Always
```

- Enable hybrid ML-KEM where TLS actually terminates: ingress controllers (ingress-nginx/nginx on OpenSSL 3.5+, Envoy/Istio on BoringSSL, Traefik/Caddy on Go 1.24+), not in cert-manager.
- Use trust-manager to distribute a future PQC private root alongside the classical root, so workloads trust both during migration.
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

- No PQC private key types in cert-manager's API; ML-DSA requires Go standard library support for ML-DSA in crypto/x509, which cert-manager depends on [UNVERIFIED].
- Issuer plugins must also support PQC CSR/signing paths.

## Sources

- https://cert-manager.io/docs/reference/api-docs/ (located 2026-12-04; fetch refused, budget exhausted; enum values from the existing skill content)
- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html (fetched 2026-12-04)
- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
