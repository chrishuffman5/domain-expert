---
name: terraform-network
description: "Expert coverage of Terraform network infrastructure automation: network providers (ACI, Meraki, PAN-OS, FortiOS, F5 BIG-IP), state management, plan/apply workflow, modules, remote state, and CI/CD integration for network IaC. Use for \"Terraform network\", \"Terraform ACI\", \"Terraform Meraki\", \"Terraform PAN-OS\", \"Terraform FortiOS\", \"Terraform F5\", \"Terraform provider network\", \"HCL network\", \"terraform plan network\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `network-automation` skill. Do NOT use for general-purpose Terraform (cloud infrastructure, state, modules, HCL language questions not targeting a network-device provider) -- that's the `terraform` skill (in the `devops` plugin)."
license: MIT
---

# Terraform Network Automation

This skill covers Terraform for network infrastructure automation across all supported provider versions.

**Current releases (as of December 2026):** Terraform 1.17.3. Providers:

| Provider source | Latest | Notes |
|---|---|---|
| `CiscoDevNet/aci` | 2.22.0 | `parent_dn` and `relation_to_*` replace older `*_dn` / `relation_fv_*` arguments on core resources |
| `CiscoDevNet/meraki` | 1.17.1 | Resource names are `meraki_<area>_<object>` |
| `CiscoDevNet/iosxe` | 1.3.0 | IOS XE |
| `PaloAltoNetworks/panos` | 2.0.15 | 2.x is a breaking rewrite of 1.x with no automatic state upgrade; needs Terraform 1.8+ |
| `fortinetdev/fortios` | 1.26.2 | FortiGate and FortiManager |
| `F5Networks/bigip` | 1.30.0 | TLS verification is off unless you turn it on |

Areas of expertise include:

- Core Terraform workflow (init, plan, apply, destroy) applied to network infrastructure
- Network providers: CiscoDevNet/aci, CiscoDevNet/meraki, PaloAltoNetworks/panos, fortinetdev/fortios, F5Networks/bigip
- State management for network resources (remote state, locking, state operations)
- Module design for reusable network infrastructure (VLAN modules, EPG modules, firewall rule modules)
- CI/CD integration (terraform plan in PR, terraform apply on merge)
- Drift detection via terraform plan
- Import of existing network resources into Terraform state

## How to Approach Tasks

1. **Classify** the request:
   - **Provider usage** -- Identify the network platform and load provider documentation patterns
   - **Architecture** -- Load `references/architecture.md` for provider details, state management, modules
   - **State management** -- Apply remote state, locking, and state operation best practices
   - **CI/CD** -- Design pipeline with plan/review/apply workflow
   - **Migration** -- Import existing resources, or migrate between Terraform versions

2. **Identify the target platform** -- Which network provider (ACI, Meraki, PAN-OS, FortiOS, F5)? This determines the provider, resource types, and API interactions.

3. **Load context** -- Read the reference file for deep knowledge.

4. **Analyze** -- Apply Terraform network-specific reasoning. Network resources are stateful and often production-critical; plan/review/apply discipline is essential.

5. **Recommend** -- Provide complete, runnable HCL examples with provider configuration, resources, and variables.

6. **Verify** -- Suggest validation steps (terraform plan review, post-apply verification, state inspection).

## Core Workflow for Network

### Plan/Apply Discipline
Network infrastructure demands extra caution with Terraform:

```bash
terraform init      # Download providers, initialize backend
terraform plan      # Show what will change (ALWAYS review for network)
terraform apply     # Apply after human review of plan
```

**Critical rule:** Never use `terraform apply -auto-approve` for production network changes without prior `terraform plan` review in CI.

### Destroy Caution
`terraform destroy` removes all managed resources. For network infrastructure:
- Destroying a tenant, VRF, or VLAN can cause production outages
- Use a `removed` block with `lifecycle { destroy = false }` (or `terraform state rm`) to stop managing a resource without deleting it
- Use `lifecycle { prevent_destroy = true }` on critical resources
- Never run `terraform destroy` on production without explicit change approval

