# Azure Networking Reference

> Prices are US East, pay-as-you-go, checked 2026-12-26 against the Azure Retail Prices API: https://prices.azure.com/api/retail/prices. Monthly figures are the hourly rate x 730. Prices change: query the API again before quoting one.

## 1. VNet Architecture

### Hub-Spoke Topology

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure Firewall', 'Virtual WAN': https://prices.azure.com/api/retail/prices

The recommended enterprise network topology on Azure:

```
                    Hub VNet
          ┌─────────────────────────┐
 On-prem  │  Azure Firewall / NVA   │
 ←VPN/ER→ │  Shared Services        │
          │  (DNS, Bastion, ADDS)   │
          └────┬───────┬───────┬────┘
          Peer │  Peer │  Peer │
        ┌──────┘       │       └──────┐
        ▼              ▼              ▼
   Spoke 1 (Prod) Spoke 2 (Dev) Spoke 3 (DMZ)
```

- **Hub:** Centralized firewall, VPN/ExpressRoute gateway, Bastion, shared DNS. Azure Firewall Standard ~$912/mo + $0.016/GB; Premium ~$1,278/mo (TLS inspection, IDPS).
- **Spokes:** Workload VNets peered to hub. Inter-spoke and outbound traffic routes through hub firewall via UDRs.
- **Alternative:** Azure Virtual WAN for >30 spokes or multi-region automated routing (~$183/mo per hub + $0.02/GB processed; VPN, ExpressRoute and firewall units are extra).

### VNet Peering

| Type | Data Transfer Cost | Latency |
|------|-------------------|---------|
| Same-region | Per GB, ingress and egress | Sub-ms |
| Cross-region (global) | Higher per-GB rate, varies by zone | 1-10ms |

Peering is non-transitive: Spoke A <-> Hub <-> Spoke B requires hub firewall/NVA or explicit Spoke A <-> Spoke B peering. Cross-region peering adds up for chatty workloads -- co-locate dependent services.

### Private Endpoints

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Virtual Network': https://prices.azure.com/api/retail/prices

Project Azure PaaS services (Storage, SQL, Key Vault) into your VNet with a private IP:

- **Cost:** $0.01/hr per endpoint (~$7.30/mo) + $0.01/GB processed in each direction.
- **Security:** Eliminates public internet exposure. Traffic stays on Microsoft backbone.
- **DNS:** Requires Private DNS Zones for `*.privatelink.<service>.net`. Centralize in hub VNet linked to all spokes.
- **When to use:** Any PaaS service accessed from VNet resources in production. Non-negotiable for compliance.

### Service Endpoints vs Private Endpoints

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Virtual Network': https://prices.azure.com/api/retail/prices

| Aspect | Service Endpoints | Private Endpoints |
|--------|------------------|-------------------|
| Cost | Free | $7.30/mo per endpoint |
| Traffic path | Optimized but public IP space | Fully private within VNet |
| On-prem access | Not accessible | Yes, via VPN/ExpressRoute |
| DNS changes | None | Requires Private DNS Zones |

Use Private Endpoints for production and on-prem connectivity. Service Endpoints acceptable for dev/test.

### Network Security Groups (NSGs)

Stateful packet filters at subnet or NIC level:

- Rules evaluated by priority (100-4096, lower = higher priority).
- Default: allow VNet-to-VNet, allow outbound internet, deny all inbound from internet.
- **Best practice:** Apply at subnet level. Use Application Security Groups (ASGs) for role-based rules without tracking IPs.
- **Cost:** Free. No per-rule or per-evaluation charge.

### Subnet Design

- `/24` (256 addresses) is common. Azure reserves 5 per subnet.
- Dedicate subnets for: AKS, App Service VNet integration, Firewall, Gateway, Bastion, Private Endpoints.
- AKS with Azure CNI (non-overlay) needs substantial IP space.
- Avoid subnets smaller than `/27` unless a service documents a smaller size (the platform minimum is `/29`).

### Outbound Access

Subnets in new VNets created with API versions released after 2026-03-31 are private by default: VMs get no default outbound IP. Configure an explicit method (NAT Gateway, Load Balancer outbound rules, instance public IP, or firewall/NVA via UDR). Existing VNets are unchanged.

| NAT Gateway SKU | Zones | Throughput | Notes |
|---|---|---|---|
| Standard | Zonal | 50 Gbps | IPv4 only |
| **StandardV2** (default choice for new) | Zone redundant | 100 Gbps | IPv6, NAT64, flow logs; same price; needs StandardV2 public IPs; no in-place upgrade; not in every region |

Source: https://learn.microsoft.com/en-us/azure/nat-gateway/nat-sku

### Retirements to Check in Existing Estates

| Item | Status | Move to |
|---|---|---|
| Basic Load Balancer, Basic public IP | Retired 2025-09-30 | Standard SKU |
| Application Gateway v1 | Retired 2026-04-28 | Application Gateway v2 |
| VPN Gateway VpnGw1-5 without AZ | No new creation since 2025-11-01; deprecated after September 2026 | VpnGw1AZ-5AZ |
| Front Door (classic) | Retires 2027-03-31; no new profiles | Front Door Standard/Premium |
| CDN Standard from Microsoft (classic) | Retires 2027-09-30 (Edgio CDN already retired) | Front Door Standard/Premium |

