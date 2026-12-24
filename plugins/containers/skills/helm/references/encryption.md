# Helm Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Release records**: "By default, release information is stored in Secrets in the namespace of the release." `HELM_DRIVER` selects `secret` (default), `configmap`, or `sql` (beta, PostgreSQL only).
- Helm does not encrypt release records itself. Helm's docs note release information "might contain sensitive data" (rendered values, including any secrets passed in values) and that Secrets "can be configured for encrypted storage": that is the cluster's etcd encryption (see the `kubernetes` skill; KMS v2 recommended).
- Never use the `configmap` driver for releases that render secrets: ConfigMaps are not covered by a Secrets-only `EncryptionConfiguration`.
- The SQL backend inherits PostgreSQL at-rest controls; Helm's docs show credentials inline in the connection string and say nothing about TLS. Production advice is only "make your database production ready" and mirror RBAC.
- Charts and repositories: packaged charts (`.tgz`) and OCI artifacts are unencrypted; registry/repository storage encryption is the registry's responsibility. Local client state (repository cache, registry credentials in the registry config file) is plaintext on disk.
- Values-file secrets: use external secret stores or SOPS with KMS recipients rather than committing plaintext values.

## Transport encryption

- Helm is a Go client: TLS to the Kubernetes API (via kubeconfig), chart repositories (HTTPS) and OCI registries uses Go `crypto/tls`. Repository flags `--ca-file`, `--cert-file`, `--key-file` enable mTLS; `--insecure-skip-tls-verify` and `--plain-http` disable protection and must not be used outside labs.
- No server component in Helm 3+/4 (Tiller removed), so there is no Helm-owned listener.

## Post-quantum status

- No Helm PQC setting or statement. Helm built with Go 1.24+ (and a `go.mod` `go` line >= 1.24) offers hybrid `X25519MLKEM768` in TLS 1.3 by default; the API server or registry must also support it.
- Chart provenance (`.prov`) is classical OpenPGP. Details: `pqc-security.md`.

## Actions

1. Keep the default `secret` driver and enable etcd encryption at rest (KMS v2) on every cluster Helm deploys to.
2. Keep secrets out of values files: reference external secrets or use KMS-backed SOPS.
3. Never pass `--insecure-skip-tls-verify` or `--plain-http` in pipelines; pin OCI charts by digest and verify signatures.
4. Check `helm version` reports a Go 1.24+ build.

## Verification gaps

- Whether Helm encodes or compresses release payloads is not stated on the storage-backends section read (2026-12-05).
- Helm's TLS flags and Go version per release were not re-fetched in this pass.

## Sources

- https://helm.sh/docs/topics/advanced/ (fetched 2026-12-05)
- https://helm.sh/docs/topics/provenance/ (not fetched in this pass)
- https://helm.sh/docs/helm/helm/ (located via search 2026-12-05, not fetched)
- https://go.dev/doc/go1.24 (Go runtime vendor; not fetched in this batch)
