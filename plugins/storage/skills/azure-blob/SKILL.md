---
name: azure-blob
description: "Azure Blob Storage service administration and design: storage accounts, access tiers (Hot/Cool/Cold/Archive), ADLS Gen2, lifecycle management, object replication, immutability (WORM), private endpoints, NFS 3.0, SFTP, and Microsoft Defender for Storage. Use for \"Azure Blob\", \"Blob Storage\", \"storage account\", \"access tier\", \"ADLS Gen2\", \"Data Lake Storage\", \"hierarchical namespace\", \"Azure archive\", \"blob lifecycle\", \"object replication\", \"immutability\", \"WORM Azure\", \"private endpoint storage\", \"NFS Azure\", \"SFTP Azure\", \"BlobFuse\", \"Smart Tier\". Do NOT use for general Azure subscription/VNet/multi-service architecture — that's the `cloud-platforms` plugin."
license: MIT
---

# Azure Blob Storage

This skill covers Azure Blob Storage, including:

- Storage account types (GPv2, Premium block blob, Premium page blob) and redundancy options (LRS through RA-GZRS)
- Blob types (block, append, page) and access tiers (Hot, Cool, Cold, Archive)
- Azure Data Lake Storage Gen2 (hierarchical namespace, POSIX ACLs, DFS endpoint)
- Lifecycle management policies with last access time tracking
- Smart tier (automatic Hot/Cool/Cold) and Turbo tier (preview)
- Object replication (cross-region, cross-subscription, priority replication)
- Immutability policies (WORM): time-based retention, legal hold, container vs version level
- Multi-protocol access: HTTPS/REST, NFS 3.0, SFTP, BlobFuse2
- Security: Microsoft Entra ID, SAS tokens, Block Public Access, CMK encryption, Defender for Storage
- Networking: private endpoints, VNet service endpoints, firewall rules, NSP
- Versioning, soft delete, point-in-time restore, change feed, blob index tags
- Cost management: reserved capacity, tier optimization, egress reduction
- Monitoring: Azure Monitor metrics, diagnostic logging, KQL queries, Storage Insights

For cross-platform storage comparisons, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for 403/404 errors, throttling, replication status, cost analysis, KQL queries, alerts
   - **Architecture / design** -- Load `references/architecture.md` for account types, blob types, tiers, redundancy, ADLS Gen2, lifecycle, replication, immutability, private endpoints
   - **Best practices** -- Load `references/best-practices.md` for account design, tier optimization, security hardening, networking, cost management, data lifecycle patterns

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Consider account type, redundancy needs, access patterns, compliance requirements, Microsoft ecosystem integration.

4. **Recommend** -- Provide actionable guidance with Azure CLI commands, PowerShell, ARM/Bicep, or portal steps.

## Core Concepts

### Resource Hierarchy

```
Azure Subscription
  -> Storage Account (namespace, billing, auth, network boundary)
    -> Container (logical grouping)
      -> Blob (individual object)
```

### Access Tiers

| Tier | Type | Availability | Min Retention | Retrieval |
|---|---|---|---|---|
| Hot | Online | 99.9% | None | ms |
| Cool | Online | 99% | 30 days | ms |
| Cold | Online | 99% | 90 days | ms |
| Archive | Offline | 99% | 180 days | Up to 15 hours |

Cost direction: storage cost decreases Hot -> Cool -> Cold -> Archive; access cost increases.

**Smart tier** (GA): set as the account default access tier. Moves block blobs Hot -> Cool after 30 days without access, Cold after 90, back to Hot on access; never Archive. Requires Standard GPv2 with ZRS, GZRS or RA-GZRS. No retrieval or early-deletion fees; monitoring fee for objects over 128 KiB; smaller objects stay Hot. Lifecycle rules do not tier these blobs.

**Turbo tier** (preview): SSD-backed performance tier inside a general-purpose account, by application.

### Redundancy

| Option | Copies | Scope | Secondary Reads |
|---|---|---|---|
| LRS | 3 | Single datacenter | No |
| ZRS | 3 | 3 availability zones | No |
| GRS | 6 | Primary + paired region | No |
| RA-GRS | 6 | Primary + paired region | Yes |
| GZRS | 6 | 3 zones + paired region | No |
| RA-GZRS | 6 | 3 zones + paired region | Yes |

### ADLS Gen2

Enabled by hierarchical namespace (HNS) on GPv2 or Premium block blob account. Atomic directory operations, POSIX ACLs, DFS endpoint. Required for NFS 3.0 and SFTP.

### Key Security Defaults

- Microsoft Entra ID preferred over Shared Key
- Block Public Access at account level
- SSE with Microsoft-managed keys (default); CMK for compliance
- Minimum TLS 1.2 (Microsoft announced the end of TLS 1.0/1.1 for 2026-02-03)
- Soft delete for blobs and containers

## Retirements (as of 2026-12)

- **GPv1 and legacy BlobStorage accounts:** retired 2026-10-13. Remaining accounts are auto-upgraded to GPv2 (waves into 2027), which can raise transaction costs. Upgrade yourself and set the default tier.
- **AzureDnsZone endpoints (preview):** retiring 2027-03; use standard endpoints.
- **ADLS Gen1** and **classic Storage Analytics metrics** (2024-01-09): retired. Use ADLS Gen2 and Azure Monitor metrics.

## Official Vendor Sources
Cite and fetch only these domains for Azure Blob Storage; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `github.com/Azure`
- Key pages: https://learn.microsoft.com/en-us/azure/storage/common/storage-service-encryption, https://learn.microsoft.com/en-us/azure/storage/common/customer-managed-keys-overview, https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-minimum-version, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, Azure Storage supports TLS 1.3, but its documentation makes no PQC statement and TLS 1.3 cannot be set as the minimum. Current AzCopy (Go 1.25) offers hybrid ML-KEM. Windows SChannel hybrid groups exist but are off by default, and Key Vault has no PQC key types, so CMK wrapping stays RSA. At-rest AES-256 is already quantum-resistant.

- Always test `<acct>.blob.core.windows.net` with `openssl s_client -groups X25519MLKEM768` before you claim PQ protection. Assume classical until proven otherwise.
- Never use customer-provided keys (CPK) for long-lived data. The key travels in a request header that only TLS protects. Use CMK or encryption scopes.
- Front public/static blob content with Azure Front Door Standard/Premium, which offers hybrid ML-KEM on the client leg.
- For data that must stay confidential for 10+ years, encrypt it client-side with AES-256 before upload.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, client-side TLS library status (SChannel, OpenSSL, Go/AzCopy), and verification steps.

## Reference Files

- `references/architecture.md` -- Account types, blob types, access tiers, redundancy, ADLS Gen2, NFS/SFTP, lifecycle, object replication, immutability, private endpoints, scalability
- `references/best-practices.md` -- Account design, tier optimization, security hardening, networking, cost management, data lifecycle patterns, operational practices
- `references/diagnostics.md` -- Azure Monitor metrics, diagnostic logging, KQL queries, connectivity issues, throttling, replication status, cost analysis, alerts, Defender for Storage
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status summary, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening
