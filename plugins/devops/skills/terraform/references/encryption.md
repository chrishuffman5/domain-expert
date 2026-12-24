# Terraform Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: where Terraform state and plans are (and are not) encrypted, backend encryption options, CLI/provider TLS, Go-inherited hybrid key exchange.

## Storage encryption

- **Terraform does not encrypt state itself.** Local state is a plaintext file (`terraform.tfstate`); saved plan files carry the same values. Never commit either to Git.
- Remote state encryption is the backend's job, and the method depends on the backend:
  - **HCP Terraform**: encrypts state at rest, supports your own encryption keys, TLS in transit.
  - **S3 backend**: encrypts at rest only when you set `encrypt = true` (add `kms_key_id` for SSE-KMS); TLS in transit.
  - **GCS backend**: supports customer-supplied or customer-managed (Cloud KMS) keys.
  - **azurerm and others**: not described on the sensitive-data page; rely on the storage service's own at-rest encryption and verify.
- Reduce what lands in state: ephemeral values (`ephemeral` on variables/outputs and `ephemeral` blocks) need Terraform **1.10+**; write-only arguments on managed resources need **1.11+**.
- `sensitive = true` only redacts CLI output; the value is still stored in state in plaintext.
- Provider-generated keys (for example `tls_private_key`) are written to state; prefer KMS-held keys.

## Transport encryption

- CLI-to-backend, CLI-to-registry and provider-to-API traffic is HTTPS/TLS using Go's `crypto/tls` in each binary. The CLI and **every provider plugin** are separate Go programs with their own `go.mod`.
- Terraform has no TLS-version or group setting of its own; endpoint policy (cloud API, backend, HCP Terraform) decides what is negotiated.
- Self-hosted backends (Consul, HTTP, PostgreSQL, Kubernetes) must be configured for TLS on their side; check each backend's TLS/skip-verify options and never set "skip verify" in production.

## Post-quantum status

- No Terraform PQC setting or statement as of 2026-12-05. Go binaries offer hybrid `X25519MLKEM768` by default only when built with Go 1.24+ **and** a `go.mod` `go` line >= 1.24, and only if the endpoint supports it.
- At-rest encryption of state (SSE-KMS, GCS CMEK, HCP Terraform) is symmetric and not a quantum priority; state and plans in transit are the harvest-now-decrypt-later exposure.
- Certificates and signatures (provider signing, registry) stay classical. See the PQC section in `SKILL.md`.

## Actions

1. Use a remote backend with encryption on (`encrypt = true` + `kms_key_id` for S3; CMEK for GCS; HCP Terraform), and lock down read access to state.
2. Move secrets out of state: ephemeral values (1.10+), write-only arguments (1.11+), runtime fetches from a secret manager.
3. Keep the CLI and providers current; check each binary's Go toolchain with `go version -m <binary>` (look for `go1.24`+ and no `tlsmlkem=0` in the `DefaultGODEBUG` build line, which a pre-1.24 `go` line sets).
4. Opt in to PQ TLS policies in the infrastructure you declare; defaults on most AWS resources are classical.
5. Never commit state or saved plans; treat plan artifacts in CI as secrets.

## Verification gaps

- The sensitive-data page does not describe azurerm backend encryption or TLS for GCS (as of 2026-12-05).
- Go toolchain and `go.mod` `go` line of current Terraform and major provider releases were not fetched this pass [UNVERIFIED]; check with `go version -m`.

## Sources

- https://developer.hashicorp.com/terraform/language/state/sensitive-data (fetched 2026-12-05)
- https://developer.hashicorp.com/terraform/language/v1.11.x/manage-sensitive-data (located via search 2026-12-05, not fetched)
- https://developer.hashicorp.com/terraform/plugin/best-practices/sensitive-state (located via search 2026-12-05, not fetched)
