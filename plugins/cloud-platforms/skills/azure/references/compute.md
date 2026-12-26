# Azure Compute Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. Virtual Machines

### VM Series Decision Matrix

| Series | Optimized For | vCPU:Memory | Typical Use Cases | Relative Cost |
|--------|--------------|-------------|-------------------|---------------|
| **B-series v2** (Bsv2, Basv2, Bpsv2; burstable) | Variable workloads | 1:1-4 GiB | Dev/test, low-traffic web, CI runners | Lowest |
| **D-series** (Dv5, Dsv5) | General purpose | 1:4 GiB | Production web/API, app servers, mid-tier DBs | Baseline |
| **E-series** (Ev5, Esv5) | Memory-optimized | 1:8 GiB | In-memory caches, SAP HANA, large DBs | ~20% above D |
| **F-series** (Fasv6, Fasv7) | Compute-optimized | 1:2 GiB | Batch processing, gaming, scientific modeling | ~10% below D per vCPU |
| **L-series** (Lsv3, Lsv4, Lasv4) | Storage-optimized | 1:8 GiB + NVMe | Large NoSQL, data warehousing, log analytics | Premium for local NVMe |
| **N-series** (NC, ND, NV) | GPU | Varies | ML training, inference, rendering, VDI | 2-10x D-series |
| **M-series** (Msv3, Mbsv3) | Extreme memory | Multi-TB RAM | SAP HANA production, very large in-memory DBs | Premium tier |

Newest general-purpose and memory-optimized generations are v7 (Dsv7, Dasv7, Dpsv7, Esv7, Easv7); v6 is also current and v5 is not retiring.

**Announced retirements (never start new deployments on these):**

| Series | Retires | Move to |
|--------|---------|---------|
| NCv3 | Retired 2025-09-30 | NCas T4 v3, NC A100 v4, NC H100 v5 |
| NVv3, NVv4 | Retired 2026-09-30 | NVads A10 v5, NVads V710 v5 |
| NP, HC, HBv2 | 2027-05-31 | Current N/H series |
| D, Ds, Dv2, Dsv2, Ls | 2028-05-01 | v6/v7 D-series, current L-series |
| B v1 (B1s, B2ms, B4ms), Fsv2, Av2, G, Gs, Lsv2 | 2028-11-15 | B v2, Fasv6/Fasv7, current D/L series |
| Dv3, Dsv3, Ev3, Esv3 | 2029-11-15 | v6/v7 D/E-series |

Check current status: https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/lifecycle/retirements-and-capacity-restrictions

### Arm-Based VMs (Cobalt)

Azure's Arm64 VMs based on Microsoft's custom Cobalt processors (Dpsv6 is Cobalt 100; Dpsv7 is newer):

- **20-30% cost savings** vs equivalent x64 D-series at comparable or better performance.
- Best for: Linux-native workloads, containerized apps, Java/Python/.NET 8+ services, web servers.
- Constraints: Windows Server not supported. Some x86-only software will not run.
- Available in Dpsv6 (general), Epsv6 (memory), and Dplsv6 (lower memory per vCPU) variants.
- **Default to Arm for new Linux workloads.** The 20-30% savings compound at scale.

### Disk Selection

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Storage': https://prices.azure.com/api/retail/prices

| Disk Type | IOPS (max) | Throughput | Cost (1 TiB, approx) | Use Case |
|-----------|-----------|------------|----------------------|----------|
| **Standard HDD** | 500 | 60 MB/s | ~$41/mo (S30) | Backups, archives, dev/test cold storage |
| **Standard SSD** | 6,000 | 750 MB/s | ~$77/mo (E30) | Dev/test, lightly used production |
| **Premium SSD v2** | 80K (configurable) | 2,000 MB/s | ~$82/mo base + IOPS/throughput | Production databases (sweet spot) |
| **Premium SSD (P-series)** | 20,000 | 900 MB/s | ~$135/mo (P30 1 TiB) | General production |
| **Ultra Disk** | 400,000 | 10,000 MB/s | ~$123/mo + IOPS/throughput | SAP HANA, top-tier databases |

**Premium SSD v2** is the sweet spot for most production -- independently tune IOPS and throughput. Often 30-50% cheaper than P-series for equivalent performance. Premium SSD v2 and Ultra Disk cannot be OS disks: use P-series or Standard SSD for OS disks. Standard HDD OS disks retire 2028-09-08.

**Ephemeral OS disks:** For stateless VMs (VMSS, AKS nodes), use ephemeral OS disks on temp storage or cache. Zero cost, faster reimaging.

### Availability Options

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Bandwidth': https://prices.azure.com/api/retail/prices

| Option | SLA | Cost Impact |
|--------|-----|-------------|
| Single VM (Premium SSD) | 99.9% | Baseline |
| Availability Set | 99.95% | Free (VM cost only, legacy) |
| Availability Zones | 99.99% | Bandwidth page lists no charge; price list carries a $0.01/GB inter-zone meter |
| VMSS across zones | 99.99% | Same as zones + scale costs |

Always deploy production across Availability Zones. Availability Sets are legacy.

### Spot VMs

Up to **90% discount** on spare capacity. Evicted with 30 seconds notice.

- **Eviction types:** Stop/Deallocate (VM persists) or Delete (stateless workloads).
- **Max price:** Set ceiling or `-1` for market price.
- **Best for:** Batch, CI/CD, fault-tolerant microservices, VMSS scale-out tiers.
- **Not for:** Stateful databases, single-instance production.

### Reserved Instances (RIs)

> Discounts as of 2026-12-26: https://prices.azure.com/api/retail/prices (serviceName 'Virtual Machines', East US). Refund limit: https://learn.microsoft.com/en-us/azure/cost-management-billing/reservations/exchange-and-refund-azure-reservations

| Term | Discount vs PAYG | Flexibility |
|------|--------------------|-------------|
| 1-year | ~30-40% | Exchange for same or higher value RI |
| 3-year | ~55-65% | Exchange for same or higher value RI |

Instance size flexibility: D4sv5 RI covers 2x D2sv5 or 0.5x D8sv5 within same series/region. Refunds are capped at USD 50,000 per rolling 12 months; no early termination fee is charged today (Microsoft reserves a possible 12%).

**Exchange policy change:** reservations bought from 2027-02-01 for services covered by savings plans (VMs, App Service, SQL Database) cannot be exchanged; earlier purchases keep one final exchange. Source: https://learn.microsoft.com/en-us/azure/cost-management-billing/reservations/exchange-and-refund-azure-reservations

### Azure Savings Plans

Alternative to RIs with more flexibility:

- Commit to fixed hourly spend (for example, 10 US dollars per hour) for 1 or 3 years.
- Applies automatically to eligible compute (VMs, Dedicated Host, App Service, Container Apps, Container Instances, Functions Premium).
- **Compute savings plan** spans all regions, all VM series, all OS. Maximum flexibility.
- Usually a smaller discount than an equivalent RI, but far more flexible. Use when workloads change frequently. Savings plans cannot be canceled or refunded.
- A separate **savings plan for databases** covers Azure SQL, PostgreSQL, MySQL, Cosmos DB, Azure DocumentDB and SQL Server hourly licences.

### Right-Sizing with Azure Advisor

Analyzes 7 days of CPU/memory utilization:
- **Resize:** Over-provisioned VMs (avg CPU <5%, max <20%).
- **Shut down:** Idle VMs with negligible activity.
- **Switch series:** D-series running memory-heavy workloads should be E-series.
- Automate dev/test shutdown schedules -- save 60-70% by running 10hrs/day weekdays only.

---

## 2. App Service

### Plan Tiers

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure App Service': https://prices.azure.com/api/retail/prices (per instance)

| Tier | Key Features | Monthly Cost (approx) |
|------|--------------|----------------------|
| **Free (F1)** | Shared, 60 min/day, no custom TLS | $0 |
| **Basic (B1-B3)** | Dedicated, TLS, manual scale | Linux ~$12-49; Windows ~$55-219 |
| **Standard (S1-S3)** | Auto-scale (10 instances), 5 slots | Linux ~$69-277; Windows ~$73-292 |
| **Premium v3 (P0v3-P3v3, memory-optimized Pmv3)** | 20 slots, 30 instances, zone redundancy | Linux ~$57-453; Windows ~$115-920 (P0v3-P3v3) |
| **Premium v4 (P0v4-P3v4, P1mv4-P5mv4)** | Faster CPUs, NVMe local storage; no stable outbound IPs (add NAT Gateway); no Windows containers; select regions | Linux ~$53-426; Windows ~$87-695 (P0v4-P3v4) |
| **Isolated v2 (I1v2 and up; ASE v3)** | Full ASE network isolation | Linux ~$282-1,127; Windows ~$399-1,597 (I1v2-I3v2) |

