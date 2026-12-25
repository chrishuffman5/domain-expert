---
name: azure-dns
description: "Expert coverage of Azure DNS: public and private zones, alias records, DNSSEC, Azure DNS Private Resolver (inbound/outbound endpoints, forwarding rulesets), Traffic Manager DNS routing, Azure Firewall DNS proxy, and Terraform/CLI management. Use for \"Azure DNS\", \"private zone\", \"Private Resolver\", \"alias record\", \"Azure DNSSEC\", \"DNS forwarding ruleset\", \"Traffic Manager\", \"Azure Firewall DNS\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill. Do NOT use for general Azure account/resource management beyond DNS -- that's the `azure` skill (in the `cloud-platforms` plugin)."
license: MIT
---

# Azure DNS

This skill covers Azure DNS -- Microsoft's managed DNS platform spanning public authoritative DNS, private DNS zones, hybrid resolution, and DNS-based traffic routing.

## Current Product State (as of December 2026)

The service family is Azure DNS (public zones), Azure Private DNS, Azure DNS Private Resolver, DNS resolver policy, and Azure Traffic Manager. Recent capabilities to consider:

- **DNS resolver policy** -- allow, alert or block and log DNS queries per VNet, with a Microsoft threat intelligence domain list
- **Traffic Manager Linked Records** -- record sets that return Traffic Manager endpoint answers directly; prefer them over alias records for new Traffic Manager configurations
- **Fallback to internet** (`NxDomainRedirect`) on Private Link zone VNet links

Areas of expertise include:

- Public zones on Azure's anycast nameserver infrastructure (ns1-0x.azure-dns.com)
- Private zones for VNet-internal resolution with auto-registration
- Alias records for zone apex support with auto-updating Azure resource targets
- DNSSEC for public zones (auto-managed key rotation)
- Azure DNS Private Resolver (inbound/outbound endpoints, DNS forwarding rulesets)
- Hybrid DNS flows (on-prem to Azure, Azure to on-prem)
- Traffic Manager (DNS-based routing: priority, weighted, performance, geographic)
- Azure Firewall DNS proxy for FQDN-based network rules
- Management via Azure Portal, Azure CLI, Terraform, ARM/Bicep templates

## How to Approach Tasks

1. **Classify** the request:
   - **Public DNS** -- Zone hosting, record management, DNSSEC, alias records
   - **Private DNS** -- VNet-linked zones, auto-registration, private endpoint resolution
   - **Hybrid DNS** -- Private Resolver (inbound/outbound), forwarding rulesets
   - **Traffic routing** -- Traffic Manager profiles, routing methods, health checks
   - **Security** -- DNSSEC, Azure Firewall DNS proxy, FQDN-based rules
   - **Architecture** -- Load `references/architecture.md` for deployment patterns

2. **Identify scenario** -- Public-facing DNS, private endpoint resolution, hybrid on-prem integration, multi-region traffic routing, or firewall DNS logging.

3. **Identify management method** -- Portal, Azure CLI (`az network dns`), Terraform (`azurerm_dns_zone`), or ARM/Bicep.

4. **Recommend** -- Provide specific configuration with Azure CLI commands and/or Terraform resources.

## Public Zones

Azure DNS hosts public authoritative zones on globally distributed anycast nameserver infrastructure:

- Four NS records per zone (ns1-0x through ns4-0x across azure-dns.com/.net/.org/.info)
- Supported record types: A, AAAA, CNAME, MX, NS, PTR, SOA, SRV, TXT, CAA, NAPTR; DS and TLSA in DNSSEC-signed zones
- Delegation: update NS records at domain registrar to point to Azure nameservers
- 100% SLA for valid DNS queries

```bash
# Create public zone
az network dns zone create -g MyRG -n example.com

# Add A record
az network dns record-set a add-record -g MyRG -z example.com -n www -a 10.1.1.1

# Add MX record
az network dns record-set mx add-record -g MyRG -z example.com -n @ \
    -e mail.example.com -p 10
```

### DNSSEC (Public Zones)

```bash
# Enable DNSSEC signing
az network dns dnssec-config create -g MyRG -z example.com

# Get DS records for parent registration
az network dns dnssec-config show -g MyRG -z example.com
```

- Algorithm: ECDSAP256SHA256 (13) only; no algorithm choice
- ZSK rolls automatically; KSK replacement only via Microsoft support (then update the DS)
- DS records must be published at parent registrar
- DNSSEC is NOT supported on private zones

### Alias Records

Azure-specific DNS records pointing to Azure resources:

- Supported targets: Standard SKU public IP, Traffic Manager, CDN endpoint, Front Door endpoint, another record set in the same zone
- **Zone apex support**: alias records can exist at the zone root (unlike CNAME)
- **Auto-updating**: target IP changes propagate automatically
- Supported for A, AAAA, CNAME record types

