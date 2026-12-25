# Terraform Network Automation Encryption and Post-Quantum Status

> Baseline compiled 2026-12-05 from this skill's existing content and repo-wide verified facts; no HashiCorp page was fetched in this pass (batch budget). Documentation baseline, not a runtime audit: verify each provider binary and device API. General state/backend detail: the `terraform` skill (devops plugin).

## Storage encryption

- **State is the sensitive asset**: `terraform.tfstate` holds device credentials, API tokens and full device configuration in plaintext JSON. Never commit it to Git.
- HashiCorp Terraform has no client-side state encryption; protection comes from the backend: e.g. S3 with `encrypt = true` (server-side encryption, KMS-backed where configured) plus `use_lockfile` locking, azurerm or gcs with their platform encryption, or HCP Terraform workspaces.
- OpenTofu 1.7+ adds client-side state encryption (symmetric AES-GCM, keys from PBKDF2 or a cloud KMS key provider); it is a fork, not HashiCorp Terraform.
- Terraform 1.10+ ephemeral values and 1.11+ write-only arguments keep secrets out of plan and state where the provider supports them.
- Plan files (`terraform plan -out`) and `.terraform/` caches also contain secrets; treat CI artifacts the same as state.
- Variables: pass device tokens via environment or a secrets manager, never in committed `.tfvars`.

## Transport encryption

- **Provider to device API**: HTTPS from the provider plugin (ACI APIC, Meraki Dashboard, PAN-OS, FortiOS, BIG-IP). The providers shown in this skill (e.g. ACI, FortiOS) expose an `insecure` (skip TLS verification) flag; `insecure = true` is common in lab examples and disables server authentication. `F5Networks/bigip` skips verification by default (`validate_certs_disable = true`).
- **TLS stack**: each provider is a separate Go binary; TLS versions and groups come from the Go toolchain it was built with and its go.mod `go` line.
- **Runner to backend / registry**: HTTPS to the state backend API and to `registry.terraform.io` for provider downloads (Terraform/OpenTofu core binary's Go TLS).

## Post-quantum status

- Go 1.24+ offers hybrid `X25519MLKEM768` by default only when the binary's go.mod `go` line is 1.24 or later; status therefore varies per provider binary and per Terraform/OpenTofu core release [UNVERIFIED per provider].
- PQ only helps if the device API also offers ML-KEM; most network device management APIs do not yet (see each device vendor skill).
- State encryption is symmetric (AES) on the backend and is not a quantum concern; key-wrapping keys follow the KMS vendor.

## Actions

1. Set `insecure = false` and trust the device CA for every provider outside labs.
2. Store state only in an encrypted, access-controlled remote backend with locking; scrub plan files and CI artifacts.
3. Keep Terraform/OpenTofu and providers current; check the provider's go.mod `go` line (>= 1.24) before claiming hybrid TLS.
4. Probe each device API with `openssl s_client -groups X25519MLKEM768 -connect <device-api>:443` (OpenSSL 3.5+) to see whether it can negotiate ML-KEM.

## Verification gaps

- No HashiCorp or provider documentation fetched this pass; per-provider go.mod versions, Terraform core Go version and HCP Terraform at-rest/BYOK statements are unconfirmed as of 2026-12-05.

## Sources

- https://developer.hashicorp.com/terraform (vendor documentation root; not fetched 2026-12-05)
- https://registry.terraform.io/ (provider registry; not fetched 2026-12-05)
- Go 1.24 release notes on go.dev (hybrid X25519MLKEM768 default, gated by the go.mod `go` line; repo-wide verified fact, not re-fetched 2026-12-05)
