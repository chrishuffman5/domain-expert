---
name: opentofu
description: "Covers OpenTofu, the open-source Terraform fork: HCL, providers, state management, modules, migration from Terraform, feature parity, divergences, and community ecosystem. WHEN: \"OpenTofu\", \"tofu plan\", \"tofu apply\", \"Terraform fork\", \"OpenTofu migration\", \"tofu state\", \"MPL license Terraform\". Do NOT use for Terraform-proper questions with no OpenTofu angle — use the `terraform` skill."
license: MIT
---

# OpenTofu Technology Expert

This skill covers OpenTofu, the open-source fork of Terraform maintained by the Linux Foundation. OpenTofu was created in response to HashiCorp's license change from MPL 2.0 to BSL 1.1 in August 2023. Latest release is 1.13.13 (22 December 2026). Supported release series: 1.13 (until 1 August 2027) and 1.12 (until 1 February 2027); 1.11 ended 1 August 2026.

OpenTofu maintains broad compatibility with Terraform but diverges on newer features. For version-specific questions read `references/versions/<v>.md`. For foundational IaC concepts (state, drift, idempotency), refer to the parent IaC agent.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Architecture / internals** -- Load `references/architecture.md`
   - **Best practices** -- Load `references/best-practices.md`
   - **Migration from Terraform** -- Cover compatibility, state migration, provider reuse

2. **Identify context** -- Is the user migrating from Terraform, starting fresh, or maintaining an existing OpenTofu setup?

3. **Note divergences** -- OpenTofu and Terraform share a common heritage but diverge on features after the fork point. Always clarify which features are OpenTofu-specific vs shared.

## Core Architecture

OpenTofu shares the same fundamental architecture as Terraform:

- **HCL configuration** -- Same HCL syntax, same `.tf` file format
- **Provider plugin protocol** -- Uses the same gRPC provider protocol (versions 5 and 6). Most Terraform providers work with OpenTofu.
- **State file** -- Same format (version 4). State files are interchangeable between Terraform and OpenTofu.
- **Module system** -- Same module structure, same registry protocol
- **CLI workflow** -- `tofu init`, `tofu plan`, `tofu apply` (drop-in replacement for `terraform` commands)

### Key Differences from Terraform

| Feature | OpenTofu | Terraform |
|---|---|---|
| **License** | MPL 2.0 (open source) | BSL 1.1 (source-available) |
| **Governance** | Linux Foundation, community-driven | HashiCorp (an IBM company) |
| **Registry** | OpenTofu Registry (`registry.opentofu.org`) | Terraform Registry |
| **State encryption** | Native state encryption (client-side) | No native encryption (rely on backend) |
| **Variables in `backend` / module `source`** | Early evaluation (1.8+) | Module `source`/`version` only, with `const = true` (1.15+); not in `backend` |
| **Provider-defined functions** | 1.7+ | 1.8+ |
| **`enabled` meta-argument** | 1.11+ (`lifecycle { enabled = ... }`) | No |
| **Provider `for_each`** | 1.9+ (aliased providers) | No |
| **`-exclude` planning option** | 1.9+ | No |
| **Ephemeral values / write-only attributes** | 1.11+ | 1.10+ / 1.11+ |
| **OCI registries for modules and provider mirrors** | 1.10+ | No |
| **`lifecycle { destroy = false }`** | 1.12+ | 1.16+ |
| **Stacks** | Not supported | HCP Terraform / Terraform Enterprise |
| **Cloud integration** | No project-run service; `cloud` block works with compatible third-party platforms | HCP Terraform / Terraform Enterprise |

### State Encryption

OpenTofu's standout feature — client-side state encryption:

```hcl
terraform {
  encryption {
    key_provider "pbkdf2" "my_passphrase" {
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "my_method" {
      keys = key_provider.pbkdf2.my_passphrase
    }

    state {
      method = method.aes_gcm.my_method
    }

    plan {
      method = method.aes_gcm.my_method
    }
  }
}
```

Key providers: `pbkdf2`, `aws_kms`, `gcp_kms`, `azure_vault` (1.11+), `openbao` (Vault fork), `external` (1.10+).

### Early Variable/Locals Evaluation

Since 1.8, OpenTofu allows variables and locals in `backend` and module `source` (values must be resolvable at `tofu init`):

```hcl
# OpenTofu only — not valid in Terraform
variable "environment" {
  type = string
}

terraform {
  backend "s3" {
    bucket = "mycompany-${var.environment}-state"
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
}
```

## Migration from Terraform

### Compatibility Assessment

