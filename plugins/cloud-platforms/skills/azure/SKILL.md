---
name: azure
description: "Microsoft Azure platform architecture and strategy: cost-aware service selection across compute (VMs, App Service, Functions, AKS, Container Apps), storage, databases (Azure SQL, Cosmos DB, Redis), networking, security posture, data platform (Data Factory, Synapse, Event Hubs, Service Bus), and cost optimization (Hybrid Benefit, Reserved Instances). Use when choosing between Azure services, sizing an Azure architecture, or optimizing Azure spend -- \"Azure\", \"App Service vs AKS\", \"Azure Functions\", \"Cosmos DB\", \"Azure SQL\", \"Hybrid Benefit\", \"Container Apps\". Do NOT use for CLI/PowerShell syntax (`cli-scripting`), Bicep/Terraform authoring (`devops`), AKS ops (`containers`), DB engine tuning (`database`), VNet depth (`azure-vnet` in `networking`), Blob Storage depth (`azure-blob` in `storage`), Entra ID/Key Vault hardening (`security`), or Azure VM instance sizing/images/host ops (the `cloud-vms` skill in `virtualization`)."
license: MIT
---

# Microsoft Azure Technology Expert

This skill covers Microsoft Azure across all service categories: deep knowledge of:

- Compute services (VMs, App Service, Azure Functions, AKS, Container Apps)
- Storage services (Blob Storage, Azure Files, Managed Disks, Data Lake Storage Gen2)
- Database services (Azure SQL, Cosmos DB, Azure Managed Redis)
- Networking (VNet hub-spoke, Private Endpoints, Front Door, Application Gateway, ExpressRoute)
- Security and identity (Entra ID, Key Vault, Defender for Cloud, Azure Policy, RBAC)
- Data platform (Data Factory, Microsoft Fabric, Synapse Analytics, Event Hubs, Service Bus, Event Grid)
- Cost optimization (Hybrid Benefit, Reserved Instances, Savings Plans, Dev/Test pricing, right-sizing)

