# Flux CD: Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Flux controllers (source-controller, kustomize-controller, helm-controller, notification-controller, image-reflector/automation controllers) and the `flux` CLI are Go programs. Their TLS uses Go `crypto/tls`, so PQC key exchange is decided by the **Go toolchain and `go.mod` `go` line of each controller build**, plus the peers they reach (kube-apiserver, Git hosts, Helm/OCI registries, S3 buckets, KMS endpoints). Flux is almost entirely a *client*: it initiates connections, so the remote side must also support hybrid ML-KEM. No Flux project PQC statement or roadmap was found as of 2026-12-04 (no web fetch was made in this pass).

## Quantum exposure inventory

| Channel | Crypto | Quantum risk | Priority |
|---|---|---|---|
| source-controller -> Git over HTTPS | Go TLS | Harvest-now-decrypt-later (HNDL) of private config repos | Urgent: key exchange |
| source-controller -> Git over SSH (deploy key from `flux bootstrap`) | Go SSH implementation [UNVERIFIED library and KEX list] | HNDL unless a hybrid KEX is negotiated | Urgent |
| source-controller -> HelmRepository / OCIRepository / Bucket | Go TLS | HNDL of charts and artifacts | Urgent |
| kustomize/helm-controller -> kube-apiserver (and remote clusters via `kubeConfig`) | Go TLS (client-go) | HNDL of applied manifests, including decrypted Secrets | Urgent |
| kustomize-controller SOPS decryption (`spec.decryption.provider: sops`) | age X25519 / PGP / cloud KMS wrapping of data keys stored in Git | **HNDL of every encrypted secret in Git history** when recipients are classical | **Urgent**: stored ciphertext |
| Artifact verification (`OCIRepository.spec.verify` cosign/notation; Git commit signatures) | ECDSA/RSA/Ed25519, OpenPGP | Forgery later | Medium; supply chain |
| notification-controller receivers/alerts | HMAC tokens, outbound HTTPS | HMAC is symmetric (low); outbound TLS HNDL | Medium |
| Bootstrap deploy keys / GitHub App keys | Classical SSH / RSA keys | Impersonation later | Medium |

## Vendor PQC status (inherited)

- **Go**: Go 1.24+ offers `X25519MLKEM768` by default when `CurvePreferences` is nil and the main module's `go.mod` `go` line is >= 1.24 (GODEBUG `tlsmlkem`). Mixed Go generations (Go 1.23 draft Kyber vs Go 1.24 ML-KEM) silently fall back to classical. Sources: Go GODEBUG docs, Kubernetes PQC blog.
- **Flux controllers**: Go version per controller release and whether any controller sets `CurvePreferences` are [UNVERIFIED]. Check the controller release notes or the `go.mod` in each controller repository at the tag you run.
- **Kubernetes**: v1.33+ API servers are PQ by default. Source: Kubernetes PQC blog.
- **SOPS**: SOPS 3.12.0 supports hybrid post-quantum age identities (`age1pq1...` recipients, `AGE-SECRET-KEY-PQ-1...` identities); age 1.3.0 added ML-KEM-768 + X25519 keys and age 1.4.0 makes them the default. Whether your Flux kustomize-controller release vendors SOPS 3.12+ and accepts PQ identities in the decryption Secret is [UNVERIFIED]. Sources: SOPS changelog, age README.
- **Cloud KMS for SOPS**: AWS KMS and Google Cloud KMS endpoints accept hybrid ML-KEM TLS; Azure Key Vault has no PQC key types, and SOPS wraps with RSA-OAEP-256 there (stored ciphertext is HNDL). Sources: AWS PQ TLS docs, Google Cloud PQC roadmap, SOPS `azkv` source.
- **Signatures**: cosign/Sigstore ML-DSA is roadmap/experimental (Sigstore published PQC plans) [UNVERIFIED production support]; no PQ OpenPGP in Flux [UNVERIFIED].

## Configuration

