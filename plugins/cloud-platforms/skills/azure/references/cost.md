# Azure Cost Optimization Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. Cost Management Tools

### Cost Analysis
Break down costs by resource group, tag, service, or region. Daily/monthly granularity, up to 13 months history. Export to CSV or Power BI.

### Budgets
Set spending thresholds with alerts at 50%, 75%, 90%, 100%. Action groups trigger emails, SMS, webhooks, Functions, Logic Apps. **Budgets do not enforce limits** -- they only alert.

### Azure Advisor
Automated recommendations:
- Right-sizing underutilized VMs (avg CPU <5%).
- Reserved Instance purchase recommendations.
- Idle resource identification (unattached disks, unused public IPs, empty App Service plans).
- Savings estimates with each recommendation.

---

## 2. Reserved Instances and Savings Plans

> Refund limit and exchange policy as of 2026-12-25: https://learn.microsoft.com/en-us/azure/cost-management-billing/reservations/exchange-and-refund-azure-reservations

| Mechanism | Commitment | Discount | Flexibility |
|---|---|---|---|
| Reserved Instances (RI) | 1 or 3 years | 20-72% | Specific VM size + region, can exchange |
| Savings Plans | 1 or 3 years | 15-65% | $/hr across VM sizes, regions, services |
| Spot VMs | None | Up to 90% | Eviction with 30s notice |

**RIs** for known exact VM size and region. Deepest discounts.
**Savings Plans** for dynamic environments. Commit $/hr. The compute plan covers VMs, Dedicated Host, App Service, Container Apps, Container Instances and Functions Premium; the databases plan covers Azure SQL, PostgreSQL, MySQL, Cosmos DB and Azure DocumentDB. Savings plans cannot be canceled or refunded.

**Exchange policy change:** reservations bought from 2027-02-01 for savings-plan-eligible services cannot be exchanged (earlier purchases keep one final exchange). Refunds are capped at USD 50,000 per rolling 12 months.
**Spot** for batch, CI/CD, fault-tolerant workloads.

---

## 3. Azure Hybrid Benefit (AHB)

Use existing on-premises licenses on Azure:

- **Windows Server:** core licences with Software Assurance or subscription. Minimum 8 per VM, or one per core above 8. You pay the base (Linux) rate. Standard edition: use on-premises or Azure, not both (up to 180 days of overlap for migration). Datacenter: dual use on VMs; unlimited VMs on a dedicated host when all its physical cores are licensed.
- **SQL Server Enterprise:** 1 core = 4 vCores Azure SQL General Purpose or 1 vCore Business Critical.
- **SQL Server Standard:** 1 core = 1 vCore General Purpose; 4 cores = 1 vCore Business Critical.
- **SQL scope:** vCore provisioned compute only (not DTU or serverless). Savings: 30% or more.
- **Linux:** SUSE and Red Hat subscriptions portable to Azure.

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Virtual Machines': https://prices.azure.com/api/retail/prices

**AHB stacks with RIs.** AHB removes the Windows licence charge and the RI discounts base compute. Example: D4sv5 base compute $140/mo PAYG -> ~$87/mo with a 1-year RI or ~$55/mo with a 3-year RI (a Windows VM without AHB also pays the licence charge).

---

## 4. Dev/Test Pricing

Azure Dev/Test subscriptions provide:
- No Windows Server license charges (free Windows VMs).
- Reduced rates on Azure SQL, App Service, VMs.
- No production SLA.
- Requires Visual Studio subscription or Enterprise Agreement.

---

## 5. Common Cost Traps

### Infrastructure

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage', 'Azure Firewall', 'Virtual Network', 'Azure App Service': https://prices.azure.com/api/retail/prices

**Premium SSD on dev/test VMs:**
P30 (1 TiB) = ~$135/mo vs E30 Standard SSD = $77/mo per disk. Across 20 dev VMs = ~$1,167 per month wasted.
Fix: Script Standard SSD for all non-production.

**Forgotten Azure Firewall:**
$1.25/hr = $912/month even with zero traffic.
Fix: Use NSGs (free) for basic filtering. Firewall only for advanced features.

**App Service plans not scaled down:**
P3v3 (8 vCPUs) running where P1v3 (2 vCPUs) suffices costs about four times as much.
Fix: Monitor CPU/memory after deployment.

**Unattached Managed Disks:**
Persist and bill after VM deletion. Forgotten P50 (4 TiB) = $496/mo.
Fix: Azure Advisor flags these. Automate cleanup.

**Unused Public IPs:**
$3.65/mo each (static). Small per-IP but accumulates.

### Database

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Cosmos DB', 'SQL Database', 'Azure Synapse Analytics': https://prices.azure.com/api/retail/prices

**Cosmos DB over-provisioned RU/s:**
50,000 RU/s "just in case" = $2,920/mo. Actual peak 5,000 = $2,628/mo wasted.
Fix: Use Autoscale. Monitor actual consumption.