**Standard** covers small production -- auto-scale + deployment slots. Use Premium v3/v4 for performance or high scale, Isolated v2 only for strict compliance. ASE v1 and v2 are retired (2024-08-31).

### Critical Configuration

- **Always On:** Enable for Basic and higher. Without it, app unloads after 20 min idle (cold starts).
- **Deployment Slots:** Use staging slots with swap for zero-downtime deployments. Each slot is a full instance.
- **Health Checks:** Configure `/health` endpoint. Unhealthy instances removed from load balancer.
- **VNet Integration:** Basic and higher support regional VNet integration for outbound to private resources.

### App Service vs AKS vs Container Apps

```
No Kubernetes expertise?
  Simple web app/API -> App Service
  Event-driven/microservices -> Container Apps
Kubernetes expertise?
  Need fine-grained K8s control, custom operators -> AKS
  < 20 microservices, no custom K8s resources -> Container Apps
  Existing K8s manifests/Helm charts -> AKS
```

Cost hierarchy (lowest to highest for equivalent workloads): App Service <= Container Apps < AKS.

---

## 3. Azure Functions

### Hosting Plans

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Functions': https://prices.azure.com/api/retail/prices

| Plan | Billing | Cold Start | VNet | Scale Limit |
|------|---------|------------|------|-------------|
| **Flex Consumption** (serverless default, Linux) | Executions + instance memory time, plus always-ready | Reduced; always-ready instances | Yes | 1,000 instances |
| **Premium (EP1-EP3)** | Core and memory seconds, at least one warm instance | No (pre-warmed) | Yes | Windows 100, Linux 20-100 |
| **Dedicated** | App Service plan | No (with Always On) | Yes | Plan limit (ASE 100) |
| **Consumption** (legacy) | Per-execution + GB-s | Yes (1-10s) | No | Windows 200, Linux 100 |

- **Flex Consumption** for new serverless apps. Instance sizes 512 MB, 2,048 MB (default) or 4,096 MB; default regional quota 250 cores per subscription across all Flex apps.
- **Premium** when you need larger instances (14 GB RAM), continuous execution, or custom Linux containers. Minimum ~$158/mo (one EP1).
- **Dedicated** when you have spare App Service plan capacity -- marginal zero cost.
- **Consumption** only for existing apps or Windows-specific dependencies. Linux Consumption retires 2028-09-30 and gets no new language versions; migrate to Flex. Timeout is 5 minutes by default, 10 maximum. First 1M executions and 400K GB-s free.

### Durable Functions Patterns

| Pattern | Use Case |
|---------|----------|
| Function Chaining | ETL, ordered processing |
| Fan-Out/Fan-In | Batch processing, parallel API calls |
| Async HTTP API | File processing, report generation |
| Monitor | External system health checks |
| Human Interaction | Approval workflows |
| Aggregator (Entity) | Event counters, session state |

State backend: use the **Durable Task Scheduler** (managed, recommended). With the Azure Storage provider, high-throughput orchestrations generate significant storage transactions -- monitor them separately.

---

## 4. Azure Kubernetes Service (AKS)

### Tier Selection

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Kubernetes Service': https://prices.azure.com/api/retail/prices

| Tier | Control Plane Cost | SLA |
|------|-------------------|-----|
| **Free** | $0 | No financially backed SLA; up to 1,000 nodes, recommended under 10 |
| **Standard** | ~$73/mo | 99.95% (AZ) / 99.9%, up to 5,000 nodes |
| **Premium** | ~$438/mo ($0.60/hr) | As Standard, plus 24-month LTS |

Free for dev/test. Standard for production. Premium only for LTS: it costs six times Standard. Consider **AKS Automatic** (preconfigured, Standard tier; control plane $0.16/hr, ~$117/mo) as the default for new production clusters unless you need control over node and cluster configuration.

