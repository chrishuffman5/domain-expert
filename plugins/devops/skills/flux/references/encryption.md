# Flux Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04 and 2026-12-05 (no new Flux page fetched 2026-12-05; budget). Documentation baseline, not a runtime audit: verify against the running version.

Read this for: SOPS decryption in kustomize-controller, where Flux keeps credentials, controller TLS to Git/registries/buckets/API server, PQ status.

## Storage encryption

- Flux stores no secrets of its own beyond Kubernetes Secrets it reads (Git credentials, deploy keys, registry tokens, the SOPS decryption key). Their at-rest protection is the cluster's: enable Kubernetes encryption at rest (KMS provider) for Secrets in etcd.
- **SOPS in Git** (`spec.decryption.provider: sops`): values are encrypted with a data key wrapped to age, PGP, or cloud KMS recipients, and the ciphertext lives in Git history permanently. Wrapping with classical recipients (age X25519, PGP, Azure Key Vault RSA-OAEP-256) is the harvest-now-decrypt-later exposure.
- SOPS 3.12.0 added hybrid post-quantum age identities (`age1pq1...`). Whether a given kustomize-controller release vendors SOPS 3.12+ is [UNVERIFIED]; check its `go.mod` at your tag.
- Artifacts fetched by source-controller are cached inside the controller's storage (plain files in the pod volume); they hold whatever the source holds.

## Transport encryption

- Controllers and the `flux` CLI are Go clients: Go `crypto/tls` to Git over HTTPS, Helm/OCI registries, buckets, KMS and the kube-apiserver (client-go).
- Git over SSH uses a Go SSH implementation [UNVERIFIED: library and KEX list]; pin `known_hosts` in the Git secret.
- notification-controller receivers authenticate webhooks with HMAC tokens; outbound alerts use HTTPS.

## Post-quantum status

- No Flux PQC setting or roadmap found. Go 1.24+ builds with `go.mod` `go` >= 1.24 offer `X25519MLKEM768` by default, so controller HTTPS is hybrid when the peer supports it; per-controller Go versions are [UNVERIFIED].
- Kubernetes v1.33+ API servers are PQ by default.
- Signatures (cosign/notation, Git commit signatures) remain classical.
- Full inventory, SOPS migration steps and verification: `references/pqc-security.md`.

## Actions

1. Re-encrypt SOPS secrets to PQ age recipients or symmetric cloud KMS (AWS KMS, GCP KMS) once your kustomize-controller decrypts them; rotate credentials that sat in Git under classical recipients.
2. Enable Kubernetes Secret encryption at rest with a KMS provider; the SOPS key and Git credentials live there.
3. Prefer HTTPS Git (Go TLS, hybrid by default on Go 1.24+) over SSH deploy keys until the SSH KEX is confirmed PQ.
4. Run current Flux controllers and CLI on the same Go generation as the cluster (Kubernetes v1.33+).

## Verification gaps

- Flux's own security docs (fluxcd.io) were not fetched in this pass; SOPS version vendored by kustomize-controller and controller Go versions not checked as of 2026-12-05.

## Sources

- SOPS changelog (3.12.0 hybrid PQ age identities): https://github.com/getsops/sops/blob/main/CHANGELOG.md (fetched 2026-12-04 by an earlier agent)
- SOPS Azure Key Vault key source (RSA-OAEP-256): https://github.com/getsops/sops/blob/main/azkv/keysource.go (fetched 2026-12-04 by an earlier agent)
- Go GODEBUG (`tlsmlkem`, `go.mod` rule): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
- Kubernetes blog, PQC in Kubernetes: https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04 by an earlier agent)
- AWS KMS hybrid PQ TLS (for SOPS with AWS KMS) is sourced in the cloud-platforms `aws` skill.
