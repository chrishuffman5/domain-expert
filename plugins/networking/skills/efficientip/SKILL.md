---
name: efficientip
description: "Expert coverage of EfficientIP SOLIDserver DDI platform: SOLIDserver architecture, Smart IPAM, DNS Blast high-performance DNS, DNS Guardian security, VLAN/VRF management, Terraform/Python automation, cloud DNS management and hybrid DDI deployment. Use for \"EfficientIP\", \"SOLIDserver\", \"DNS Guardian\", \"DNS Blast\", \"EfficientIP IPAM\", \"EfficientIP DDI\", \"SOLIDserver API\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `ipam-ddi` skill."
license: MIT
---

# EfficientIP SOLIDserver

This skill covers EfficientIP SOLIDserver DDI.

**Current release (as of December 2026):** SOLIDserver **9.1**, announced 2026-07-16. It adds Google Cloud DNS management (next to Amazon Route 53 and Azure DNS), a DHCP overlay for Fortinet FortiGate (also through FortiManager), a Cloud Observer plugin for Proxmox VE, and network-level IPAM data reconciliation (extending the IP/MAC reconciliation of 8.4). Francisco Partners announced its acquisition of EfficientIP on 2026-06-16.
Sources: https://efficientip.com/resources/solidserver-9-1-cloud-edge-governance/, https://efficientip.com/resources/francisco-partners-acquires-efficientip/

Areas of expertise include:

- SOLIDserver architecture: Physical/virtual/cloud appliances, management and replication
- Smart IPAM: Dynamic IP lifecycle management, VLAN/VRF tracking, extensible custom fields
- DNS services: Authoritative/recursive DNS, DNS views, DNSSEC
- DNS Blast: High-performance DNS
- DNS Guardian: DDoS protection, DNS tunneling detection, cache poisoning protection, DGA detection
- DHCP services: IPv4/IPv6, scope management, relay architecture
- REST API: HTTPS API with header credentials or API tokens
- Automation: Terraform (`EfficientIP-Labs/solidserver` provider), Python (`SOLIDserverRest`)
- Cloud and overlay: cloud DNS management, DHCP overlay, hybrid deployment

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- SOLIDserver deployment, primary/secondary topology, SaaS vs on-prem
   - **IPAM operations** -- Smart IPAM, subnet management, VLAN/VRF tracking, bulk import
   - **DNS configuration** -- Zone management, views, DNSSEC, DNS Blast performance tuning
   - **DNS security** -- DNS Guardian configuration, DDoS countermeasures, tunneling detection
   - **DHCP configuration** -- Scope management, failover, option configuration
   - **Automation** -- REST API, Terraform, Python, ServiceNow integration
   - **Migration** -- Infoblox-to-EfficientIP migration, spreadsheet import

2. **Gather context** -- Deployment model (appliance, VM, cloud, SaaS), scale (subnets, zones, QPS), security requirements, integration targets

3. **Analyze** -- Apply EfficientIP-specific reasoning. Leverage DNS Guardian for security-focused requirements and DNS Blast for performance-critical DNS.

4. **Recommend** -- Provide actionable guidance with API calls, configuration steps, or Terraform/Python examples.

5. **Verify** -- Suggest validation steps using SOLIDserver console or API queries.

## SOLIDserver Architecture

### Deployment Options

| Form Factor | Description |
|---|---|
| **Physical appliance** | Dedicated hardware, including DNS Blast models |
| **Virtual appliance** | VMware, KVM, Hyper-V |
| **Cloud** | AWS, Azure, GCP marketplace images |
| **SaaS** | Vendor-managed offering; confirm current packaging with EfficientIP |

### HA Model

- Management appliance pairs with a replicated database, plus DNS/DHCP servers managed from it
- Confirm failover behavior (automatic or operator-driven) in the admin guide for your release, and test it

## Smart IPAM

- **Dynamic IP lifecycle** -- IPs automatically reserved, allocated, and released via DHCP and DNS integration
- **VLAN/VRF Management** -- Track VLAN-to-subnet mappings and VRF instances alongside IP addressing
- **Custom fields** -- Extensible metadata on IP objects for automation and CMDB integration
- **Bulk import** -- CSV and Excel import for migrating existing IP spreadsheets
- **Time-to-Live tracking** -- Monitor IP assignment review/renewal dates
- **Network discovery** -- SNMP and ping-based discovery feeds IPAM automatically
- **Utilization dashboards** -- Real-time subnet utilization with threshold alerting

## DNS Services

### Authoritative and Recursive DNS

- Separate service roles for authoritative zone hosting and recursive resolution
- BIND-compatible zone management
- **Multi-tenant DNS** -- Separate DNS views per tenant or business unit
- **DNSSEC** -- Zone signing, key management, automated rollover

### DNS Blast

DNS Blast is EfficientIP's high-performance DNS engine:

- Optimized for high-volume DNS (large enterprise, service provider)
- DNS Guardian operates with it for inline security
- Take throughput figures from the current datasheet for the exact appliance or VM; do not quote rates from memory

## DNS Guardian

DNS Guardian is EfficientIP's DNS security module providing real-time threat protection:

| Capability | Description |
|---|---|
| **DNS DDoS protection** | Behavioral analysis to identify and mitigate volumetric DNS attacks |
| **DNS tunneling detection** | Statistical analysis of query patterns (entropy, query length, TTL anomalies) |
| **Cache poisoning protection** | Transaction ID randomization; DNSSEC validation enforcement |
| **DGA malware detection** | ML-based identification of domain generation algorithm traffic |
| **Bot detection** | Pattern recognition for bot-generated DNS query storms |
| **Countermeasures** | Rate limiting, client blacklisting, sinkholing, selective blocking |

Countermeasures can be **automatic** (triggered by detection thresholds) or **manual** (operator-initiated).

## REST API

### Basics

- **Base URL**: `https://<solidserver>/rest/` for object services, `/rpc/` for functions such as free-address search
- **Authentication**: `X-IPM-Username` and `X-IPM-Password` headers, each Base64-encoded; or API tokens (SOLIDserver 8.4+), signed requests with `Authorization: SDS <token-id>:<signature>` and `X-SDS-TS`
- **Format**: JSON
- Verify the server certificate; never use `curl -k`
- Source: https://github.com/EfficientIP-Labs/terraform-provider-solidserver

### Common Operations

```bash
H1="X-IPM-Username: $(printf %s "$SDS_USER" | base64)"
H2="X-IPM-Password: $(printf %s "$SDS_PASS" | base64)"

# List subnets
curl -H "$H1" -H "$H2" "https://solidserver/rest/ip_block_subnet_list"

# Create a subnet (address is sent in hexadecimal; space identified by site_id or site_name)
curl -H "$H1" -H "$H2" -X POST \
  "https://solidserver/rest/ip_subnet_add?site_name=Default&subnet_addr=0a010100&subnet_prefix=24&subnet_name=Server-VLAN&add_flag=new_only"

# Find free addresses in a subnet
curl -H "$H1" -H "$H2" "https://solidserver/rpc/ip_find_free_address?subnet_id=123&max_find=1"

# Create a DNS zone (dns_name is the DNS server or SMART)
curl -H "$H1" -H "$H2" -X POST \
  "https://solidserver/rest/dns_zone_add?dns_name=ns1.corp&dnszone_name=corp.example.com&dnszone_type=master"
```

For subnet creation, parent selection (`subnet_level`, parent block) depends on the hierarchy; prefer the Terraform provider or `SOLIDserverRest` over hand-built calls.

## Automation

### Terraform

Provider `EfficientIP-Labs/solidserver` (1.1.27 as of December 2026; SOLIDserver 6.0.2+).

```hcl
terraform {
  required_providers {
    solidserver = { source = "EfficientIP-Labs/solidserver" }
  }
}

provider "solidserver" {
  host      = "solidserver.example.com"
  username  = var.eip_username   # or token ID with use_token = true
  password  = var.eip_password   # or token secret
  sslverify = true               # default; keep it on
}

resource "solidserver_ip_subnet" "server_vlan" {
  space          = "Default"
  block          = "corp-10-block"   # name of the parent block
  prefix_size    = 24
  name           = "Server-VLAN"
  gateway_offset = 1
}

resource "solidserver_dns_zone" "corp" {
  dnsserver = "ns1.corp"
  name      = "corp.example.com"
  type      = "master"
}
```

### Python

`SOLIDserverRest` (2.17.0 as of December 2026, SOLIDserver 7+) wraps the REST API; token authentication needs SOLIDserver 8.4+.

```python
from SOLIDserverRest import adv as sdsadv

sds = sdsadv.SDS(ip_address="solidserver.example.com")
sds.set_token_creds(keyid=TOKEN_ID, keysecret=TOKEN_SECRET)
sds.connect(method="token")
```

For Ansible, check Galaxy or EfficientIP support for a currently maintained collection before relying on module names.

### ServiceNow Integration

- Integration for IPAM request/fulfillment workflows (confirm the current connector with EfficientIP)
- IP allocation triggered by ServiceNow tickets
- Bi-directional sync between CMDB and SOLIDserver IPAM

## Migration from Infoblox

Migrate Infoblox NIOS data through export and SOLIDserver bulk import (ask EfficientIP about assisted tooling):

1. **Export from NIOS** -- WAPI bulk export or CSV export of networks, records, DHCP scopes
2. **Schema mapping** -- Map Infoblox extensible attributes to SOLIDserver custom fields
3. **Import** -- SOLIDserver bulk import from CSV/Excel
4. **DNS cutover** -- Update NS delegations and DHCP relay agents
5. **Validation** -- Compare resolution results and DHCP behavior

## Common Pitfalls

1. **Undersizing for DNS DDoS** -- DNS Guardian requires adequate hardware to absorb attack traffic. Size appliances for 10x normal QPS to handle volumetric attacks.

2. **Ignoring VLAN/VRF tracking** -- SOLIDserver can track VLAN-to-subnet mappings alongside IP addressing. Use this from Day 1 to maintain a single source of truth.

3. **Not leveraging DNS Blast** -- For high-QPS environments, DNS Blast on dedicated hardware significantly outperforms standard DNS. Evaluate hardware appliances for authoritative DNS at scale.

4. **Manual countermeasures only** -- DNS Guardian can trigger countermeasures automatically. Configure automatic response thresholds for common attacks to reduce MTTR.

5. **Skipping custom fields** -- SOLIDserver custom fields are essential for automation and reporting. Define a standard schema before initial data import.

## Official Vendor Sources
Cite and fetch only these domains for EfficientIP SOLIDserver; anything else needs owner vetting.
- Vendor: EfficientIP
- Domains: `efficientip.com`, `www.efficientip.com`, `github.com/EfficientIP-Labs`, `gitlab.com/efficientip`
- Key pages: https://efficientip.com/wp-content/uploads/2022/11/ds-SOLIDserver-DDI-EN-260710.pdf, https://efficientip.com/solutions/solidserver-api-for-it-automation/

## Post-Quantum Cryptography (PQC)

As of 2026-12, no EfficientIP SOLIDserver PQC statement or roadmap was found in this review (EfficientIP site searched 2026-12-05; the 2026 SOLIDserver DDI datasheet names no PQC, TLS version or FIPS detail). PQC is decided by the appliance's embedded TLS stack and DNS engines; treat it as classical until EfficientIP documents otherwise.

- **Always inventory the harvest-now-decrypt-later legs**: REST API and GUI HTTPS, SOLIDserver management/replication between appliances, and any DoT/DoH service. DNSSEC signing is authentication only (forgery later, no retroactive decryption).
- **Always keep API traffic on a management network** or behind a PQC-capable proxy/VPN, and run automation clients with OpenSSL 3.5+ (Python/Ansible inherit it).
- **Never expect PQC DNSSEC** -- SOLIDserver documents no ML-DSA-44 (algorithm 18) support; keep ECDSA P-256 and TSIG HMAC-SHA256+ for transfers. Ask the vendor for its PQC/CNSA 2.0 roadmap and FIPS status during procurement.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
