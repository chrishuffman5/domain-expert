# Helm: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Helm is a Go CLI and library with no server component. Its public-key crypto is (1) TLS to the Kubernetes API (client-go), (2) TLS to chart repositories and OCI registries, and (3) **chart provenance signing** (`.prov` files, OpenPGP). TLS PQC is decided by the Go toolchain Helm was built with. Signing PQC is decided by Helm's OpenPGP implementation, and separately by any cosign/Notation signatures you attach to OCI charts.

## Quantum exposure inventory

| Channel | Crypto | Risk | Priority |
|---|---|---|---|
| Helm -> kube-apiserver (install/upgrade/SSA, release Secrets) | Go TLS via client-go | Harvest-now-decrypt-later (HNDL) of rendered manifests and values, including secrets in values | Urgent: key exchange |
| Helm -> OCI registry / HTTP chart repo (pull/push, `--cert-file`, `--ca-file`) | Go TLS | HNDL of private charts | Urgent |
| Chart provenance (`helm package --sign`, `helm verify`, `--verify` on install) | OpenPGP signatures (RSA/ECC keys in a keyring) | Forgery later; chart signing keys are long-lived | Medium; supply chain |
| OCI chart signatures (cosign, Notation, attached as referrers) | ECDSA/RSA/Ed25519 | Forgery later | Medium |
| helm-secrets / SOPS (PGP, age, cloud KMS) | Asymmetric wrapping of data keys (PGP RSA/ECC, age X25519) or KMS | HNDL: encrypted values files committed to Git can be decrypted later | **Urgent**: stored ciphertext |

## Vendor PQC status

- No Helm-project PQC statement or roadmap was found in vendor documentation as of 2026-12-04.
- **TLS (inherited)**: Helm 3.18+/4.x built with Go 1.24+ offers `X25519MLKEM768` by default when `CurvePreferences` is unset, per Go behavior described by the Kubernetes PQC blog [UNVERIFIED exact Go version per Helm release; check `helm version`, which prints `GoVersion`]. The API server side must also be Kubernetes v1.33+ (Go 1.24), or the connection silently falls back to classical key exchange.
- **Provenance**: Helm provenance is OpenPGP-based. No PQ OpenPGP algorithm (the IETF PQC-in-OpenPGP work) is supported by Helm [UNVERIFIED].
- **SOPS/helm-secrets**: data-key wrapping depends on the backend. Cloud KMS backends (AWS KMS, GCP KMS, Azure Key Vault) keep the wrapping key server-side, so exposure shifts to the KMS API transport, which AWS and Google state supports hybrid ML-KEM TLS on their endpoints.

## Configuration

- No Helm flag selects TLS groups. Use a current Helm built with Go 1.24+, against Kubernetes v1.33+ and registries whose TLS front end supports ML-KEM.
- Prefer KMS backends over PGP/age recipients for SOPS-encrypted values. Re-encrypt (`sops updatekeys` / `sops rotate`) when you change backends, and treat old Git history as already harvested.
- Keep provenance signing keys offline or in an HSM-backed GPG setup. For OCI charts, add cosign/Notation signatures with KMS-backed keys, so the algorithm can move to ML-DSA when the tooling does.
- Always install with verification where provenance exists: `helm install --verify --keyring pubring.gpg ...`. Pin by digest in Helm 4: `oci://...@sha256:...`.

## Verification

```bash
helm version                                   # GoVersion field (needs go1.24+)
kubectl version -o yaml | grep -i goVersion    # API server side
openssl s_client -connect registry.example.com:443 -servername registry.example.com \
  -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group    # OpenSSL 3.5+
helm verify mychart-1.5.0.tgz --keyring pubring.gpg                  # shows signer and hash
gpg --list-keys --keyid-format long            # inventory provenance key algorithms (rsa4096, ed25519, ...)
```

## Interim hardening

- Never put long-lived secrets in plain values files. Use SOPS with KMS, External Secrets, or a CSI secrets store, so captured API traffic and release Secrets hold less.
- Use RSA-3072+/Ed25519 provenance keys with expiry dates, and publish a rotation plan.
- Pin charts by digest, and verify provenance or cosign signatures in CI before promotion.
- Keep Helm, kubectl, and the cluster on the same current Go generation to avoid silent classical fallback.

## Gaps and roadmap

- No PQ OpenPGP provenance signatures in Helm [UNVERIFIED roadmap].
- No Helm-level TLS group control; it depends on the Go defaults.
- SOPS age/PGP recipients are classical unless the tool adds PQ recipients [UNVERIFIED].

## Sources

- Kubernetes blog, "Post-Quantum Cryptography in Kubernetes" (Go 1.24 default, version-skew fallback): https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04)
- AWS, "AWS post-quantum readiness: confidentiality" (KMS/ECR endpoints): https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-04)
- Google Cloud blog, "PQC in plaintext: Google Cloud's post-quantum cryptography roadmap" (googleapis.com hybrid ML-KEM, Cloud KMS): https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04)
- Helm docs, "Helm Provenance and Integrity": https://helm.sh/docs/topics/provenance/ (not fetched in this pass)
- NIST FIPS 204 (ML-DSA): https://csrc.nist.gov/pubs/fips/204/final (standard; not re-fetched in this pass)
