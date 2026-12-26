# GCP Networking Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. VPC Architecture

### Global VPC Model (Unique to GCP)

VPCs are global resources; subnets are regional. One VPC spans all regions without peering.
- **Auto mode:** Subnets auto-created in each region. **Custom mode:** You define subnets. Always use custom for production.
- Internal IP ranges: RFC 1918. Alias IP ranges for multiple IPs per VM.

### Shared VPC (Critical for Enterprise)

- **Host project** owns the VPC. **Service projects** use subnets from the host.
- Centralized network administration, decentralized resource deployment.
- IAM controls which service projects use which subnets.
- vs VPC Peering: Shared VPC = centralized control. Peering = independent networks that communicate.
- **Shared VPC is free.**

### Private Service Connect (PSC)

Private endpoints for Google APIs and services:
- Consumer-side forwarding rule to Google service.
- Published services: expose your services privately to other VPCs without peering.
- Similar to AWS PrivateLink but cleaner implementation.

### Cloud NAT

Managed NAT gateway for outbound internet from private VMs:
- No gateway VMs or proxies to manage.
- Prices as of 2026-12-26: https://cloud.google.com/nat/pricing
- Public NAT: $0.0014 per VM-hour up to 32 VMs, then $0.044/hr flat per gateway; $0.045/GiB processed (both directions); $0.005/hr per external IP.
- Private NAT: $0.045/hr per gateway + $0.045/GiB.

### Firewall Rules

- Hierarchical policies: Organization -> Folder -> VPC (inherit down).
- VPC rules: allow/deny by IP, port, protocol, service account, tag.
- Firewall Insights: analyze usage, detect overly permissive rules.
- Implied defaults: deny all ingress, allow all egress.

---

## 2. Load Balancing

**GCP load balancing is software-defined and globally distributed. No pre-provisioning, no warm-up.**

| Type | Scope | Layer | Use Case |
|------|-------|-------|----------|
| External Application LB | Global or regional | L7 | Web apps, APIs, CDN |
| Regional internal Application LB | Regional | L7 | Internal microservices |
| Cross-region internal Application LB | Multi-region | L7 | Multi-region internal |
| External passthrough Network LB | Regional | L4 | Non-HTTP, UDP, gaming, IoT |
| Proxy Network LB | Global or regional | L4 | TCP with SSL offload |
| Internal passthrough Network LB | Regional | L4 | Internal non-HTTP |

### Global External Application LB

- Single anycast IP serves traffic worldwide. Traffic enters Google's network at nearest edge POP.
- Automatic multi-region failover.
- URL maps for content-based routing (path, host, headers).
- Integrated: Cloud CDN, Cloud Armor, Identity-Aware Proxy.
- Supports HTTP/2, gRPC, WebSocket, QUIC (HTTP/3).

### Pricing

> Prices as of 2026-12-26: https://cloud.google.com/load-balancing/pricing

- Forwarding rules: $0.025/hr covers the first five, then $0.01/hr each (global and regional rules are counted separately, per project).
- Data processing: $0.008/GiB inbound and $0.008/GiB outbound.
- Internal Application LB: $0.025/hr per proxy instance plus $0.008/GiB processed.

---

## 3. Cloud CDN

- Integrated with the external Application LB (enable on the backend).
- Cache modes: USE_ORIGIN_HEADERS, FORCE_CACHE_ALL, CACHE_ALL_STATIC.
- Signed URLs and signed cookies for access control.
- Media CDN: separate product for large-scale media delivery.
- Pricing (North America and Europe): cache egress $0.08/GiB for the first 10 TiB, falling to $0.02/GiB above 1,000 TiB; other regions cost more. Cache fill from $0.01/GiB; lookups $0.0075 per 10,000. As of 2026-12-26: https://cloud.google.com/cdn/pricing

---

## 4. Cloud Armor (WAF + DDoS)

Edge security at Cloud Load Balancing:
- Preconfigured WAF rules (OWASP Top 10), custom rules (CEL).
- Adaptive Protection: ML-based L7 DDoS auto-detection.
- Rate limiting, bot management, geo-blocking.
- Standard pricing: $5/policy/month, $1/rule/month, $0.75/M requests on global policies ($0.60/M regional). As of 2026-12-26: https://cloud.google.com/armor/pricing
- **Cloud Armor Enterprise** (formerly Managed Protection Plus): policies, rules and requests included. Paygo is about $200/month per project with 2 protected resources; Annual is about $3,000/month per billing account with 100 protected resources, and adds DDoS response support and bill protection. Extra resources: about $200/month (Paygo) or $30/month (Annual). A per-GiB data processing fee applies to both.

---

## 5. Cloud DNS

- 100% uptime SLA (anycast, globally distributed).
- Public and private zones. DNSSEC support.
- DNS policies: inbound/outbound forwarding, response policies (DNS firewall).
- Pricing: $0.20/zone/month (first 25 zones, then $0.10) + $0.40/M queries (first 1B), $0.20/M after. As of 2026-12-26: https://cloud.google.com/dns/pricing

---

## 6. Connectivity

### Cloud Interconnect

> Prices as of 2026-12-26: https://cloud.google.com/network-connectivity/interconnect/pricing, https://cloud.google.com/vpc/network-pricing

| Type | Bandwidth | Cost |
|------|-----------|------|
| Dedicated | 10/100/400 Gbps physical | about $1,700/mo per 10G circuit ($2.328/hr), about $17,000/mo per 100G ($23.28/hr) + VLAN attachment $0.10/hr up to 10 Gbps |
| Partner | 50 Mbps-50 Gbps via provider | Provider pricing + VLAN attachment $0.054/hr (50 Mbps), $0.278/hr (1 Gbps), $2.36/hr (10 Gbps) |

Reduced egress: $0.02/GiB within North America vs $0.12/GiB for the first TiB of Premium Tier internet egress.

### Cloud VPN

- **HA VPN:** 99.99% SLA, 2 tunnels (active-active), BGP. Up to 3 Gbps/tunnel.
- Classic VPN: deprecated; use HA VPN.
- Pricing: $0.05/hr per tunnel (an HA pair is about $73/month) + standard egress. As of 2026-12-26: https://cloud.google.com/vpn/pricing
- HA VPN over Interconnect: encrypted traffic on dedicated connection.

### Network Service Tiers

- **Premium (default):** Google's global backbone, nearest edge POP, lowest latency.
- **Standard:** Public internet, regional POP, lower egress price ($0.085/GiB vs $0.12/GiB at the first paid tier to North America) with 200 GiB/month free.
- Choose Standard only for cost-sensitive, latency-tolerant workloads.
- Prices as of 2026-12-26: https://cloud.google.com/vpc/network-pricing

---

## 7. Egress Pricing (Critical Cost Factor)

> Prices as of 2026-12-26: https://cloud.google.com/vpc/network-pricing, https://cloud.google.com/network-connectivity/interconnect/pricing

Price the exact source and destination; rates vary by continent and monthly volume:

| Path | Cost/GB |
|------|---------|
| Intra-region, same zone | Free |
| Intra-region, cross-zone | $0.01 |
| Inter-region, within North America or Europe | $0.02 |
| Inter-region, within Asia | $0.08 |
| Inter-region, cross-continent | $0.05-0.08 (South America $0.14) |
| Internet (Premium Tier) | $0.08-0.23 |
| Internet (Standard Tier) | $0.045-0.085 after 200 GiB/month free |
| Interconnect egress | $0.02 in North America and within Europe; about $0.04-0.13 in other regions |

Mitigation: Cloud CDN for static content, Standard Tier for tolerant workloads, Interconnect for high-volume, keep traffic in same zone when possible.