```bash
# Alias to Azure Public IP
az network dns record-set a create -g MyRG -z example.com -n @ \
    --target-resource "/subscriptions/.../providers/Microsoft.Network/publicIPAddresses/myPIP"
```

Terraform:
```hcl
resource "azurerm_dns_a_record" "apex" {
  name                = "@"
  zone_name           = azurerm_dns_zone.example.name
  resource_group_name = azurerm_resource_group.main.name
  ttl                 = 300
  target_resource_id  = azurerm_public_ip.main.id
}
```

## Private Zones

DNS resolution within VNets -- not publicly resolvable:

```bash
# Create private zone
az network private-dns zone create -g MyRG -n internal.example.com

# Link to VNet with auto-registration
az network private-dns link vnet create -g MyRG -z internal.example.com \
    -n mylink --virtual-network myVNet --registration-enabled true
```

- **VNet links**: associate private zone with VNets
- **Auto-registration**: VMs in linked VNet get DNS records automatically (VM-name.zone)
- Record types: A, AAAA, CNAME, MX, PTR, SOA, SRV, TXT (no DNSSEC)
- Use case: private endpoint resolution, internal service names

### Private Endpoint DNS

Private endpoints require DNS resolution to return the private IP:

```
# Standard resolution: mydb.database.windows.net → public IP
# With private endpoint: mydb.database.windows.net
#   → mydb.privatelink.database.windows.net (CNAME)
#   → 10.0.1.5 (private IP from private DNS zone)
```

Required private DNS zone: `privatelink.database.windows.net` (varies by service).

If a Private Link zone returns NXDOMAIN for a resource that has no private endpoint in it, set `resolutionPolicy: NxDomainRedirect` on the VNet link (API 2024-06-01 or later; "Enable fallback to internet" in the portal).

## Azure DNS Private Resolver

Fully managed DNS proxy for hybrid resolution:

### Architecture

```
┌──────────────────────────────────────────────────┐
│                    Azure VNet                     │
│                                                  │
│  ┌─────────────────┐    ┌──────────────────┐     │
│  │ Inbound Endpoint│    │ Outbound Endpoint │    │
│  │ (10.0.1.4)      │    │ (10.0.2.4)       │    │
│  │                 │    │                   │    │
│  │ On-prem DNS ───►│    │ ──► On-prem DNS   │    │
│  │ forwards here   │    │    (via ruleset)  │    │
│  └─────────────────┘    └──────────────────┘     │
│                                                  │
│  ┌────────────────────────────────────────┐      │
│  │ DNS Forwarding Ruleset                │      │
│  │ corp.internal → 10.10.0.53, 10.10.0.54│      │
│  │ ad.contoso.com → 10.10.0.53           │      │
│  └────────────────────────────────────────┘      │
└──────────────────────────────────────────────────┘
```

### Inbound Endpoint

- Assigns private IP within your VNet
- On-premises DNS conditionally forwards to this IP
- Resolves using Azure Private DNS zones linked to the VNet
- Use case: on-prem resolving Azure private endpoints (e.g., SQL Private Link)

### Outbound Endpoint

- Used for conditional forwarding from Azure to on-premises
- Associated with DNS Forwarding Ruleset
- Use case: Azure VMs resolving on-premises Active Directory domains

### DNS Forwarding Ruleset

```bash
# Create ruleset
az dns-resolver forwarding-ruleset create -g MyRG -n myRuleset \
    --outbound-endpoints "[{id:'/subscriptions/.../outboundEndpoints/outbound'}]"

# Add forwarding rule
az dns-resolver forwarding-rule create -g MyRG --ruleset-name myRuleset \
    -n corp-internal --domain-name "corp.internal." \
    --target-dns-servers "[{ip-address:10.10.0.53,port:53},{ip-address:10.10.0.54,port:53}]"

# Link ruleset to VNet
az dns-resolver vnet-link create -g MyRG --ruleset-name myRuleset \
    -n mylink --id "/subscriptions/.../virtualNetworks/myVNet"
```

Up to 1,000 forwarding rules per ruleset, 6 target servers per rule, and 500 VNet links per ruleset (same region). Do not link a ruleset to the inbound endpoint's VNet if a rule forwards to that endpoint (resolution loop).

### Hybrid DNS Flows

**On-prem to Azure (private endpoint resolution):**
```
On-prem DNS ──► conditional forward database.windows.net (public zone name)
    ──► Inbound Endpoint (10.0.1.4)
    ──► Azure Private DNS zone
    ──► Returns private endpoint IP (10.0.1.5)
```

**Azure to on-prem (AD/corporate DNS):**
```
Azure VM resolves corp.internal
    ──► 168.63.129.16 (Azure DNS wire server)
    ──► Outbound Endpoint
    ──► Forwarding Ruleset matches corp.internal
    ──► Forwards to 10.10.0.53 (on-prem DNS)
    ──► Returns on-prem record
```