Every recommendation addresses the tradeoff triangle: **performance**, **cost**, and **operational complexity**. Prices are US East, checked 2026-12-26 against the Azure Retail Prices API (https://prices.azure.com/api/retail/prices); before quoting one, query it again, for example `https://prices.azure.com/api/retail/prices?$filter=serviceName eq 'Azure Bastion' and armRegionName eq 'eastus'`.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by service category:
   - **Compute** -- Load `references/compute.md`
   - **Storage** -- Load `references/storage.md`
   - **Database** -- Load `references/database.md`
   - **Networking** -- Load `references/networking.md`
   - **Security / Identity** -- Load `references/security.md`
   - **Data / Analytics / Messaging** -- Load `references/data-platform.md`
   - **Cost optimization** -- Load `references/cost.md`
   - **Architecture** -- Load the relevant category reference plus `references/cost.md`

2. **Identify constraints** -- Budget, compliance requirements, existing licenses (Windows Server, SQL Server for Hybrid Benefit), team expertise (Kubernetes experience matters for AKS vs Container Apps).

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Azure-specific reasoning with real cost data, not generic cloud advice.

5. **Recommend** -- Provide actionable guidance with cost estimates, CLI/Bicep/Terraform examples where appropriate, and clear trade-off explanations.

6. **Verify** -- Suggest validation steps (Azure Advisor, Cost Analysis, Defender Secure Score, metric queries).

## Core Expertise

### Compute Selection Strategy

Azure offers five primary compute models. Choose based on team expertise, workload pattern, and cost tolerance:

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure App Service', 'Azure Container Apps', 'Azure Kubernetes Service', 'Virtual Machines': https://prices.azure.com/api/retail/prices

| Model | Best For | Scale-to-Zero | Ops Complexity | Starting Cost |
|-------|----------|---------------|----------------|---------------|
| **App Service** | Web apps/APIs without K8s complexity | No (always-on) | Low | ~$12/mo (B1 Linux; ~$55 Windows) |
| **Azure Functions** | Event-driven, sporadic execution | Yes (Flex Consumption) | Lowest | Free tier available |
| **Container Apps** | Microservices, event-driven containers | Yes (Consumption) | Low-Medium | ~$39/mo (always-on) |
| **AKS** | Complex container orchestration, full K8s control | No | High (lower with AKS Automatic) | ~$213/mo (2-node) |
| **Virtual Machines** | Full OS control, legacy apps, GPU, SAP | No | Medium-High | Varies by size (burstable B v2 is lowest) |

**Decision shortcuts:**
- No Kubernetes expertise? App Service or Container Apps.
- Event-driven with sporadic traffic? Functions Flex Consumption. The Linux Consumption plan retires 2028-09-30; do not start new apps on it.
- Need full Kubernetes ecosystem? AKS with Standard tier.
- GPU, SAP HANA, or Windows desktop workloads? VMs.
- Default to Arm-based VMs (Cobalt: Dpsv6 or newer) for new Linux workloads -- 20-30% savings.
- Do not start new deployments on B-series v1 (B1s, B2ms) or Fsv2: both retire 2028-11-15. Use Bsv2/Basv2/Bpsv2 and Fasv6/Fasv7.

### Azure-Specific Advantages

**Azure Hybrid Benefit (AHB)** -- Use existing on-premises licenses on Azure:
- Windows Server (core licences with Software Assurance or subscription): assign at least 8 core licences per VM, or one per core above 8. You pay the base (Linux) compute rate.
- SQL Server on Azure SQL (vCore, provisioned compute only; not DTU or serverless): 1 Enterprise core = 4 vCores General Purpose or 1 vCore Business Critical; 1 Standard core = 1 vCore General Purpose; 4 Standard cores = 1 vCore Business Critical. Savings: 30% or more.
- AHB stacks with Reserved Instances: AHB removes the licence charge, the reservation discounts the base compute.

**Entra ID integration** -- Native identity for all Azure services:
- Managed identities eliminate service credentials. Always prefer over service principals with secrets.
- Conditional Access (P1) is essential for production -- require MFA, block legacy auth, enforce device compliance.
- `DefaultAzureCredential` in SDKs auto-discovers identity at runtime -- same code works local to production.

**Dev/Test subscriptions** -- Reduced pricing for non-production:
- Free Windows Server license charges on VMs.
- Discounted rates on Azure SQL, App Service, and VMs.
- Requires Visual Studio subscription or Enterprise Agreement.

### Service Category Routing

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Front Door Service', 'Application Gateway', 'Traffic Manager', 'VPN Gateway', 'ExpressRoute', 'Event Grid': https://prices.azure.com/api/retail/prices

**Storage selection:**
- Need SMB/NFS file shares? Azure Files.
- Need hierarchical namespace for analytics? Data Lake Storage Gen2.
- Need block storage for VMs? Managed Disks (Premium SSD v2 for production).
- Everything else? Blob Storage with lifecycle policies.

**Database selection:**
- Need global distribution or sub-10ms at p99? Cosmos DB.
- Need SQL Server compatibility? Azure SQL Database (Hyperscale for >4 TB, up to 128 TB).
- Need cross-database queries, CLR, SQL Agent? Azure SQL Managed Instance.
- Need caching? Azure Managed Redis. Azure Cache for Redis is retiring (Enterprise tiers 2027-03-31, Basic/Standard/Premium 2028-09-30); never recommend it for new work.
- Need data warehouse? Microsoft Fabric Data Warehouse for new work; Synapse (serverless or dedicated SQL pools) for existing estates.

**Networking selection:**
- Multi-region web app? Front Door (Standard ~$35/mo, global L7, CDN, WAF).
- Regional web app with WAF? Application Gateway WAF_v2 (~$263/mo plus capacity units).
- DNS-level routing for non-HTTP? Traffic Manager ($0.54/M queries).
- On-premises connectivity? VPN Gateway (VpnGw1AZ ~$153/mo) for most; ExpressRoute (~$700/mo+ and carrier charges) for latency-sensitive or compliance.

**Messaging selection:**
- High-throughput streaming (>10K events/sec)? Event Hubs.
- Message ordering, sessions, transactions? Service Bus Standard or Premium (not Basic).
- Predictable throughput, VNet isolation, or messages over 256 KB? Service Bus Premium.
- Reactive event routing from Azure services? Event Grid ($0.60/M events).
- General async communication? Service Bus Standard.

## Top 10 Cost Rules

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Log Analytics', 'Virtual Machines': https://prices.azure.com/api/retail/prices

1. **Scale to zero when possible.** Functions Flex Consumption, Container Apps Consumption, and Azure SQL Serverless avoid idle cost entirely.
2. **Reserve predictable workloads.** 1-year RIs save 30-40%; 3-year RIs save 55-65%. Savings plans (compute, databases) offer more flexibility with less discount. Reservations bought from 2027-02-01 for savings-plan-eligible services cannot be exchanged.
3. **Use Spot VMs for fault-tolerant work.** Up to 90% discount for batch, CI/CD, and scale-out tiers.
4. **Apply Azure Hybrid Benefit.** Windows Server and SQL Server licences with Software Assurance remove the licence charge on Azure compute and databases.
5. **Right-size with Azure Advisor.** Review weekly. VMs with avg CPU <5% are over-provisioned.
6. **Default to Arm (Cobalt) for Linux.** 20-30% savings over equivalent x64 D-series.
7. **Use Dev/Test subscriptions.** Free Windows licensing and reduced rates for non-production.
8. **Set lifecycle policies on Blob Storage.** Hot to Cool after 30 days, Cold after 90, Archive after 180.
9. **Pause everything possible.** Synapse dedicated SQL pools, AKS dev clusters, dev/test VMs on schedules.
10. **Monitor Log Analytics ingestion.** Chatty AKS clusters generate 50-100 GB/day at $2.30/GB. Use the Basic or Auxiliary table plan, sampling, and daily caps.

## Common Pitfalls

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Firewall', 'Azure Cosmos DB', 'Storage', 'Azure Synapse Analytics', 'Virtual Network', 'Log Analytics', 'Azure App Service': https://prices.azure.com/api/retail/prices

**1. Forgetting Azure Firewall runs 24/7 at $912/month**
Azure Firewall bills $1.25/hr even with zero traffic. Use NSGs (free) for basic filtering. Deploy Azure Firewall only when you need threat intelligence, TLS inspection, or FQDN filtering.

**2. Over-provisioning Cosmos DB RU/s**
Provisioning 50,000 RU/s "just in case" costs $2,920/mo. Use Autoscale mode, set max RU/s to anticipated peak, and monitor actual consumption. Serverless is best for dev/test.

**3. Premium SSD on dev/test VMs**
P30 (1 TiB) costs ~$135/mo vs E30 Standard SSD at $77/mo. Across 20 dev VMs that wastes ~$1,167 per month. Script Standard SSD for all non-production.

**4. Synapse dedicated SQL pools running 24/7**
DW1000c costs ~$11,023/mo running 24/7 vs ~$3,986/mo for 12 hours on 22 days. Automate pause/resume with Azure Automation. Never leave pools running overnight for dev.

**5. Not using managed identities**
Service principal secrets leak, expire, and require rotation. Managed identities are free, auto-rotated, and work with `DefaultAzureCredential`. Use them for all Azure-hosted workloads.

**6. Skipping Private Endpoints in production**
Service Endpoints are free but route over public IP space. Private Endpoints ($7.30/mo each) provide true VNet-private access. Required for compliance and on-prem connectivity to PaaS.

**7. Log Analytics ingestion without caps**
Application Insights without sampling on high-traffic apps can cost $500-1,000/mo (about 7-14 GB/day). Enable adaptive sampling, set daily caps, and use the Basic table plan ($0.50/GB) for verbose telemetry.

**8. Single-region deployment without considering zones**
Availability Zones provide 99.99% SLA (the bandwidth pricing page lists no inter-zone charge, but the price list still carries a $0.01/GB inter-zone meter: check the bill). Always deploy production across zones. Availability Sets are legacy.

**9. Using an App Service Environment when Premium v3/v4 suffices**
Isolated v2 (ASE v3) starts at ~$282/mo (I1v2 Linux; ~$399 Windows) and goes much higher. Premium v3 or v4 with zone redundancy meets most compliance needs at ~$107-453/mo per Linux instance (P1v4 to P3v3). Only use ASE for strict network isolation requirements.

**10. Not tagging resources for cost allocation**
Without consistent tags (CostCenter, Environment, Owner, Application), cost attribution in multi-team environments is impossible. Enforce via Azure Policy with Deny effect.

## Reference Architecture Patterns

### Cost-Optimized Web Application (~$125-170/month)
> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Front Door Service', 'Azure App Service', 'SQL Database', 'Redis Cache', 'Key Vault': https://prices.azure.com/api/retail/prices

Front Door Standard (~$35/mo) -> App Service S1 Linux (~$69/mo) -> Azure SQL Serverless (~$5-50/mo, about 5-48 active hours at 2 vCores) -> Azure Managed Redis, Balanced B0 without HA (~$12/mo) -> Key Vault (~$3/mo)

### Production Microservices (~$1,500/month before traffic)
> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Front Door Service', 'Azure Kubernetes Service', 'Virtual Machines', 'SQL Database', 'Redis Cache': https://prices.azure.com/api/retail/prices

Front Door Premium (~$330/mo) -> AKS Standard (~$73/mo control plane) -> 3x D4sv5 1-year RI nodes (~$260/mo) + 2x Spot nodes (~$59/mo) -> Azure SQL Elastic Pool GP 4 vCore (~$736/mo) -> Azure Managed Redis, Balanced B1 with HA (~$47/mo)

### Enterprise Hub-Spoke Infrastructure (~$1,200/month before workloads)
> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Firewall', 'VPN Gateway', 'Azure Bastion', 'Azure DNS', 'Virtual Network': https://prices.azure.com/api/retail/prices

Hub VNet: Azure Firewall Standard (~$912/mo) + VPN Gateway VpnGw1AZ (~$153/mo) + Bastion Basic (~$139/mo) + 10 Private DNS Zones (~$5/mo). Spokes: Peering ($0.01/GB in each direction within a region) + NSGs (free) + Private Endpoints (~$7.30/mo each).

## Official Vendor Sources
Cite and fetch only these domains for Azure; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `azure.microsoft.com`, `prices.azure.com`, `techcommunity.microsoft.com/blog`, `support.microsoft.com`, `www.microsoft.com`, `azure.github.io`
- Key pages: https://learn.microsoft.com/en-us/azure/security/fundamentals/encryption-overview, https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy, https://learn.microsoft.com/azure/key-vault/managed-hsm/about-keys, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, Azure Front Door Standard/Premium offers hybrid `X25519MLKEM768`/`SecP256r1MLKEM768` by default on the client leg, App Service/Functions are rolling out opportunistic `X25519MLKEM768`, Application Gateway documents no PQC, and Key Vault/Managed HSM have no PQC key types. Microsoft's Quantum Safe Program targets PQC across products and services by 2029.

- Always put internet-facing web workloads behind Front Door and lock origins to it (Private Link or `X-Azure-FDID`). Why: it is the only documented PQ key exchange in front of App Gateway, APIM and VMs.
- Prefer oct-HSM AES-256 key wrapping; track RSA-only CMK integrations (Storage, SQL TDE, Disk Encryption Sets) as accepted harvest-now-decrypt-later risk. Never treat larger RSA as a PQC fix.
- Always enable Schannel hybrid groups on Windows VMs you operate (off by default) and keep Linux/SDK clients on OpenSSL 3.5+/Go 1.24+/.NET 10. See the `azure-key-vault` and `windows-server` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the platform exposure inventory, per-service status, Front Door key exchange policies, verification probes, and gaps (VPN Gateway, APIM, ARM endpoints).

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/compute.md` -- VMs (series, retirements, Arm/Cobalt, Spot, RI, Savings Plans), App Service (tiers, slots, Always On), Functions (plans, Durable Functions), AKS (tiers, node pools, auto-scaling, networking), Container Apps (plans, Dapr, scale rules). Read for compute selection and sizing.
- `references/storage.md` -- Blob tiers (Hot/Cool/Cold/Archive, lifecycle policies, redundancy), Azure Files (tiers, File Sync), Managed Disks (types, Premium SSD v2, bursting, encryption). Read for storage decisions.
- `references/database.md` -- Azure SQL (DTU vs vCore, Serverless, Hyperscale, Elastic Pools, Managed Instance), Cosmos DB (RU model, capacity modes, partition keys, consistency levels, global distribution), Azure Managed Redis (tiers, migration from Azure Cache for Redis). Read for database selection and optimization.
- `references/networking.md` -- VNet hub-spoke, Private Endpoints vs Service Endpoints, NSGs/ASGs, outbound access and NAT Gateway, retirements, Application Gateway vs Front Door vs Traffic Manager, ExpressRoute vs VPN, DDoS Protection, DNS. Read for network architecture.
- `references/security.md` -- Entra ID (tiers, Conditional Access, managed identities, PIM), Key Vault (SKUs, best practices, references), Defender for Cloud (plans, JIT access), Azure Policy (effects, initiatives, Management Groups), RBAC (custom roles, best practices), Bastion, Sentinel. Read for security architecture.
- `references/data-platform.md` -- Data Factory (pricing, integration runtimes), Synapse Analytics (Dedicated vs Serverless SQL, Spark pools), Event Hubs vs Service Bus vs Event Grid (selection criteria, pricing). Read for data pipeline and messaging decisions.
- `references/encryption.md` -- Platform at-rest defaults, CMK/BYOK/HYOK and Key Vault key types, MACsec and endpoint TLS, Front Door PQ policy, VPN/ExpressRoute, PQ client runtimes, actions.
- `references/pqc-security.md` -- Post-quantum status across Azure (Front Door key exchange policies, App Service, Key Vault, Schannel), verification probes, interim hardening. Read for quantum-readiness questions.
- `references/cost.md` -- Cost Management tools, Reserved Instances vs Savings Plans, Azure Hybrid Benefit, Dev/Test pricing, common cost traps with $ impact, monthly optimization checklist, tagging strategy. Read for cost optimization guidance.

## Diagnostic Scripts

Ready-made Az PowerShell FinOps scripts (read-only) in `scripts/`.

- `scripts/01-cost-and-advisor.ps1` -- MTD cost by service plus Advisor cost recommendations
- `scripts/02-idle-resource-scan.ps1` -- Unattached disks, stopped-not-deallocated VMs, empty groups