### Node Pool Strategy

- **System pool:** Small dedicated VMs (D2sv5). Taint with `CriticalAddonsOnly=true:NoSchedule`.
- **General pool:** D4sv5 for standard services.
- **Memory pool:** E4sv5 for caches and data-intensive services.
- **Spot pool:** D4sv5 Spot for batch jobs (up to 90% savings).
- **GPU pool:** current NC series (T4, A100, H100) for ML inference (scale to zero when idle). NCv3 is retired.

### Auto-Scaling Stack

| Scaler | Scales | Trigger |
|--------|--------|---------|
| **Cluster Autoscaler** | Node count | Pending unschedulable pods |
| **HPA** | Pod replicas | CPU, memory, custom metrics |
| **VPA** | Pod CPU/memory requests | Historical usage |
| **KEDA** | Pod replicas (scale to zero) | External events (queue, HTTP, cron) |

Combine HPA + Cluster Autoscaler for elastic scaling. Use KEDA for event-driven scale-to-zero. Do not run VPA and HPA on the same metric.

### Networking

| Aspect | Kubenet | Azure CNI | Azure CNI Overlay |
|--------|---------|-----------|-------------------|
| Pod IPs | NAT behind node | VNet IP each | Overlay (not VNet) |
| IP consumption | Low | High | Low |
| Performance | Slight NAT overhead | Best | Good |

**Azure CNI Overlay** is the recommended default. Kubenet retires 2028-03-31: do not use it for new clusters and plan migration. Traditional Azure CNI only when pods must be directly addressable from VNet.

### AKS Cost Checklist

1. Reserved Instances on node VMs (30-65% savings).
2. Spot node pools for batch and CI/CD.
3. Cluster stop/start for dev/test (saves 100% of node compute).
4. KEDA scale-to-zero for event-driven workloads.
5. Right-size pods with VPA recommendations.
6. Node auto-provisioning (NAP/Karpenter) for optimal VM selection.

---

## 5. Container Apps

### When to Prefer Over AKS

- Team lacks Kubernetes expertise.
- Microservices, APIs, event-driven, or background jobs.
- Built-in Dapr for service communication, state, pub/sub.
- Scale-to-zero is important for cost.
- Simple traffic splitting for blue/green or canary.

### Plans

| Plan | Billing | Use Case |
|------|---------|----------|
| **Consumption** | Per-vCPU-second + GiB-second | Most workloads, scale-to-zero |
| **Dedicated** | Per profile instance (general, memory-optimized, GPU) | Compliance, consistent performance, steady load |
| **Flexible** (preview) | Consumption rates plus management fee; no scale-to-zero | Single-tenant compute, planned maintenance |

Serverless GPUs (scale-to-zero) run on Consumption GPU profiles in select regions.

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Container Apps': https://prices.azure.com/api/retail/prices

Consumption pricing: ~$63/mo (1 vCPU active 24/7), ~$8/mo (1 GiB 24/7). First 180K vCPU-seconds and 360K GiB-seconds free.

### Cost Comparison (Single Service, 24/7)

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Container Apps', 'Azure App Service', 'Functions', 'Azure Kubernetes Service', 'Virtual Machines': https://prices.azure.com/api/retail/prices

| Service | Config | Monthly Cost |
|---------|--------|--------------|
| Functions Consumption (legacy) | 100K exec/month | $0 (free tier) |
| Container Apps Consumption | 0.5 vCPU / 1 GiB | ~$39 |
| App Service Basic B1 | 1 vCPU / 1.75 GiB | ~$12 Linux; ~$55 Windows |
| App Service Standard S1 | 1 vCPU / 1.75 GiB | ~$69 Linux; ~$73 Windows |
| Functions Premium EP1 | 1 vCPU / 3.5 GiB | ~$158 |
| Container Apps Dedicated | D4 profile | ~$298 (~$225 + $73 plan management) |
| AKS (2-node D2sv5 + Standard) | 2 vCPU / 8 GiB per node | ~$213 |

For always-on services, App Service is often cheapest. For variable workloads, Container Apps Consumption or Functions Flex Consumption wins.