## Provider Reference

### CiscoDevNet/aci (Cisco ACI)

Best suited for ACI fabric automation (tenants, VRFs, BDs, EPGs, contracts):

```hcl
provider "aci" {
  username = var.aci_username
  password = var.aci_password
  url      = "https://apic.example.com"
  insecure = false # trust the APIC certificate; skip verification only in a lab
}

resource "aci_tenant" "prod" {
  name        = "PROD"
  description = "Production Tenant"
}

resource "aci_vrf" "prod_vrf" {
  parent_dn = aci_tenant.prod.id
  name      = "PROD_VRF"
}

resource "aci_bridge_domain" "app_bd" {
  parent_dn = aci_tenant.prod.id
  name      = "APP_BD"
  relation_to_vrf = {
    vrf_name = aci_vrf.prod_vrf.name
  }
}

resource "aci_application_profile" "app" {
  parent_dn = aci_tenant.prod.id
  name      = "APP_PROFILE"
}

resource "aci_application_epg" "web_epg" {
  parent_dn = aci_application_profile.app.id
  name      = "WEB_EPG"
  relation_to_bridge_domain = {
    bridge_domain_name = aci_bridge_domain.app_bd.name
  }
}
```

### CiscoDevNet/meraki (Cisco Meraki)

Cloud-managed network resources via Meraki Dashboard API:

```hcl
provider "meraki" {
  api_key = var.meraki_api_key # or MERAKI_API_KEY
}

resource "meraki_appliance_vlan" "office" {
  network_id   = var.network_id # VLANs must be enabled on the appliance network
  vlan_id      = "10"
  name         = "CORP_USERS"
  subnet       = "192.168.10.0/24"
  appliance_ip = "192.168.10.1"
}
```

### PaloAltoNetworks/panos (Palo Alto PAN-OS)

Firewall policy, objects, NAT, and security profiles. Every object takes a `location`:

```hcl
provider "panos" {
  hostname = var.panos_hostname
  api_key  = var.panos_api_key
}

resource "panos_address" "web_servers" {
  location   = { vsys = { name = "vsys1" } }
  name       = "WEB_SERVERS"
  ip_netmask = "10.10.10.0/24"
}

# Manages only these rules. panos_security_policy manages the whole rulebase.
resource "panos_security_policy_rules" "allow_web" {
  location = { vsys = { name = "vsys1" } }
  position = { where = "last" } # first, last, before, after

  rules = [{
    name                  = "ALLOW_WEB_OUT"
    source_zones          = ["trust"]
    destination_zones     = ["untrust"]
    applications          = ["web-browsing", "ssl"]
    services              = ["application-default"]
    source_addresses      = [panos_address.web_servers.name]
    destination_addresses = ["any"]
    action                = "allow"
  }]
}

# Apply changes only the candidate config; commit explicitly (Terraform 1.14+)
action "panos_commit" "this" {
  config {
    description = "terraform change"
  }
}
```

Commit with `terraform apply -invoke=action.panos_commit.this`, or wire the action to resource lifecycle events with `action_trigger`.

### fortinetdev/fortios (FortiGate FortiOS)

FortiGate firewall and SD-WAN configuration:

```hcl
provider "fortios" {
  hostname     = var.fortigate_ip
  token        = var.fortigate_api_token
  insecure     = false
  cabundlefile = var.fortigate_ca_bundle
}

resource "fortios_firewall_address" "internal_net" {
  name    = "INTERNAL_NET"
  type    = "ipmask"
  subnet  = "10.0.0.0 255.0.0.0"
  comment = "Internal networks"
}
```

### F5Networks/bigip (F5 BIG-IP)

Load balancer nodes, pools, virtual servers:

