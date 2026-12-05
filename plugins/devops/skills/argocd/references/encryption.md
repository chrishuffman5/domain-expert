# Argo CD Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Argo CD has no encryption layer of its own. Cluster credentials (the `argocd-manager` bearer token, TLS config, AWS role ARN) are stored as Kubernetes Secrets in the `argocd` namespace; repository credentials are also kept as Secrets [UNVERIFIED: not stated on the security page]; the repo-server stores no credentials.
- At-rest protection of those Secrets is the cluster's etcd encryption (`EncryptionConfiguration`, ideally a KMS provider): see the `containers` plugin's `kubernetes` skill. Without it they sit base64-encoded in etcd.
- Local admin password: bcrypt hash in `argocd-secret`. API responses and logs redact cluster/Git credentials, OAuth2 client secrets and Secret values.
- Redis caches rendered manifests unencrypted; repo-server keeps local Git clones on its volume (unencrypted unless the node disk is).
- Keep secret values out of Git entirely (External Secrets, Vault, SOPS via a plugin); see the `sops` skill in the security plugin.

## Transport encryption

- **All component traffic uses TLS** (argocd-server, repo-server, application-controller), but internal connections to repo-server and Dex are **non-validating TLS by default**. Set `--repo-server-ca-cert-path` on server and controllers (the notifications controller uses `--argocd-repo-server-ca-cert-path`) to validate; never use `--repo-server-plaintext` / `--dex-server-plaintext` outside a mesh with mTLS.
- **argocd-server and repo-server** flags: `--tlsminversion` (default 1.2), `--tlsmaxversion` (default 1.3), `--tlsciphers` (default `TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384:TLS_RSA_WITH_AES_256_GCM_SHA384`), `--tlscurvepreferences` (default empty = Go defaults). `--insecure` (server) and `--disable-tls` (repo-server, Dex) turn TLS off.
- Certificates: `argocd-server-tls` (hot-reloaded), `argocd-repo-server-tls` and `argocd-dex-server-tls` (restart needed); without them argocd-server generates a self-signed certificate.
- **Redis**: plaintext by default; enable TLS.
- **Outbound**: controller to kube-apiservers (client-go TLS), repo-server to Git (HTTPS or SSH) and Helm/OCI registries; SSO via bundled Dex or a direct OIDC provider. Dex tokens expire after 24 hours.

## Post-quantum status

- Go `crypto/tls` offers hybrid `X25519MLKEM768` by default on Go 1.24+ builds with a `go.mod` `go` line >= 1.24, when `--tlscurvepreferences` is left empty. The flag accepts `X25519MLKEM768`, `SecP256r1MLKEM768` and `SecP384r1MLKEM1024`.
- SSH Git transport, JWT/SSO signatures, GPG commit verification and deploy keys stay classical or unconfirmed.
- Details and verification commands: `pqc-security.md`.

## Actions

1. Configure `--repo-server-ca-cert-path` on every client of repo-server so internal TLS is validated.
2. Enable Redis TLS and etcd encryption at rest (KMS provider) on the Argo CD cluster.
3. Keep `--tlsmaxversion` at 1.3 and `--tlscurvepreferences` empty or led by `X25519MLKEM768`; check `argocd version` shows go1.24+.
4. Replace the default cipher list's `TLS_RSA_WITH_AES_256_GCM_SHA384` (no forward secrecy) with ECDHE-only suites if TLS 1.2 clients remain.
5. Install a real certificate in `argocd-server-tls`; never ship the generated self-signed one.

## Verification gaps

- Redis TLS configuration keys, JWT signing algorithm, and which SSH/Git client repo-server uses per operation: not stated on the pages read (2026-12-05).
- Go toolchain version per Argo CD release: not stated in the docs read.

## Sources

- https://argo-cd.readthedocs.io/en/stable/operator-manual/tls/ (fetched 2026-12-05)
- https://argo-cd.readthedocs.io/en/stable/operator-manual/security/ (fetched 2026-12-05)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