1. **CLI**: Replace `terraform` with `tofu` — most commands are identical
2. **State**: State files are compatible. No conversion needed.
3. **Providers**: Most providers work. Check the OpenTofu Registry for availability.
4. **Modules**: Terraform Registry modules work if they don't use BSL-only features.
5. **Backend**: Same backend types supported (S3, GCS, Azure Blob, Consul, pg).

### Migration Steps

```bash
# 1. Install OpenTofu
brew install opentofu    # macOS
# or download from https://opentofu.org/docs/intro/install/

# 2. Verify version
tofu version

# 3. Initialize (downloads providers from OpenTofu Registry)
tofu init

# 4. Validate
tofu validate

# 5. Plan (compare against existing state)
tofu plan

# 6. If plan matches expectations, you're migrated
# State file remains in the same backend — no migration needed
```

### Breaking Points

- **HCP Terraform features**: Sentinel policies, Stacks, and HashiCorp-run remote execution have no equivalent in OpenTofu itself
- **Newer Terraform features**: features added after the 1.5 fork may be missing or differ (actions, `terraform query`, `.tfcomponent.hcl` Stacks)
- **Provider mirroring**: Some providers may lag in the OpenTofu Registry. Use `provider_installation` block to configure mirrors.

Unqualified provider addresses resolve to `registry.opentofu.org`. There is no automatic fallback to the Terraform Registry; use `provider_installation` mirrors or an explicit source hostname.

## CLI Reference

```bash
# Core workflow (identical to Terraform)
tofu init              # Initialize, download providers
tofu plan              # Preview changes
tofu apply             # Apply changes
tofu destroy           # Destroy all resources

# State management
tofu state list
tofu state show <resource>
tofu state mv <source> <dest>
tofu state rm <resource>
tofu import <resource> <id>

# Validation and formatting
tofu validate
tofu fmt -check -recursive
tofu test              # Run tests

# State encryption
tofu apply             # Writes state with the configured encryption
```

Enabling encryption on existing state needs a temporary `method "unencrypted"` plus a `fallback` block, then `tofu apply`; see `references/diagnostics.md`.

## Version-Specific Guidance

| Version | Reference | Status (December 2026) |
|---|---|---|
| 1.13 | `references/versions/1.13.md` | Supported until 1 August 2027; latest 1.13.13 |
| 1.12 | `references/versions/1.12.md` | Supported until 1 February 2027 |
| 1.11 | `references/versions/1.11.md` | End of life since 1 August 2026 |

## Official Vendor Sources
Cite and fetch only these domains for OpenTofu; anything else needs owner vetting.
- Vendor: OpenTofu (Linux Foundation)
- Domains: `opentofu.org`, `github.com/opentofu`
- Key pages: https://opentofu.org/docs/language/state/encryption, https://opentofu.org/docs/intro/install/

## Post-Quantum Cryptography (PQC)

As of 2026-12, OpenTofu has no PQC setting. Its client-side state encryption is symmetric (`aes_gcm`), which is not materially weakened by quantum computers at 256-bit keys; the quantum exposure is how the data key is obtained and the TLS to the backend and key provider. The CLI and each provider are Go binaries, so TLS offers hybrid `X25519MLKEM768` only when built with Go 1.24+ and a `go.mod` `go` line >= 1.24, and only if the endpoint supports it (AWS KMS and Google Cloud KMS endpoints accept hybrid ML-KEM).

- Always use 32-byte keys with `aes_gcm` and a KMS key provider (`aws_kms`, `gcp_kms`) or `openbao` in production; keep `pbkdf2` for development with long passphrases from a secret manager.
- Always encrypt both `state` and `plan`; plans carry the same secrets.
- Rotate keys with the `fallback` block (see `references/architecture.md`) so a future key-provider or algorithm change is a routine re-encryption.
- Opt in to PQ TLS policies (for example AWS `ELBSecurityPolicy-TLS13-*-PQ-2025-09`) in the infrastructure you declare; defaults are classical.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — OpenTofu internals, registry architecture, provider compatibility layer, state encryption deep dive, fork divergence tracking
- `references/best-practices.md` — Migration strategies, provider pinning, state encryption configuration, CI/CD integration, community module usage
- `references/diagnostics.md` — Provider compatibility issues, state migration errors, encryption key management, registry resolution failures
- `references/versions/<v>.md` — Per-series changes, upgrade notes, support dates (1.11, 1.12, 1.13)
- `references/encryption.md` — Storage and transport encryption baseline, post-quantum status, actions, vendor sources
