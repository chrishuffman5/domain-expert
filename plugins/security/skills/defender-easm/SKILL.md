---
name: defender-easm
description: "Expert agent for Microsoft Defender EASM. Covers external attack surface discovery, inventory management, Azure integration, risk prioritization, data export, and dashboard configuration. WHEN: \"Defender EASM\", \"Microsoft EASM\", \"Defender External Attack Surface\", \"Azure EASM\", \"Microsoft attack surface management\"."
license: MIT
---

# Microsoft Defender EASM

This skill covers Microsoft Defender External Attack Surface Management (Defender EASM): external asset discovery, inventory management, risk prioritization, data export, and Azure-native workflows for internet-exposed assets.

**Current status (as of December 2026):** Defender EASM is an Azure resource, documented under `learn.microsoft.com/azure/external-attack-surface-management/`. Its overview page carries no retirement notice. The data plane API and the Python SDK (`azure-defender-easm` 1.0.0b1) are still preview releases; confirm the current API version in the REST reference before automating.

## How to Approach Tasks

1. **Classify** the request:
   - **Onboarding / setup** -- Resource creation, seed configuration, discovery
   - **Inventory management** -- Asset labeling, filtering, management states
   - **Risk analysis** -- Prioritizing exposures, CVE findings, SSL issues
   - **Data export / integration** -- Log Analytics, Azure Data Explorer, REST API
   - **Reporting / dashboards** -- Built-in dashboards, custom reports, API exports

2. **Apply Microsoft ecosystem context** -- Defender EASM's key advantage is deep Azure integration. Exporting EASM data to Log Analytics lets Sentinel and KQL users join external exposure with internal telemetry.

## Product Overview

**Microsoft Defender EASM:** Azure-native external attack surface management service.

**Key characteristics:**
- Azure resource (deployed in Azure subscription, specific region)
- Priced per billable asset, not per user
- Exports asset and insight data to Log Analytics or Azure Data Explorer
- Internet-wide scanning using Microsoft's global internet scan infrastructure
- 30-day free trial on the first Defender EASM resource

**When Defender EASM fits best:**
- Organizations already invested in the Microsoft security stack
- Azure-native preference (Azure portal, ARM deployment)

**Check before choosing:**
- Automation and SOAR flows go through the API or exported data, so budget for custom work

## Deployment

### Creating a Defender EASM Resource

**Azure Portal:**
1. Search "Defender EASM" in Azure Marketplace
2. Create resource:
   - Subscription, Resource Group
   - Region (choose region near your operations)
   - Name: `easm-companyname-prod`
3. Resource deploys in ~2 minutes

**Infrastructure as code:** deploy the ARM resource type `Microsoft.Easm/workspaces` with an ARM template, Bicep or the AzAPI provider. Register the `Microsoft.Easm` resource provider first:

```bash
az provider register --namespace Microsoft.Easm
```

### Adding Discovery Seeds

After creating the workspace, add discovery seeds:

**Via Azure Portal:**
1. Open Defender EASM workspace
2. Discovery > Discovery Groups > Create Discovery Group
3. Add seeds:
   - **Domains:** company.com, company.net
   - **IP Blocks:** 198.51.100.0/24
   - **ASN:** AS12345
   - **Hosts:** specific hostnames
   - **Email contacts:** security@company.com (finds certs with this email)
   - **WHOIS organizations:** legal entity names

4. Set the discovery frequency
5. Run discovery

**Via the data plane (Python SDK, preview):**
```python
from azure.defender.easm import EasmClient
from azure.identity import DefaultAzureCredential

client = EasmClient(
    f"{region}.easm.defender.microsoft.com",
    resource_group, subscription_id, workspace_name,
    credential=DefaultAzureCredential(),
)
client.discovery_groups.put("main", {
    "seeds": [
        {"kind": "domain", "name": "company.com"},
        {"kind": "ipBlock", "name": "198.51.100.0/24"},
    ]
})
client.discovery_groups.run("main")
```

## Asset Inventory Management

### Asset States

Every discovered asset has a state:

| Portal state | API value | Meaning |
|---|---|---|
| **Approved Inventory** | `confirmed` | Part of your owned attack surface; you are directly responsible |
| **Dependency** | `associatedThirdparty` | Third-party infrastructure that directly supports your owned assets |
| **Monitor Only** | `associatedPartner` | Relevant but not controlled and not a technical dependency (franchisees, related companies) |
| **Candidate** | `candidate` | Related to your seeds but not strongly enough; review manually |
| **Requires Investigation** | `candidateInvestigate` | Needs manual validation, based on connection confidence scores |
| Dismissed | `dismissed` | Removed from scope |

The API may list further values; read the REST reference. The mapping of the two third-party values to portal names is inferred from the names, so verify it before a bulk update.

**Workflow:** review Candidate and Requires Investigation assets, then approve or dismiss them.

### Asset Labels

Apply custom labels for organization and filtering:

- **Business unit:** `finance`, `engineering`, `marketing`
- **Environment:** `production`, `staging`, `development`
- **Risk tier:** `tier-1`, `tier-2`
- **Compliance scope:** `pci-scope`, `hipaa`
- **Geography:** `us`, `eu`, `apac`

```python
# Updates apply to every asset matching the filter and run as a task
task = client.assets.update(
    {"labels": {"production": True}},
    filter="kind = domain AND name = company.com",
)
print(client.tasks.get(task["id"])["state"])
```

## Risk Analysis

### Defender EASM Attack Surface Summary Dashboard

Built-in dashboard showing:
- **Exposed services by category:** Web, email, VPN, developer portals, remote access
- **SSL/TLS issues:** Expired, expiring in < 30 days, weak cipher suites, self-signed
- **Open vulnerabilities:** CVEs on detected software versions
- **Observations:** Policy violations (open RDP, exposed admin panels)

