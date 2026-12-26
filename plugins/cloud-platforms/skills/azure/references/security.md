# Azure Security Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. Microsoft Entra ID (Formerly Azure AD)

### License Tiers

> Prices as of 2026-12-26 (Entra Suite: $12/user/mo): https://www.microsoft.com/en-us/security/business/microsoft-entra-pricing

| Feature | Free | P1 ($7/user/mo) | P2 ($10/user/mo) |
|---------|------|-----------------|-----------------|
| Basic SSO, MFA (security defaults) | Yes | Yes | Yes |
| **Conditional Access** | No | Yes | Yes |
| App Proxy (publish on-prem apps) | No | Yes | Yes |
| Dynamic Groups | No | Yes | Yes |
| **Privileged Identity Management (PIM)** | No | No | Yes |
| **Identity Protection** (risk-based) | No | No | Yes |
| Access Reviews | No | No | Yes |

**P1 is essential for production** -- Conditional Access alone justifies it. Enables "require MFA from untrusted networks," "block legacy auth," "require compliant devices."

**P2 for governance-heavy organizations** -- PIM (just-in-time admin), Identity Protection, Access Reviews for compliance.

**Tip:** P1 is included in Microsoft 365 E3 and Business Premium, P2 in E5. Advanced governance (lifecycle workflows and more) needs Microsoft Entra ID Governance or the Microsoft Entra Suite.

### Managed Identities

**Always prefer managed identities over service principals with client secrets.**

| Aspect | Managed Identity | Service Principal + Secret |
|--------|-----------------|---------------------------|
| Credential management | None (Azure handles rotation) | Manual rotation, leakage risk |
| Security risk | Minimal (no extractable credential) | Secret leakage, forgotten rotation |
| Works with | Azure resources only | Any environment |

- **System-assigned:** Tied to resource lifecycle. Use for 1:1 identity (VM accessing Key Vault).
- **User-assigned:** Independent lifecycle. Use for shared identity (fleet of VMs accessing same storage).
- **Code:** `DefaultAzureCredential` auto-discovers identity at runtime.
- **External systems:** Use Workload Identity Federation (OIDC) for GitHub Actions, on-prem.

### Conditional Access Baseline Policies

Every production tenant should have:

1. **Require MFA for all users** -- non-negotiable.
2. **Block legacy authentication** -- POP3, IMAP, SMTP basic auth bypass MFA.
3. **Require MFA for admin roles** -- Global Admin, Exchange Admin, etc.
4. **Require compliant or hybrid-joined device** -- for sensitive applications.
5. **Block high-risk locations** -- use named locations for trusted networks.
6. **Session controls** -- enforce sign-in frequency based on risk.

### Microsoft Entra External ID

Customer-facing identity (not employee):
- Use External ID (external tenant) for new work. Azure AD B2C is not sold to new customers since 2025-05-01; existing B2C tenants continue.
- Core offering free for the first 50,000 monthly active users; add-ons are charged from the first user.

---

## 2. Azure Key Vault

### SKU Comparison

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Key Vault': https://prices.azure.com/api/retail/prices

| Feature | Standard | Premium |
|---------|----------|---------|
| Software-protected keys | Yes | Yes |
| HSM-protected keys (FIPS 140-3 Level 3) | No | Yes |
| Managed HSM (single-tenant, FIPS 140-3 Level 3) | Separate service ($3.20/hr per unit) | Separate service |

### Pricing

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Key Vault': https://prices.azure.com/api/retail/prices

- Secret operations: $0.03/10K transactions.
- RSA 2048 key operations: $0.03/10K. Other key types: $0.15/10K.
- HSM-protected keys (Premium): $1 per RSA 2048 key per month, $5 per key per month for other types (first volume tier), plus operations.
- Typical app with 1M secret reads/month: ~$3.

### Best Practices

1. **Access with managed identity.** Assign Key Vault Secrets User or Crypto User roles via RBAC. No credentials.
2. **RBAC over access policies.** Finer-grained control, integrates with PIM.
3. **Soft-delete + purge protection.** Enabled by default. Retains 7-90 days. Essential for DR.
4. **Secret rotation.** Integrate Event Grid + Functions for automatic rotation.
5. **Certificate management.** Auto-renew from DigiCert/GlobalSign. Let's Encrypt via community solutions.
6. **Network restriction.** Private Endpoint + firewall rules in production. Deny public access.
7. **Separate vaults per environment.** Production secrets must never share a vault with dev/test.

### Key Vault References in App Service / Functions

```
@Microsoft.KeyVault(SecretUri=https://myvault.vault.azure.net/secrets/MySecret/)
@Microsoft.KeyVault(VaultName=myvault;SecretName=MySecret)
```

Pulls secret at runtime via managed identity. No secrets in App Settings, ARM templates, or CI/CD.

---

## 3. Microsoft Defender for Cloud

### Workload Protection Plans

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Microsoft Defender for Cloud': https://prices.azure.com/api/retail/prices

