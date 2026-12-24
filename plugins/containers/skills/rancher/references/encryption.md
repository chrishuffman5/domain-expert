# Rancher / RKE2 / K3s Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Generic Kubernetes encryption-at-rest and KMS v2 details: see the `kubernetes` skill.

## Storage encryption

- **RKE2 Secrets encryption**: RKE2 automatically generates an AES-CBC key and an encryption config at `/var/lib/rancher/rke2/server/cred/encryption-config.json`. Providers: `aescbc` (default) and `secretbox`. The key is a local file on each server node, so the KEK is only as safe as that file and the node's disk; KMS support is not stated on the RKE2 page.
- Rotation: `rke2 secrets-encrypt rotate-keys` (current procedure; classic `prepare`/`rotate`/`reencrypt` also documented); check with `rke2 secrets-encrypt status`.
- **K3s**: equivalent `k3s secrets-encrypt` CLI and Secrets Encryption Config page (not fetched in this pass).
- **Rancher server**: stores cluster credentials, tokens and cloud credentials as Kubernetes objects in its local cluster, so their at-rest protection is that cluster's Secrets encryption.
- **etcd snapshots** (local or S3) contain whatever etcd holds; encrypt the snapshot target and keep `encryption-config.json` with the backup set, or restores cannot decrypt.

## Transport encryption

- All Kubernetes hops (apiserver 6443, kubelet, etcd) use TLS from Go `crypto/tls`; RKE2 adds the supervisor port 9345 for node join.
- Rancher UI/API: HTTPS via its ingress; downstream cluster agents connect out to Rancher over a TLS websocket tunnel [UNVERIFIED in this pass].
- **FIPS (RKE2)**: components are compiled with Go using the FIPS-validated BoringCrypto module (certificate 4407): apiserver, controller-manager, scheduler, kubelet, kube-proxy, kubectl, containerd, runc, etcd, Canal. Ingress NGINX server uses FIPS-validated OpenSSL (Ingress NGINX reached EOL March 2026; Traefik is the default for new clusters from v1.36). Calico, Cilium and Multus are not FIPS-rebuilt.

## Post-quantum status

- No SUSE PQC documentation for Rancher, RKE2, K3s or Fleet. Non-FIPS RKE2/K3s on Kubernetes v1.33+ inherit Go 1.24's default hybrid `X25519MLKEM768` (TLS 1.3, both ends Go 1.24+).
- The RKE2 FIPS page does not mention TLS curves or ML-KEM; assume FIPS-mode RKE2 is classical-only [UNVERIFIED]. Details: `pqc-security.md`.

## Actions

1. Confirm `rke2 secrets-encrypt status` shows encryption enabled; prefer `secretbox` over `aescbc` and rotate keys on a schedule.
2. Protect `encryption-config.json` and etcd snapshots: encrypt node disks and the S3 snapshot bucket, and store the config with backups under separate access control.
3. Choose per cluster between FIPS mode and PQC; verify each hop (Rancher ingress, agent tunnel, 6443, 9345) with OpenSSL 3.5+ `s_client -groups X25519MLKEM768`.
4. On FIPS clusters use Canal (the only FIPS-rebuilt CNI).

## Verification gaps

- RKE2 key size and KMS provider support not stated on the secrets-encryption page (2026-12-05). Rancher server TLS settings and K3s encryption pages not fetched in this pass.
- Go version per RKE2/K3s release not stated on the FIPS page.

## Sources

- https://docs.rke2.io/security/secrets_encryption (fetched 2026-12-05)
- https://docs.rke2.io/security/fips_support (fetched 2026-12-05)
- https://docs.k3s.io/security/secrets-encryption (located via search 2026-12-05, not fetched)
- https://docs.k3s.io/cli/secrets-encrypt (located via search 2026-12-05, not fetched)
- https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04)
