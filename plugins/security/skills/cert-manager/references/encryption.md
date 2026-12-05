# cert-manager Encryption and Post-Quantum Status

> Baseline from vendor documentation and source read 2026-12-05 (cert-manager.io docs via the cert-manager/website repo; API types and go.mod from github.com/cert-manager/cert-manager). Documentation baseline, not a runtime audit: verify against your installed version (current supported: 1.21 and 1.20; 1.22 planned ~Nov 2026).

## Storage encryption

- cert-manager writes issued certificates and **private keys into Kubernetes Secrets** (`spec.secretName`), plus ACME account keys (`privateKeySecretRef`) and in-cluster CA keys (`CA` issuer). cert-manager adds no encryption of its own: Secrets are only as protected as etcd.
- Enable Kubernetes encryption at rest for Secrets with a KMS provider (see the `containers:kubernetes` skill); without it, keys sit base64-encoded in etcd and etcd backups.
- The controller and cainjector cache TLS Secrets in memory; the docs recommend isolating cert-manager on dedicated nodes so a compromised node cannot read cached keys.
- Optional keystores: `spec.keystores.pkcs12` / `jks` are password-protected via `passwordSecretRef` (or a literal `password`). PKCS#12 profiles: `LegacyRC2`, `LegacyDES`, `Modern2023`, `Modern2026`; prefer a `Modern*` profile.
- The webhook stores its self-signed CA in `secret/cert-manager-webhook-ca`.
- csi-driver keeps keys out of Secrets and etcd (mounted directly into the pod volume).

## Transport encryption

- API server → webhook: HTTPS on `--secure-port` (default 6443), served by a certificate from the webhook's own self-signed CA (dynamic serving). Flags: `--tls-min-version` and `--tls-cipher-suites`; if omitted, Go defaults apply.
- cert-manager components → API server, → Vault, → CyberArk/Venafi, → DNS provider APIs, → ACME CA: HTTPS clients built on Go `crypto/tls`.
- Metrics (controller, webhook, cainjector, TCP 9402): **plain HTTP by default**. Enable TLS with static files (`--metrics-tls-cert-file`, `--metrics-tls-private-key-file` / `metricsTLSConfig.filesystem`) or dynamic signing (`--metrics-dynamic-serving-ca-secret-name` etc.); `--metrics-tls-min-version` and `--metrics-tls-cipher-suites` are available.
- ACME HTTP-01 challenges are plain HTTP by design (public token only). DNS01 self-checks support DNS over HTTPS.
- Go toolchain: v1.21.0 `go.mod` declares `go 1.26.0`; main declares `go 1.27.3`. Go 1.24+ offers X25519MLKEM768 by default when go.mod is ≥ 1.24, so cert-manager's own TLS connections and webhook endpoint are hybrid-PQ when the peer supports it.

## Post-quantum status

- **ML-DSA keys are arriving**: main branch adds `privateKey.algorithm: MLDSA` (`size` 44/65/87, default 44, always PKCS#8) behind the **alpha `MLDSAPrivateKeys` feature gate (off by default, marked "Alpha: v1.22")**, which must be enabled on controller and webhook. Released 1.21 offers only RSA, ECDSA, Ed25519.
- A PQ certificate still needs an issuer that signs ML-DSA; ACME public CAs do not. Detail in `references/pqc-security.md`.
- Hybrid ML-KEM for application traffic is decided by the ingress/mesh that terminates TLS, not by cert-manager.

## Actions

1. Enable KMS-backed encryption at rest for Secrets and restrict Secret read RBAC in namespaces holding cert-manager output.
2. Enable TLS on the metrics endpoints (dynamic serving is simplest) and NetworkPolicy port 9402 to your collector.
3. Set `--tls-min-version=VersionTLS12` (or 1.3) on the webhook and metrics servers if your policy requires an explicit floor.
4. Set `rotationPolicy: Always` and short `duration` so the ML-DSA switch rolls out on renewal; pilot `MLDSAPrivateKeys` only in test clusters once 1.22 ships.
5. Use a `Modern2023`/`Modern2026` PKCS#12 profile and a Secret-sourced keystore password.

## Verification gaps

- Whether 1.22 has been released and still contains `MLDSAPrivateKeys`: GitHub release pages unreachable 2026-12-05; the supported-releases page lists 1.22 as upcoming.
- Default webhook TLS minimum beyond "Go default" is not stated in the docs.

## Sources

- https://cert-manager.io/docs/installation/best-practice/ (read from github.com/cert-manager/website 2026-12-05)
- https://cert-manager.io/docs/concepts/webhook/ (read from github.com/cert-manager/website 2026-12-05)
- https://cert-manager.io/docs/devops-tips/prometheus-metrics/ (read from github.com/cert-manager/website 2026-12-05)
- https://cert-manager.io/docs/cli/webhook/ (read from github.com/cert-manager/website 2026-12-05)
- https://cert-manager.io/docs/releases/ (read from github.com/cert-manager/website 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/master/pkg/apis/certmanager/v1/types_certificate.go (read 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/master/internal/controller/feature/features.go (read 2026-12-05)
- https://github.com/cert-manager/cert-manager/blob/v1.21.0/go.mod (read 2026-12-05)