---

## 2. Application Gateway vs Front Door vs Traffic Manager

### Comparison

| Feature | App Gateway v2 | Azure Front Door | Traffic Manager |
|---------|---------------|------------------|-----------------|
| Scope | Regional | Global | Global |
| Layer | L7 (HTTP/S) | L7 (HTTP/S) | DNS-based |
| WAF | Yes | Yes | No |
| CDN | No | Yes (integrated) | No |
| Failover speed | N/A (regional) | Seconds (anycast) | DNS TTL (30-300s) |
| Private backends | Yes (VNet) | Yes (Private Link) | No |

### Cost

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Application Gateway', 'Azure Front Door Service', 'Traffic Manager': https://prices.azure.com/api/retail/prices

| Service | Fixed Cost/mo | Variable |
|---------|-------------|----------|
| App Gateway v2 Standard | ~$146 | ~$5.84/CU/month |
| App Gateway v2 WAF | ~$263 | ~$10.51/CU/month |
| Front Door Standard | ~$35 | Egress $0.0825/GB for the first 10 TB, falling with volume; $0.009/10K requests (zone 1) |
| Front Door Premium | ~$330 | Same egress rates as Standard; adds WAF managed rules and Private Link |
| Traffic Manager | $0.36 per Azure endpoint, $0.54 per external endpoint | $0.54/M DNS queries (first 1B, then $0.375) |

### When to Use Each

- **App Gateway:** Regional L7 load balancing, WAF, or SSL offload within a single region.
- **Front Door:** Multi-region web apps needing global routing, CDN, WAF, instant failover. Default for multi-region.
- **Traffic Manager:** Non-HTTP multi-region services, or DNS-level routing. Cheapest but slowest failover.
- **Common pattern:** Front Door (global) -> App Gateway per region (regional WAF/routing) -> backends. Most resilient but most expensive.

---

## 3. ExpressRoute

Dedicated private connectivity from on-premises to Azure:

### Cost Structure

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'ExpressRoute': https://prices.azure.com/api/retail/prices (zone 1)

| Component | Cost (approx) |
|-----------|---------------|
| Circuit (1 Gbps, metered) | ~$436/mo |
| Circuit (1 Gbps, unlimited data) | ~$5,700/mo |
| VNet Gateway (ErGw1Az) | ~$264/mo |
| VNet Gateway (ErGw3Az, high perf) | ~$1,570/mo |
| Outbound data (metered) | $0.025/GB |
| **Total minimum** | **~$700/mo + carrier charges** |

### ExpressRoute vs Site-to-Site VPN

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'ExpressRoute', 'VPN Gateway': https://prices.azure.com/api/retail/prices

| Aspect | ExpressRoute | VPN |
|--------|-------------|-----|
| Path | Private carrier network | Encrypted over internet |
| Bandwidth | 50 Mbps - 100 Gbps | Up to 10 Gbps |
| Latency | Predictable, low | Variable |
| Reliability | SLA 99.95% | Best-effort |
| Cost | $700+/mo + carrier | ~$153/mo (VpnGw1AZ) |

VPN costs about a fifth as much before carrier charges and is sufficient for most small/medium workloads. ExpressRoute justified for:
- Latency-sensitive apps (SAP, real-time databases).
- Bandwidth >10 Gbps.
- Compliance prohibiting public internet transit.
- M365 traffic optimization for large enterprises.

### ExpressRoute Global Reach

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'ExpressRoute': https://prices.azure.com/api/retail/prices (zone 1)

Connect two on-prem sites via Microsoft backbone. $0.02/GB in each direction plus a monthly add-on (~$436 on a 1 Gbps circuit).

---

## 4. DDoS Protection

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure DDOS Protection': https://prices.azure.com/api/retail/prices

| Tier | Cost | Protection |
|------|------|------------|
| Infrastructure (default) | Free | Basic L3/L4 for all public IPs |
| Network Protection | ~$2,944/mo per plan (covers 100 public IPs) | Adaptive tuning, metrics, DDoS response team, cost guarantee |
| IP Protection | ~$199/mo per public IP | Same as Network but per-IP. No response team or cost guarantee |

- Free tier handles most volumetric attacks.
- IP Protection for 1-14 public IPs. Beyond ~15 IPs, Network Protection is cheaper.
- Network Protection reimburses scale-out costs during verified attacks.

---

## 5. Azure DNS

### Public Zones

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure DNS': https://prices.azure.com/api/retail/prices

- $0.50/month per zone + $0.40 per million queries.
- Alias records for Azure resources (auto-updates, no dangling DNS).

### Private DNS Zones

> Prices as of 2026-12-26: Azure Retail Prices API, East US, pay-as-you-go, serviceName 'Azure DNS': https://prices.azure.com/api/retail/prices

- $0.50/month per zone + $0.40 per million queries.
- Essential for Private Endpoint resolution.
- **Pattern:** Host in hub VNet, link to all spokes. Centralizes management.
- With custom DNS servers: configure conditional forwarders for `*.privatelink.*` to 168.63.129.16 or use Azure DNS Private Resolver ($180/mo per inbound and per outbound endpoint, $2.50/mo per forwarding ruleset).