## Traffic Manager

DNS-based global traffic routing:

| Routing Method | Use Case | Key Config |
|---|---|---|
| Priority | Active/passive failover | Priority value per endpoint |
| Weighted | A/B testing, canary | Weight 1-1000 per endpoint |
| Performance | Lowest latency | Azure region per endpoint |
| Geographic | Country/region-based | Geographic mapping |
| Subnet | Client IP-based | CIDR ranges |
| Multivalue | Client-side load balancing | External IP endpoints; configurable maximum, up to 10 |

```bash
# Create profile
az network traffic-manager profile create -g MyRG -n myProfile \
    --routing-method Performance --unique-dns-name myapp

# Add endpoint
az network traffic-manager endpoint create -g MyRG --profile-name myProfile \
    -n eastus --type azureEndpoints --target-resource-id <public-ip-id> \
    --endpoint-status enabled
```

Health probes: HTTP/HTTPS/TCP checks per endpoint. Nesting: profiles can be nested for complex routing.

## DNS Resolver Policy

Associate a policy with VNets to filter and log their DNS queries (public and private):

- Rules allow, alert or block by priority and domain list
- Threat intelligence feed blocks known malicious domains
- Logs go to Log Analytics, Storage or Event Hubs

## Azure Firewall DNS Proxy

```bash
# Enable DNS proxy on Azure Firewall
az network firewall update -g MyRG -n myFW --enable-dns-proxy true \
    --dns-servers 10.0.0.53 168.63.129.16
```

- VNet DNS servers point to Azure Firewall private IP
- Firewall forwards queries to configured DNS servers
- Enables DNS logging through Azure Firewall diagnostic logs
- **Required** for FQDN filtering in network rules; point clients at the firewall so both resolve the same answers
- DNS proxy chain: Azure Firewall -> custom DNS -> Azure DNS

## Common Pitfalls

1. **Private zone not linked to VNet** -- Private DNS zones must be explicitly linked to each VNet. VNet peering does NOT automatically share DNS. VMs in unlinked VNets cannot resolve private zone records.
2. **Auto-registration conflict** -- A VNet can only have auto-registration enabled for one private DNS zone. Attempting to link with auto-registration to a second zone fails.
3. **Private Resolver subnet requirements** -- Each inbound and outbound endpoint needs its own subnet (/28 to /24) delegated to `Microsoft.Network/dnsResolvers`. IPv6-enabled subnets are not supported.
4. **DNSSEC DS record at registrar** -- After enabling DNSSEC on a public zone, the DS record must be manually published at the domain registrar. Without it, DNSSEC validation fails for resolvers.
5. **Traffic Manager TTL** -- The profile TTL affects failover speed. Lower TTL = faster failover but more DNS queries.
6. **Azure Firewall DNS proxy required for FQDN network rules** -- Enable DNS proxy and set clients to use the firewall for DNS.
7. **Private endpoint DNS zone naming** -- Each Azure service has a specific private DNS zone name (e.g., `privatelink.database.windows.net` for SQL, `privatelink.blob.core.windows.net` for Blob). Using the wrong zone name breaks resolution.

## Official Vendor Sources
Cite and fetch only these domains for Azure DNS; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`
- Key pages: https://learn.microsoft.com/azure/dns/dnssec, https://learn.microsoft.com/en-us/azure/dns/dnssec-how-to

## Post-Quantum Cryptography (PQC)

As of 2026-12, Azure DNS publishes no PQC statement. The DNS protocol it serves (public and private zones, Private Resolver) is plain UDP/TCP 53 -- there is no DoT/DoH endpoint to protect -- and public-zone DNSSEC signs only with classical ECDSAP256SHA256 (algorithm 13).

- **Always treat the management plane as the quantum exposure**: zone edits go over HTTPS to Azure Resource Manager, whose PQ key-exchange status is not documented [UNVERIFIED]; run `az`/Terraform from hosts with a current TLS stack (SChannel hybrid groups enabled, or OpenSSL 3.5+).
- **Never expect PQC DNSSEC** -- Azure DNS offers none, and no PQC DNSSEC algorithm is standardized yet [UNVERIFIED: no vendor or approved standards source fetched]; keep Azure-managed ECDSA signing and practise DS updates at the registrar. DNSSEC is authentication only (no harvest-now-decrypt-later risk).
- **Always encrypt DNS that crosses untrusted networks elsewhere** (e.g. a DoT/DoH-capable resolver or VPN in front of Private Resolver); see the `ipsec` and `vpn` skills for PQC tunnel options. Azure Front Door, not Azure DNS, is where Azure offers hybrid ML-KEM to clients.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Public/private zones, Private Resolver, DNSSEC, alias records
- `references/encryption.md` -- DNSSEC key handling, management-plane TLS, PQ status, actions and sources
