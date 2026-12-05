# Kubernetes Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Managed services (EKS/AKS/GKE) and distributions (OpenShift, RKE2/K3s) change these defaults: see their skills.

## Storage encryption

- **Off by default.** "By default, the API server stores plain-text representations of resources into etcd, with no at-rest encryption"; the default `identity` provider gives no confidentiality.
- Enable with an `EncryptionConfiguration` file passed to kube-apiserver via `--encryption-provider-config`. Providers: `identity`, `aescbc`, `aesgcm`, `secretbox`, `kms` (v1 and v2). Local providers keep the key in that file on the control-plane host, so the KEK is only as safe as the file and its backups.
- **KMS v2 (stable since v1.29) is the recommended provider.** Envelope design: a new DEK is generated per encryption via a KDF from a secret seed plus random data; the seed rotates whenever the KEK rotates. DEKs are wrapped by a KEK "stored and managed in a remote KMS". The API server talks gRPC to a KMS plugin over a local UNIX domain socket; the plugin talks to the remote KMS.
- **KMS v1 is deprecated (v1.28) and disabled by default (v1.29+).**
- Encryption applies only to newly written objects: rewrite existing Secrets after enabling or rotating. etcd snapshots inherit whatever was encrypted at write time; protect snapshot storage separately.
- Encrypt more than Secrets where they hold sensitive data (ConfigMaps, custom resources) by listing them in the config.

## Transport encryption

- Every control-plane hop is TLS via Go `crypto/tls`: client/kubectl -> kube-apiserver, apiserver -> kubelet, apiserver -> etcd (client mTLS), etcd peer replication, apiserver -> webhooks/aggregated APIs, kubelet serving/client certs (TLS bootstrapping).
- TLS floor and suites are set per component with `--tls-min-version` and `--tls-cipher-suites` (kube-apiserver, kubelet). Hybrid PQ groups exist only in TLS 1.3, so never pin the max to 1.2.
- etcd TLS is configured on etcd itself (client and peer certs); without it, etcd peer and client links are plaintext.
- The KMS plugin's own link to the remote KMS is outside Kubernetes: its TLS is whatever the plugin/cloud SDK uses.

## Post-quantum status

- v1.33+ components built with Go 1.24+ negotiate hybrid `X25519MLKEM768` in TLS 1.3 by default (Kubernetes leaves `CurvePreferences` unset). Both ends need Go 1.24+ builds, and the Go default also requires the module's `go.mod` `go` line >= 1.24.
- Mixed Go 1.23/1.24 peers silently fall back to classical X25519. etcd versions must be checked separately.
- No ML-DSA certificates or ServiceAccount token algorithms. KMS v2 DEKs are symmetric (not materially weakened); the KMS plugin's transport and KEK type are the PQ exposure.
- Details: `pqc-security.md`.

## Actions

1. Enable encryption at rest with KMS v2 backed by a cloud KMS or HSM; never leave `identity` first, and avoid local `aescbc`/`aesgcm` keys in production.
2. Rewrite all Secrets after enabling or rotating the KEK, then verify with `etcdctl get` that stored values are no longer readable JSON (expected prefix `k8s:enc:<provider>:` [UNVERIFIED in this pass]).
3. Keep apiserver, kubelet, etcd, kubectl and client-go apps on Go 1.24+ builds (v1.33+), and leave TLS 1.3 enabled everywhere.
4. Require etcd client and peer mTLS, and encrypt etcd snapshot storage.
5. Inventory the KMS plugin's transport to the remote KMS and the KEK type.

## Verification gaps

- The encrypt-data page body (provider strength table, `k8s:enc:` verification section) and the KMS v2 algorithm name (AES-GCM) were not readable in the fetched chunks on 2026-12-05; the `k8s:enc:` prefix is therefore [UNVERIFIED].
- Exact Go minor per release (v1.34+) not confirmed: check `kubectl version -o yaml` `goVersion`.

## Sources

- https://kubernetes.io/docs/tasks/administer-cluster/encrypt-data/ (fetched 2026-12-05, partial)
- https://kubernetes.io/docs/tasks/administer-cluster/kms-provider/ (fetched 2026-12-05)
- https://kubernetes.io/docs/reference/command-line-tools-reference/kube-apiserver/ (located via search 2026-12-05, not fetched)
- https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/ (located via search 2026-12-05, not fetched)
- https://www.kubernetes.dev/blog/2025/07/18/pqc-in-k8s/ (fetched 2026-12-04)
- https://go.dev/doc/go1.24 (Go runtime vendor; not fetched in this batch)
