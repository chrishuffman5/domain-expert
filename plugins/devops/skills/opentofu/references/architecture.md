# OpenTofu Architecture

## Fork History and Divergence

OpenTofu forked from the MPL-licensed Terraform 1.5 series after the August 2023 license change. Since then:

- **Shared heritage**: Core HCL parser, provider protocol, state format, backend system
- **Independent development**: State encryption, early evaluation, registry, provider `for_each`, `enabled`, `-exclude`, OCI distribution
- **Provider compatibility**: OpenTofu uses the same provider protocol, so most providers work without modification

### Feature Timeline

Version numbers do not map onto Terraform releases; check each feature, not the number.

| OpenTofu | Added |
|---|---|
| 1.6 | First release |
| 1.7 | State encryption, provider-defined functions, `removed` blocks, `for_each` on `import` |
| 1.8 | Early evaluation of variables/locals, `.tofu` files, test mocks |
| 1.9 | Provider `for_each`, `-exclude` |
| 1.10 | OCI registries, S3 locking without DynamoDB, deprecated variables/outputs |
| 1.11 | Ephemeral values, write-only attributes, `enabled` |
| 1.12 | `lifecycle { destroy = false }`, `const` variables, `language` block |
| 1.13 | `convert()`, linting (experimental), symbol libraries (experimental), WinRM removed |

## Registry Architecture

### OpenTofu Registry

The OpenTofu Registry (`registry.opentofu.org`) serves providers and modules:

- **Providers**: Indexes provider releases submitted to the registry; downloads come from the publishers' release artifacts
- **Separate namespace**: Not a proxy of the Terraform Registry
- **Module registry**: Supports the same module registry protocol as Terraform

### Provider Resolution

```
tofu init
    │
    ▼
┌──────────────────┐
│ Read required_    │
│ providers block   │
└──────┬───────────┘
       │
┌──────▼───────────┐
│ Check lock file   │  .terraform.lock.hcl
│ (exact versions)  │
└──────┬───────────┘
       │
┌──────▼───────────┐
│ Query OpenTofu    │  registry.opentofu.org
│ Registry          │  (no Terraform Registry fallback)
└──────┬───────────┘
       │
┌──────▼───────────┐
│ Download + verify │  SHA256 hash + GPG signature
└──────┬───────────┘
       │
┌──────▼───────────┐
│ Store in          │  .terraform/providers/
│ plugin cache      │
└──────────────────┘
```

### Provider Installation Configuration

```hcl
# CLI configuration file (~/.tofurc): restrict where providers come from
provider_installation {
  # Mirror for air-gapped environments
  filesystem_mirror {
    path    = "/usr/share/terraform/providers"
    include = ["registry.opentofu.org/*/*"]
  }

  # Network mirror
  network_mirror {
    url     = "https://providers.example.com/"
    include = ["example.com/*/*"]
  }

  # Everything else comes from its origin registry
  direct {
    exclude = ["registry.opentofu.org/*/*", "example.com/*/*"]
  }
}
```

1.10+ also supports `oci_mirror` blocks to install providers from OCI registries.

## State Encryption Deep Dive

### Encryption Architecture

```
┌─────────────┐     ┌──────────────┐     ┌──────────────┐
│ State Data   │────▶│ Key Provider │────▶│ Encryption   │
│ (JSON)       │     │ (KMS/PBKDF2) │     │ Method       │
└─────────────┘     └──────────────┘     │ (AES-GCM)    │
                                          └──────┬───────┘
                                                 │
                                          ┌──────▼───────┐
                                          │ Encrypted    │
                                          │ State File   │
                                          │ (backend)    │
                                          └──────────────┘
```

### Key Providers

| Provider | Key Source | Use Case |
|---|---|---|
| `pbkdf2` | Passphrase-derived | Development, simple setups |
| `aws_kms` | AWS KMS key | AWS environments |
| `gcp_kms` | GCP Cloud KMS key | GCP environments |
| `azure_vault` | Azure Key Vault (1.11+) | Azure environments |
| `openbao` | OpenBao (Vault fork) | Self-hosted key management |
| `external` | External program (1.10+) | Other key systems |

### Encryption Targets

```hcl
terraform {
  encryption {
    key_provider "aws_kms" "state_key" {
      kms_key_id = "alias/tofu-state-key"
      region     = "us-east-1"
    }

    method "aes_gcm" "state_enc" {
      keys = key_provider.aws_kms.state_key
    }

    # Encrypt state file
    state {
      method   = method.aes_gcm.state_enc
      enforced = true    # Fail if encryption unavailable
    }

    # Encrypt plan files
    plan {
      method   = method.aes_gcm.state_enc
      enforced = true
    }
  }
}
```

### Key Rotation

```hcl
terraform {
  encryption {
    key_provider "aws_kms" "new_key" {
      kms_key_id = "alias/tofu-state-key-v2"
    }
    key_provider "aws_kms" "old_key" {
      kms_key_id = "alias/tofu-state-key-v1"
    }

    method "aes_gcm" "new_enc" {
      keys = key_provider.aws_kms.new_key
    }
    method "aes_gcm" "old_enc" {
      keys = key_provider.aws_kms.old_key
    }

    state {
      method = method.aes_gcm.new_enc
      fallback {
        method = method.aes_gcm.old_enc    # Decrypt with old, encrypt with new
      }
    }
  }
}
```

## Early Variable Evaluation

OpenTofu evaluates variables and locals before backend and module source resolution:

```hcl
variable "region" {
  type    = string
  default = "us-east-1"
}

variable "environment" {
  type = string
}

# Variables in backend config — OpenTofu only
terraform {
  backend "s3" {
    bucket = "mycompany-${var.environment}-tfstate"
    key    = "infrastructure/terraform.tfstate"
    region = var.region
  }
}

# Variables in module source — OpenTofu only
module "vpc" {
  source  = "git::https://github.com/org/modules.git//vpc?ref=${var.module_version}"
  # ...
}
```

This covers many cases that otherwise need `-backend-config` flags or a wrapper for dynamic backend configuration.