**Azure SQL always-on for dev:**
GP 4-vCore 24/7 = $736/mo. Serverless with auto-pause (30% active) = ~$230-460/mo depending on vCores used (2-4).
Fix: Serverless for all non-production.

**Synapse dedicated SQL pools not paused:**
DW1000c 24/7 = ~$11,023/mo. 12 hours on 22 days = ~$3,986/mo. Savings: ~$7,037/mo.
Fix: Automate pause/resume with Azure Automation.

### Monitoring and Networking

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Log Analytics', 'Virtual Machines', 'Virtual Network', 'Bandwidth': https://prices.azure.com/api/retail/prices

**Log Analytics ingestion:**
$2.30/GB after the first 5 GB per month free. Chatty AKS: 50-100 GB/day = ~$3,450-6,900/mo.
Fix: Send only necessary logs. Move verbose tables to the Basic ($0.50/GB, per-query charge) or Auxiliary plan ($0.05/GB, no alerts). Set daily caps.

**Application Insights over-sampling:**
High-traffic app without sampling: $500-1,000/mo (about 7-14 GB/day).
Fix: Enable adaptive sampling. Set daily cap.

**AKS dev clusters running 24/7:**
3-node D4sv5 = $420/mo plus the control plane tier.
Fix: AKS cluster start/stop. Scale node pools to 0 after hours.

**Private Endpoints accumulating:**
$7.30/mo each. 20 endpoints = $146/mo.
Fix: Audit quarterly. Remove for decommissioned services.

**Cross-region bandwidth:**
10 TB/mo between US regions = ~$205 ($0.02/GB within North America).
Fix: Co-locate dependent services. Use CDN. Cache aggressively.

---

## 6. Monthly Optimization Checklist

1. **Azure Advisor:** Review and action all cost recommendations.
2. **Idle resources:** Unattached disks, unused public IPs, empty App Service plans, stopped-but-not-deallocated VMs.
3. **Reserved capacity:** Review Advisor RI recommendations. Start with 1-year.
4. **Right-sizing:** VM CPU/memory over 14 days. Downsize if avg CPU <20%, peak <50%.
5. **Dev/test subscriptions:** All non-production in Dev/Test subscriptions.
6. **Auto-pause:** Serverless databases, Spark pools, AKS dev clusters.
7. **Storage lifecycle:** Policies moving cold data to cheaper tiers.
8. **Log Analytics:** Review daily ingestion. Set caps. Basic or Auxiliary table plan for verbose logs.
9. **Tagging:** Enforce cost-center tags via Policy. Untagged = unattributable.
10. **Anomaly alerts:** Budget alerts at 75% and 100%. Enable anomaly detection.

---

## 7. Tagging Strategy

Enforce via Azure Policy (Deny effect):

| Tag | Purpose | Example |
|-----|---------|---------|
| CostCenter | Financial attribution | CC-12345 |
| Environment | Environment classification | Production, Development |
| Owner | Responsible team | team-platform@contoso.com |
| Application | Service name | order-service |
| DataClassification | Security classification | Confidential, Internal |

Without consistent tagging, cost attribution in multi-team environments is impossible. Enforce early.

---

## 8. Pricing Quick Reference

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage', 'SQL Database', 'Azure Cosmos DB', 'Redis Cache', 'Azure Data Factory v2', 'Azure Synapse Analytics', 'Event Hubs', 'Service Bus': https://prices.azure.com/api/retail/prices

| Service | Dev/Test | Monthly | Production | Monthly |
|---------|----------|---------|------------|---------|
| Blob Storage | 100 GB LRS Hot | $2.08 | 10 TB ZRS Hot, before lifecycle | ~$266 |
| Azure Files | 100 GB Hot | $2.87 | 1 TiB Premium | $164 |
| Managed Disk | 256 GB Standard SSD | $19 | 512 GB Premium SSD v2 | ~$41 + IOPS/throughput above baseline |
| Azure SQL | GP Serverless 2 vCore | ~$16-52 (15-50 active hours) | Hyperscale 8 vCore 1-yr RI | ~$693 + storage |
| Cosmos DB | Serverless <500K RU/mo | under $1 + storage | Autoscale 10K max RU/s, 60% average | ~$525 |
| Azure Managed Redis | Balanced B0, no HA | ~$12 | Balanced B5, HA enabled | ~$228 |
| Data Factory | 3,000 activity runs + 20 DIU-hours | ~$8 | 30,000 runs + 100 DIU-hours + 30 h of 8-vCore data flow | ~$121 |
| Synapse | Serverless SQL 1 TB/mo | $5 | DW1000c 12hr/22 days | ~$3,986 |
| Event Hubs | Basic 1 TU | $11 | Standard 5 TU | $110 |
| Service Bus | Standard light | $10 | Premium 1 MU | ~$677 |

Excludes data transfer, support plans, and monitoring.