| Plan | Cost (approx) | What It Protects |
|------|---------------|-----------------|
| **Free tier** | $0 | Security recommendations, Secure Score, asset inventory |
| **Defender for Servers P1** | ~$4.91/server/mo | MDE integration, FIM |
| **Defender for Servers P2** | ~$14.60/server/mo | P1 + vulnerability assessment, JIT access, 500 MB/day logs |
| **Defender for Containers** | ~$6.87/vCore/mo | AKS/EKS/GKE runtime, image scanning, admission control |
| **Defender for Storage** | ~$10/storage acct/mo; malware scanning +$0.15/GB | Malware scanning, anomaly detection |
| **Defender for SQL** | ~$14.70/instance/mo | SQL injection, vulnerability assessment |
| **Defender for Key Vault** | ~$0.25/vault/mo | Unusual access patterns |
| **Defender CSPM** | ~$5.11/server/mo (also billed on storage accounts, databases, serverless and container resources) | Attack path analysis, cloud security graph |

**Always enable free tier.** Servers P1 ($5/mo) is cost-effective for MDE integration. Enable selectively by risk profile: Servers and SQL first, then containers, then storage.

Defender for Storage with malware scanning can be expensive for high-volume blob -- enable only on accounts receiving external uploads.

### Just-In-Time (JIT) VM Access (P2)

- Locks SSH (22) and RDP (3389) via NSG rules.
- Users request temporary access (1-24 hours) to their IP.
- **Alternative:** Azure Bastion for browser-based access without public IPs.

### Azure Bastion

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Bastion': https://prices.azure.com/api/retail/prices

| SKU | Cost/mo | Features |
|-----|---------|----------|
| Developer | Free | One VM connection at a time, no VNet peering; not for production |
| Basic | ~$139 | 2 instances (about 40 RDP / 80 SSH sessions) |
| Standard | ~$212 | Native client, shareable links, scales to 50 instances |
| Premium | ~$329 | Session recording, private-only |

Developer for small dev/test. Basic for most production. Standard for native client needs.

---

## 4. Azure Policy and Governance

### Policy Effects

| Effect | Behavior | Use Case |
|--------|----------|----------|
| Audit | Log non-compliance | Discovery phase |
| Deny | Block creation/modification | Enforce standards |
| DeployIfNotExists | Auto-remediate | Ensure diagnostics, NSGs exist |
| Modify | Change tags/properties at deploy | Tag enforcement |

### Essential Policies

1. Require tag and value on resource groups (cost allocation).
2. Allowed locations (data sovereignty).
3. Allowed VM size SKUs (prevent expensive N/M-series).
4. Storage accounts disable public access.
5. SQL servers use private endpoints.
6. Key Vault purge protection enabled.
7. AKS no container privilege escalation.

### Policy Initiatives

- **Microsoft cloud security benchmark (MCSB):** ~200 policies. Assign to all subscriptions as baseline.
- **CIS Azure Foundations, NIST 800-53, PCI-DSS, HIPAA:** Regulatory frameworks.
- Policy evaluation is free. Remediation may create billable resources.

### Management Groups

```
Root Management Group
├── Platform (Identity, Management, Connectivity)
├── Landing Zones
│   ├── Production (Prod-App1, Prod-App2)
│   └── Non-Production (Dev, Staging)
├── Sandbox (Experimentation)
└── Decommissioned
```

Policies and RBAC cascade to child subscriptions. Use Azure Landing Zones (ALZ) Terraform/Bicep modules for greenfield.

---

## 5. RBAC

### Critical Built-In Roles

| Role | What It Grants |
|------|---------------|
| Owner | Full control + RBAC assignment. Minimize. |
| Contributor | Full control, no RBAC delegation. |
| Reader | Read-only (not secrets/keys). |
| User Access Administrator | RBAC management only. |

**Prefer resource-specific roles:** `Storage Blob Data Reader`, `Key Vault Secrets User`, `AcrPull`, `SQL DB Contributor`.

### RBAC Best Practices

1. **Assign to groups, not individuals.** Reduces sprawl.
2. **Use PIM (P2) for privileged roles.** Just-in-time for Owner, Global Admin.
3. **Scope narrowly.** Resource group scope, not subscription-wide Contributor.
4. **Audit regularly.** Access Reviews (P2) or periodic manual review.

---

## 6. Network Security Hardening

### Zero Trust on Azure

1. **Identity:** Entra ID -- every request authenticated/authorized.
2. **Micro-segmentation:** NSGs + ASGs -- default-deny between subnets.
3. **Private connectivity:** Private Endpoints for all PaaS.
4. **Encryption:** TLS 1.2+ everywhere.
5. **Inspection:** Azure Firewall Premium for TLS inspection, IDPS.
6. **Monitoring:** Defender for Cloud + Sentinel for threat detection.

### Microsoft Sentinel (SIEM/SOAR)

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Sentinel': https://prices.azure.com/api/retail/prices

- Use it in the Microsoft Defender portal: Azure portal support ends after 2027-03-31.
- Pay-as-you-go: $4.30/GB. 100 GB/day commitment: $296/day, ~$2.96/GB (31% savings). 50 GB/day commitment: ~$161/day.
- **Free sources:** Azure Activity Logs, Office 365 audit logs, Defender alerts.
- **Cost optimization:** Filter noise before ingestion. Basic Logs ($1.00/GB) or the data lake tier ($0.05/GB ingestion) for verbose logs. Move to long-term retention after 90 days.
- Adopt when you have a dedicated security operations team. Defender alerts + Log Analytics may suffice for smaller teams.
