# kubectl Encryption and Post-Quantum Status

> Baseline from vendor documentation, 2026-12-05. Documentation baseline, not a runtime audit: verify with `kubectl version -o json`.

## Storage encryption

- kubectl keeps credentials in kubeconfig (default `$HOME/.kube/config`, or `KUBECONFIG` / `--kubeconfig`). The file is plaintext YAML: embedded `client-key-data`, bearer tokens, and basic-auth entries are readable by anyone who can read the file.
- Kubernetes warns: only use kubeconfig files from trusted sources; a crafted kubeconfig can execute code or expose files. Inspect untrusted kubeconfigs like shell scripts (exec plugins run commands).
- Exec credential plugins (cloud `get-token` helpers, OIDC) keep long-lived secrets out of the file; their own token caches are the plugin vendor's responsibility.
- Cluster-side Secret encryption at rest (EncryptionConfiguration, KMS v2) is an API server setting, not a kubectl one; see the `containers:kubernetes` skill.

## Transport encryption

- kubectl talks HTTPS to the API server using Go's `crypto/tls`. It verifies the server against `certificate-authority-data`; `insecure-skip-tls-verify: true` disables that and must never be used outside throwaway labs.
- Authentication: client certificates (mTLS), bearer tokens, or exec plugins.
- `kubectl port-forward`, `exec`, `logs`, and `cp` tunnel through the same API server TLS connection.

## Post-quantum status

- Go 1.24+ enables hybrid `X25519MLKEM768` by default in `crypto/tls` (needs the module's `go.mod` `go` line >= 1.24). Kubernetes 1.33 was the first release built with Go 1.24 (`go.mod` `go 1.24.0`); 1.38.0 is built with Go 1.27 and patched 1.35 to 1.37 releases with Go 1.26.
- Both ends must be Go 1.24+ builds (kubectl and API server, plus any load balancer or proxy that terminates TLS); otherwise the handshake falls back to classical X25519.
- Client certificates and service-account tokens stay classical (RSA/ECDSA).

## Actions

1. Use kubectl and clusters on a supported release (1.35 to 1.38 in December 2026); all of them are built with Go 1.24 or later; check `goVersion` for client and server in `kubectl version -o json`.
2. Replace embedded client keys and static tokens with exec plugins / OIDC / short-lived tokens.
3. `chmod 600` kubeconfig files, never commit them, and never accept kubeconfigs from untrusted sources.
4. Remove `insecure-skip-tls-verify` from every context.
5. For managed clusters, confirm whether the provider's endpoint or load balancer terminates TLS and whether it offers ML-KEM.

## Verification gaps

- Default file permissions kubectl applies when writing kubeconfig: not stated on the page read.
- Whether each managed Kubernetes endpoint (EKS, AKS, GKE) negotiates ML-KEM: provider-specific, not stated in Kubernetes docs.

## Sources

- https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/ (fetched 2026-12-05)
- https://go.dev/doc/go1.24 (verified in earlier rounds, not re-fetched 2026-12-05)
- https://go.dev/doc/godebug (verified in earlier rounds, not re-fetched 2026-12-05)