- Run current Flux controllers built with Go 1.24+ and keep the `flux` CLI on the same generation. `flux check` confirms controller versions; cross-check their Go version in release notes.
- Prefer HTTPS Git with token/GitHub App auth over SSH until the SSH KEX path is confirmed PQ; HTTPS uses Go TLS, which is hybrid by default on Go 1.24+.
- If you keep SSH deploy keys, regenerate them on a schedule and pin `known_hosts` in the Git secret:
  ```bash
  flux create secret git app-repo --url=ssh://git@github.com/org/repo --ssh-key-algorithm=ed25519   # [UNVERIFIED flag values; see flux create secret git --help]
  ```
- **Move SOPS recipients off classical keys.** Generate a PQ age identity, store it in the decryption Secret, and re-encrypt:
  ```bash
  age-keygen -o flux.agekey                    # age v1.4.0+ (v1.3.x: add -pq) -> AGE-SECRET-KEY-PQ-1...
  kubectl -n flux-system create secret generic sops-age --from-file=age.agekey=flux.agekey
  # .sops.yaml: age: age1pq1...flux-cluster...   then:
  sops updatekeys -y clusters/prod/secrets/*.yaml && sops rotate -i clusters/prod/secrets/app.yaml
  ```
  Do this only after confirming the kustomize-controller release decrypts PQ age identities. Treat secrets in older Git commits as exposed and rotate the underlying credentials.
- Prefer symmetric cloud KMS (AWS KMS, GCP KMS) over PGP or Azure Key Vault recipients for SOPS in Flux.
- Verify OCI artifacts with `spec.verify.provider: cosign` (or `notation`) using KMS-backed keys, so the signing algorithm can change without re-plumbing.

## Verification

```bash
flux version && flux check                       # controller versions
grep -rh 'recipient: age1' --include='*.yaml' clusters/ | cut -c1-40 | sort | uniq -c   # age1pq1... = PQ; other age1... = classical X25519
grep -rlE 'recipient: age1[^p]|fp: |vaultUrl:' --include='*.yaml' clusters/   # files still wrapped to classical/RSA keys
openssl s_client -connect ghcr.io:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group   # does the registry offer ML-KEM?
```

To see what a controller actually offers, capture its ClientHello (for example with an ephemeral debug container and `tcpdump`) and look for supported group `0x11ec` (X25519MLKEM768).

## Interim hardening

- Treat the Git repository as permanently harvested: anything encrypted there with classical recipients must be re-encrypted and its underlying credentials rotated.
- Prefer External Secrets Operator or a CSI secrets store pulling from a KMS/Vault over SOPS-in-Git for the most sensitive secrets.
- Keep Flux, kubectl, and clusters on the same Go generation.
- Inventory registry, Git, and bucket endpoints and whether each offers ML-KEM.

## Gaps and roadmap

- No Flux PQC roadmap found [UNVERIFIED].
- SSH Git KEX support in source-controller [UNVERIFIED].
- PQ age support in kustomize-controller's vendored SOPS [UNVERIFIED].
- Artifact and commit signatures remain classical.

## Sources

- Go GODEBUG history (`tlsmlkem`, go.mod `go` line rule): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- Kubernetes blog, "Post-Quantum Cryptography in Kubernetes": https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04 by an earlier agent)
- SOPS changelog (3.12.0 "Age: support hybrid post-quantum identities"): https://github.com/getsops/sops/blob/main/CHANGELOG.md (fetched 2026-12-04 by an earlier agent)
- SOPS Azure Key Vault key source (`EncryptionAlgorithmRSAOAEP256`): https://github.com/getsops/sops/blob/main/azkv/keysource.go (fetched 2026-12-04 by an earlier agent)
- age README (post-quantum keys, `age-inspect`): https://github.com/FiloSottile/age/blob/main/README.md (fetched 2026-12-04 by an earlier agent)
- AWS KMS hybrid PQ TLS: https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html (fetched 2026-12-04 by an earlier agent)
- Google Cloud PQC roadmap: https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04 by an earlier agent)
- Sigstore blog, "Sigstore & Post-Quantum Cryptography (2025)": https://blog.sigstore.dev/post-quantum-2025/ (listed by an earlier agent; not fetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard)