### Insight Cards

Insight Cards are pre-built risk findings across categories:

**Observation categories:**
- RDP accessible on internet
- SSH accessible on internet (open to all IPs)
- FTP services exposed
- Databases exposed (MySQL, MSSQL, MongoDB, Postgres, Redis)
- Kubernetes API publicly accessible
- Expired SSL certificates
- CVEs on web server versions
- Outdated software frameworks (PHPMyAdmin, old Tomcat, etc.)
- Admin interfaces accessible (phpAdmin, Jenkins, GitLab without auth)

### CVE Integration

Defender EASM maps detected software versions to CVEs:
- Shows CVE IDs, CVSS scores, and affected technology
- Filtered by: severity (Critical/High/Medium/Low), CISA KEV status
- Example: "Apache 2.4.49 detected on ip.x.x.x -- CVE-2021-41773 (CVSS 9.8, KEV)"

## Azure Integration

### Data Connections (Log Analytics, Azure Data Explorer)

On the Defender EASM resource: **Manage > Data Connections > Add connection**.

- Destinations: Log Analytics workspace or Azure Data Explorer
- Content: asset data, attack surface insights, or both
- Frequency: daily, weekly or monthly
- Only **Approved Inventory** assets are exported
- Data starts to appear about 30 minutes after the connection is created
- The Log Analytics connector moved off the HTTP Data Collector API (deprecated 14 September 2026) to the Logs Ingestion API, which needs extra permissions; recheck connectors created before then

Run `search *` scoped to the last day, or list the workspace tables, to get the actual table and column names before writing Sentinel analytics rules. Never assume a schema.

### Logic Apps / Power Automate

Automate EASM workflows with Azure Logic Apps: trigger on a schedule, query the exported tables in Log Analytics (or call the data plane API), and open a ticket for each new high-severity insight.

## API Reference

**Authentication:** Microsoft Entra ID token, scope `https://easm.defender.microsoft.com/.default`

**Base URL:** `https://{region}.easm.defender.microsoft.com/subscriptions/{subscriptionId}/resourceGroups/{rg}/workspaces/{workspace}`

**Key endpoints:**
```
GET    /assets                            # List assets (filter query parameter)
POST   /assets                            # Update state/labels of assets matching a filter
GET    /assets/{assetId}                  # Asset details
GET    /discoGroups                       # Discovery groups
PUT    /discoGroups/{groupName}           # Create or replace a discovery group
POST   /discoGroups/{groupName}:run       # Run discovery
GET    /discoGroups/{groupName}/runs      # Run history
POST   /reports/assets:getSummary         # Summary counts
POST   /reports/assets:getSnapshot        # Snapshot report
POST   /reports/assets:getBillable        # Billable asset counts
GET    /savedFilters                      # Saved filters
GET    /tasks/{taskId}                    # Status of bulk updates
```

**Python example:**
```python
from azure.defender.easm import EasmClient
from azure.identity import DefaultAzureCredential

client = EasmClient(
    f"{region}.easm.defender.microsoft.com",
    resource_group, subscription_id, workspace_name,
    credential=DefaultAzureCredential(),
)
for asset in client.assets.list(filter="state = confirmed"):
    print(f"{asset['kind']}: {asset['name']} - State: {asset['state']}")
```

## Pricing

Billing counts only assets in the **Approved Inventory** state:

- Approved host:IP combinations (duplicate host assets are not counted)
- Approved domains
- Approved IP addresses

All other states are free. The first resource gets a 30-day free trial. Take current rates from the Azure pricing page or calculator; do not quote a price from memory.

**Cost control:**
- Review and dismiss assets that are not yours
- Move decommissioned assets out of Approved Inventory
- Set budget alerts in Microsoft Cost Management

## Official Vendor Sources
Cite and fetch only these domains for Microsoft Defender EASM; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `microsoft.com/security/blog`, `github.com/Azure`
- Key pages: https://learn.microsoft.com/en-us/azure/external-attack-surface-management/overview , https://learn.microsoft.com/en-us/azure/external-attack-surface-management/understanding-asset-details , https://learn.microsoft.com/en-us/azure/external-attack-surface-management/ssl-certificate-asset-filters , https://learn.microsoft.com/en-us/azure/external-attack-surface-management/understanding-inventory-assets , https://learn.microsoft.com/en-us/azure/external-attack-surface-management/understanding-billable-assets , https://learn.microsoft.com/en-us/azure/external-attack-surface-management/data-connections , https://github.com/Azure/azure-sdk-for-python/tree/main/sdk/easm/azure-defender-easm

## Post-Quantum Cryptography (PQC)

As of 2026-12-05, no Defender EASM insight, data field or query for post-quantum key exchange was found in Microsoft documentation; asset details and SSL certificate filters cover certificate key algorithm, key size and signature algorithm only (fetched 2026-12-05). Microsoft's Quantum Safe Program covers Windows (CNG ML-KEM/ML-DSA, SChannel hybrid groups off by default) and Azure Front Door (hybrid ML-KEM on the client leg), not EASM.

- Always use EASM's SSL certificate inventory (`Cert Key Algorithm`, `Cert Key Size`, `Cert Signature Algorithm` filters) as the baseline for which external hosts still depend on RSA/ECDSA. EASM does not document negotiated TLS versions or cipher suites; scan those separately.
- Always verify key exchange directly against your own hosts (`openssl s_client -groups X25519MLKEM768`); EASM findings do not show the negotiated group.
- Always fix Azure-fronted endpoints at Azure Front Door first, which already offers hybrid ML-KEM; Application Gateway has no documented PQC support.
- See the `pki` and `overview` skills for migration order.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