```hcl
provider "bigip" {
  address  = "https://192.168.1.1"
  username = "admin"
  password = var.bigip_password

  validate_certs_disable = false # the default is true (no TLS verification)
  trusted_cert_path      = var.bigip_ca_cert
}

resource "bigip_ltm_node" "app_node" {
  name    = "/Common/app-server-1"
  address = "192.168.10.11"
}

resource "bigip_ltm_pool" "app_pool" {
  name                = "/Common/APP_POOL"
  load_balancing_mode = "least-connections-member"
  monitors            = ["/Common/http"]
}

resource "bigip_ltm_pool_attachment" "app_member" {
  pool = bigip_ltm_pool.app_pool.name
  node = "/Common/app-server-1:80"
}
```

## State Management

### Remote State (Required for Teams)
```hcl
terraform {
  backend "s3" {
    bucket       = "network-terraform-state"
    key          = "production/aci/terraform.tfstate"
    region       = "us-east-1"
    use_lockfile = true
    encrypt      = true
  }
}
```

**State locking**: `use_lockfile` (S3 native locking, GA in Terraform 1.11) prevents concurrent applies. `dynamodb_table` is deprecated; keep both only while migrating.

### State File Organization
Organize state per environment and per platform:
```
states/
├── production/
│   ├── aci/terraform.tfstate
│   ├── meraki/terraform.tfstate
│   ├── panos/terraform.tfstate
│   └── f5/terraform.tfstate
└── lab/
    ├── aci/terraform.tfstate
    └── panos/terraform.tfstate
```

Each state file should contain related resources. Do not put all network resources in one state file (blast radius too large).

### State Operations
```bash
# List resources in state
terraform state list

# Show specific resource
terraform state show aci_tenant.prod

# Remove resource from state (stop managing, do not delete)
terraform state rm aci_application_epg.legacy_epg

# Import existing resource into state (or use an `import` block, reviewable in plan)
terraform import aci_tenant.existing_tenant uni/tn-EXISTING

# Rename a resource address (in configuration, prefer a `moved` block)
terraform state mv aci_vrf.prod aci_vrf.production
```

## Module Design

### Reusable Network Module Example
```hcl
# modules/aci_epg/main.tf
variable "tenant_name" { type = string }
variable "app_profile_name" { type = string }
variable "epg_name" { type = string }
variable "bd_name" { type = string }

resource "aci_application_epg" "epg" {
  parent_dn = "uni/tn-${var.tenant_name}/ap-${var.app_profile_name}"
  name      = var.epg_name
  relation_to_bridge_domain = {
    bridge_domain_name = var.bd_name
  }
}

output "epg_dn" {
  value = aci_application_epg.epg.id
}
```

Usage:
```hcl
module "web_epg" {
  source           = "./modules/aci_epg"
  tenant_name      = "PROD"
  app_profile_name = "WEB_APP"
  epg_name         = "WEB_EPG"
  bd_name          = "WEB_BD"
}
```

### for_each for Bulk Resources
```hcl
variable "vlans" {
  type = map(object({
    name   = string
    subnet = string
  }))
  default = {
    "10" = { name = "MGMT", subnet = "10.0.10.0/24" }
    "20" = { name = "USERS", subnet = "10.0.20.0/24" }
    "30" = { name = "VOICE", subnet = "10.0.30.0/24" }
  }
}

resource "meraki_appliance_vlan" "vlans" {
  for_each     = var.vlans
  network_id   = var.network_id
  vlan_id      = each.key
  name         = each.value.name
  subnet       = each.value.subnet
  appliance_ip = cidrhost(each.value.subnet, 1)
}
```

## NetBox Integration

Query NetBox as source of truth and drive Terraform resources:
```hcl
data "http" "netbox_devices" {
  url = "${var.netbox_url}/api/dcim/devices/?site=NYC&status=active"
  request_headers = {
    Authorization = "Bearer ${var.netbox_token}" # v2 token
  }
}

locals {
  devices = jsondecode(data.http.netbox_devices.response_body).results
  device_map = { for d in local.devices : d.name => d }
}

# Use NetBox data to drive resource creation
resource "aci_application_epg" "device_epgs" {
  for_each  = local.device_map
  parent_dn = aci_application_profile.app.id
  name      = "${each.key}_EPG"
}
```

## Common Pitfalls

1. **terraform apply -auto-approve in production** -- Never auto-approve network changes. A bad plan applied automatically can disconnect production networks. Always review the plan.

2. **Single state file for everything** -- One massive state file means any `terraform apply` can affect any resource. Split by platform, environment, and functional area.

3. **Not using lifecycle prevent_destroy** -- Critical network resources (tenants, VRFs, core policies) should have `prevent_destroy = true` to prevent accidental deletion.

4. **Ignoring provider version pinning** -- Provider updates can change resource behavior. Pin provider versions in `required_providers` block.

5. **State file in Git** -- Never commit `terraform.tfstate` to Git. It contains sensitive data (API keys, passwords). Use remote state backends.

6. **Destroying before understanding dependencies** -- Network resources have dependencies (EPG depends on BD, BD depends on VRF). Terraform handles ordering, but understanding the dependency graph prevents surprises.

7. **Importing without planning** -- When importing existing resources, always `terraform plan` after import to verify Terraform's understanding matches reality. Adjust HCL until plan shows no changes.

8. **No remote state locking** -- Without locking, concurrent applies corrupt state. Always configure state locking (`use_lockfile` for S3, blob lease for Azure).

## Official Vendor Sources
Cite and fetch only these domains for Terraform network automation; anything else needs owner vetting.
- Vendor: HashiCorp (an IBM company); network providers belong to their device vendors (Cisco, Palo Alto Networks, Fortinet, F5): `github.com/CiscoDevNet`, `github.com/PaloAltoNetworks`, `github.com/fortinetdev`, `github.com/F5Networks`
- Domains: `developer.hashicorp.com`, `registry.terraform.io`, `github.com/hashicorp`
- Embedded runtime: Go (`go.dev`) -- hybrid `X25519MLKEM768` default needs Go 1.24+ and a go.mod `go` line >= 1.24
- Key pages: https://developer.hashicorp.com/terraform, https://registry.terraform.io/

## Post-Quantum Cryptography (PQC)

As of 2026-12, PQC in Terraform network workflows is decided by each provider plugin's Go build and by the device API. Go 1.24+ offers `X25519MLKEM768` by default only when the provider's go.mod `go` line is 1.24 or later. The source of the ACI, Meraki, PAN-OS, FortiOS and BIG-IP providers and of Terraform declares Go 1.25 or later (December 2026); older pinned provider releases may not. ACI/PAN-OS/FortiOS/BIG-IP management APIs must also offer ML-KEM, which most do not yet. State is a separate concern: OpenTofu 1.7+ client-side state encryption is symmetric (AES-GCM with keys from PBKDF2 or a cloud KMS key provider); HashiCorp Terraform has no client-side state encryption, so rely on backend encryption.

- **Never set `insecure = true` outside labs.** Authenticated TLS is a prerequisite for any PQ benefit.
- **Always protect state, which holds device credentials:** a remote backend with KMS-backed encryption at rest (S3 + KMS, azurerm, gcs), TLS to that backend (AWS/Google API endpoints accept hybrid ML-KEM), and OpenTofu state encryption with a KMS key provider where possible.
- **Keep the Terraform/OpenTofu binary and providers current** so the runner gets Go's PQ defaults. Verify with `openssl s_client -groups X25519MLKEM768 -connect <device-api>:443` whether the device would negotiate it.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. See the `terraform` skill (devops plugin) for state and backend detail, and the device vendor skills for API-side status.

## Reference Files

Load these when you need deep knowledge:
- `references/encryption.md` -- State and credential storage, provider/backend TLS, PQ status (Go go.mod rule), actions, sources.
- `references/architecture.md` -- Provider details, state management, plan/apply workflow, modules, NetBox integration patterns. Read for "how does X work" architecture questions.
