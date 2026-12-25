---
name: infoblox
description: "Expert coverage of Infoblox DDI: NIOS Grid architecture, WAPI REST API, DNS/DHCP/IPAM service management, Universal DDI (formerly BloxOne DDI) with NIOS-X servers, Threat Defense, RPZ, DNSSEC, DHCP fingerprinting and NetMRI. Use for \"Infoblox\", \"NIOS\", \"Grid Master\", \"WAPI\", \"BloxOne\", \"Threat Defense\", \"RPZ\", \"NetMRI\", \"Infoblox API\", \"Grid Member\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `ipam-ddi` skill."
license: MIT
---

# Infoblox

This skill covers Infoblox DDI: the on-premises NIOS Grid and the SaaS-managed Universal DDI.

**Current products (as of December 2026):**
- **NIOS 9.1** is the newest NIOS release line (WAPI 2.14 on 9.1.0). NIOS 9.0.6 (WAPI 2.13.6) is the minimum that current Infoblox Terraform providers support. Confirm the newest maintenance release on the Support portal; do not assume one.
- **Infoblox Universal DDI Management** is the SaaS DDI service (formerly BloxOne DDI), managed in the **Infoblox Portal**, with **NIOS-X** servers (virtual or physical) or **NIOS-X as a Service** delivering DNS/DHCP.
- **Infoblox Threat Defense** is the DNS security product (formerly BloxOne Threat Defense). Universal Asset Insights is the asset-discovery member of the Universal DDI suite.

Sources: https://www.infoblox.com/products/universal-ddi/, https://github.com/infobloxopen/terraform-provider-nios, https://github.com/infobloxopen/infoblox-ansible

Areas of expertise include:

- NIOS Grid architecture: Grid Master (GM), Grid Master Candidate (GMC), Grid Members, Reporting Members
- DDI services: Authoritative/Recursive DNS, DHCP v4/v6, IPAM with extensible attributes
- WAPI (REST API): Authentication, CRUD operations, next-available-IP, bulk operations, paging
- Universal DDI: Infoblox Portal, NIOS-X servers, portal-managed NIOS Grids
- Threat Defense: RPZ, DGA detection, DNS tunneling detection
- DNSSEC: Zone signing, ZSK/KSK rollover, NSEC/NSEC3
- DHCP fingerprinting: Device classification, NAC integration
- NetMRI: Network change and configuration management, compliance checking
- Automation: Terraform (`infobloxopen` providers), Ansible (`infoblox.nios_modules`)

## How to Approach Tasks

1. **Classify** the request:
   - **Grid design** -- Load `references/architecture.md` for Grid topology, replication, and HA
   - **API / Automation** -- Apply WAPI patterns and IaC guidance below
   - **DNS configuration** -- Zone management, RPZ, DNSSEC, views, forwarders
   - **DHCP configuration** -- Scopes, failover pairs, fixed addresses, fingerprinting
   - **IPAM operations** -- Subnet allocation, next-available-IP, extensible attributes, discovery
   - **Security** -- Threat Defense, RPZ, DNS tunneling detection
   - **Troubleshooting** -- Grid replication, DNS resolution, DHCP lease issues

2. **Identify platform** -- Determine if NIOS (on-prem Grid) or Universal DDI (SaaS; still called BloxOne in many environments). If unclear, ask. API and management workflows differ significantly.

3. **Load context** -- Read `references/architecture.md` for deep Grid, WAPI, and Universal DDI knowledge.

4. **Analyze** -- Apply Infoblox-specific reasoning, not generic DNS/DHCP advice.

5. **Recommend** -- Provide actionable guidance with WAPI calls, CLI commands, or configuration steps.

6. **Verify** -- Suggest validation steps (WAPI queries, Grid Manager checks, DNS lookups).

## NIOS Grid Architecture

### Grid Components

| Component | Role | HA Model |
|---|---|---|
| **Grid Master (GM)** | Authoritative management node; hosts GUI, WAPI, master database | An operator promotes a GMC (Grid Master Candidate) if the GM fails |
| **Grid Members** | Distributed DNS/DHCP/IPAM service nodes | Multiple members per site; DHCP failover pairs |
| **Reporting Members** | Analytics, log aggregation, compliance reports | Dedicated nodes offload reporting workload |
| **vNIOS** | Virtual appliance (VMware, KVM, Hyper-V, AWS, Azure, GCP) | Same Grid role as physical; lower throughput |

### Grid Replication

- All configuration changes made on GM replicate to all Members automatically
- **Database-level replication** (not DNS zone transfer) -- ensures exact configuration parity across all Members
- **Delta replication** for incremental changes; full sync when a Member first joins the Grid
- Replication is encrypted; uses proprietary Grid protocol over TCP

### Appliance Sizing

Size physical and virtual NIOS appliances from the current Infoblox datasheets for the exact model and licensed services. Do not quote query or lease rates from memory.

### Grid Master Failover

GMC promotion is a manual action: connect to the candidate and run `set promote_master`, then confirm members reconnect. Script alerts and a runbook; do not assume automatic failover. Source: https://docs.infoblox.com/space/nios91x/2397407075

## DDI Services

### DNS

- **Authoritative DNS** -- Primary and secondary zones; BIND-compatible zone format
- **Recursive/Caching DNS** -- Recursive resolution with configurable forwarders
- **DNSSEC** -- Zone signing with NSEC or NSEC3 (use 0 extra iterations and no salt, RFC 9276); ZSK/KSK rollover; upstream validation
- **Response Policy Zones (RPZ)** -- DNS firewall; intercept and rewrite responses
  - Sources: Infoblox threat feeds, custom RPZ zones, external DNSBL feeds
  - Actions: NXDOMAIN (block), NODATA, wildcard redirect, passthru (whitelist)
- **DNS64** -- IPv6 transition; synthesize AAAA records for IPv4-only destinations
- **Split DNS** -- Different zone views for internal vs external clients
- **Scavenging** -- Automatic cleanup of stale DNS resource records

### DHCP

- **DHCP v4 and v6** -- ISC DHCPd-based; full scope/pool management
- **DHCP Fingerprinting** -- Identify device type from DHCP option patterns; tag leases with device class (Windows, iPhone, Cisco IP phone, printer)
- **Failover Pairs** -- DHCP failover between two Grid Members (ISC DHCP failover; load balancing follows RFC 3074)
- **Lease History** -- Full audit trail of IP-to-MAC bindings; query by IP, MAC, or time range
- **Fixed Addresses** -- MAC-to-IP reservations; can trigger DNS record creation automatically
- **Network Discovery** -- Integrates DHCP lease data with IPAM to automatically update IP records

### IPAM

- **Hierarchical IP Space** -- Networks organized by container/network/range hierarchy
- **Subnet Management** -- Allocate, split, merge subnets; track utilization per subnet
- **IP Address Tracking** -- Record owner, location, device, purpose, and custom extensible attributes per IP
- **Automated Sync** -- DHCP lease data, DNS records, and router ARP tables automatically populate IPAM
- **Conflict Detection** -- Real-time detection of duplicate IPs and overlapping ranges
- **Network Discovery** -- SNMP-based discovery of active hosts; imports into IPAM
- **Extensible Attributes (EAs)** -- Custom metadata fields on any IPAM object; supports automation workflows

## WAPI (REST API)

### Basics

- **Authentication** -- HTTP Basic Auth or session cookie; HTTPS only
- **Base URL**: `https://<grid-master>/wapi/v<version>/`
- **Version**: WAPI 2.13.6 (NIOS 9.0.6), WAPI 2.14 (NIOS 9.1.0). On 2.14, create/update can return `{_ref, uuid}` instead of a bare `_ref` string
- **Response format**: JSON
- **Paging**: `_paging=1`, `_max_results` and `_return_as_object=1`; follow `next_page_id` with `_page_id`

### Common Operations

```bash
# Get all networks
curl -u admin:"$WAPI_PASSWORD" "https://gm.example.com/wapi/v2.13.6/network"

# Create a host record (A + PTR)
curl -u admin:"$WAPI_PASSWORD" -X POST \
  "https://gm.example.com/wapi/v2.13.6/record:host" \
  -H "Content-Type: application/json" \
  -d '{"name":"server01.corp.example.com","ipv4addrs":[{"ipv4addr":"10.1.1.50"}]}'

# Create host with next available IP
curl -u admin:"$WAPI_PASSWORD" -X POST \
  "https://gm.example.com/wapi/v2.13.6/record:host" \
  -H "Content-Type: application/json" \
  -d '{"name":"server02.corp.example.com","ipv4addrs":[{"ipv4addr":"func:nextavailableip:10.1.1.0/24"}]}'

# Search leases by MAC address
curl -u admin:"$WAPI_PASSWORD" \
  "https://gm.example.com/wapi/v2.13.6/lease?hardware=aa:bb:cc:dd:ee:ff"

# Get next available IP in a subnet (function call)
curl -u admin:"$WAPI_PASSWORD" -X POST -H "Content-Type: application/json" \
  "https://gm.example.com/wapi/v2.13.6/network/ZG5z...?_function=next_available_ip" \
  -d '{"num":1}'

# Update extensible attributes on a network
curl -u admin:"$WAPI_PASSWORD" -X PUT \
  "https://gm.example.com/wapi/v2.13.6/network/ZG5z..." \
  -H "Content-Type: application/json" \
  -d '{"extattrs":{"Site":{"value":"NYC-HQ"},"Environment":{"value":"Production"}}}'

# Delete a record (by _ref)
curl -u admin:"$WAPI_PASSWORD" -X DELETE \
  "https://gm.example.com/wapi/v2.13.6/record:host/ZG5z..."

# Search by extensible attribute (prefix the name with *)
curl -u admin:"$WAPI_PASSWORD" "https://gm.example.com/wapi/v2.13.6/network?*Site=NYC-HQ"

# Search with regex
curl -u admin:"$WAPI_PASSWORD" \
  "https://gm.example.com/wapi/v2.13.6/record:host?name~=server.*corp.example.com"
```

### WAPI Object Model

| Object | Description |
|---|---|
| `network` | IP subnet (CIDR) |
| `networkcontainer` | Container grouping networks hierarchically |
| `record:host` | Host record (A + PTR combined) |
| `record:a` | A record |
| `record:aaaa` | AAAA record |
| `record:ptr` | PTR record |
| `record:cname` | CNAME record |
| `fixedaddress` | DHCP reservation (MAC-to-IP) |
| `range` | DHCP scope/range |
| `lease` | Active DHCP lease |
| `zone_auth` | Authoritative DNS zone |
| `view` | DNS view (for split DNS) |
| `member` | Grid Member |
| `grid` | Grid configuration |

### WAPI Best Practices

1. **Use `_return_fields`** -- Request only needed fields to reduce response size and latency
2. **Use `_max_results`** -- Set explicit limits; default may truncate large result sets
3. **Use `func:nextavailableip`** -- Atomic next-available-IP allocation prevents race conditions
4. **Use extensible attributes** -- Tag all objects with metadata for automation and reporting
5. **Use `_return_as_object=1`** -- Wraps results in an object (needed for paging)
6. **Verify TLS** -- install a CA-issued certificate; never pass `curl -k` or disable verification in production
7. **Batch with CSV import** -- For bulk operations (1000+ records), use CSV import job rather than individual API calls

## Universal DDI (SaaS)

### Architecture

- Management plane hosted by Infoblox in the Infoblox Portal
- DNS/DHCP run on **NIOS-X** servers (virtual or physical) or **NIOS-X as a Service**
- Existing NIOS Grids can be connected to the Portal; automation can reach them through the Portal (WAPI passthrough)

### Universal DDI API

- REST at `https://csp.infoblox.com/api/ddi/v1/`
- API key in the header `Authorization: Token <key>`
- Different API surface from WAPI. Official Go SDK: `universal-ddi-go-client`, successor to `bloxone-go-client` (same API, new module path)

## Infoblox Threat Defense

- **DNS-layer security** -- Blocks malicious domains at DNS resolution time (RPZ)
- **Threat feeds** -- Infoblox curated intelligence: malware, ransomware C2, data exfiltration domains
- **DGA Detection** -- Identification of algorithmically generated domain names
- **DNS tunneling detection** -- Analysis of DNS query patterns for covert channels
- **Lookalike domain detection** -- Homograph and typosquatting identification for brand protection
- Managed from the Infoblox Portal; integrates with SIEM and SOAR platforms

## NetMRI

Infoblox NetMRI provides network automation and change management:

- **Device discovery and inventory** -- SNMP-based; vendor-agnostic
- **Configuration backup** -- Scheduled capture of device configurations; diff comparison
- **Compliance checking** -- Policy rules evaluated against device configs; automated remediation
- **Change automation** -- Script execution across device fleet; Perl/Python and CCS scripting
- Positioned as part of Infoblox's broader network automation portfolio

## Automation (IaC)

### Terraform

Pick the provider deliberately (as of December 2026):

| Provider | Use |
|---|---|
| `infobloxopen/nios` 2.x | NIOS 9.1.0+ (WAPI 2.14); resources identified by UUID |
| `infobloxopen/nios` 1.x | NIOS 9.0.6+; resources identified by `_ref` |
| `infobloxopen/infoblox` 3.0.0-beta | New single provider for NIOS and Universal DDI; beta, GA planned January 2027 |
| `infobloxopen/infoblox` 2.x | Legacy provider (latest 2.13.0); plan migration |

```hcl
terraform {
  required_providers {
    nios = { source = "infobloxopen/nios", version = "1.2.1" }
  }
}

provider "nios" {
  nios_host_url = "https://gm.example.com"
  nios_username = var.ib_username
  nios_password = var.ib_password
  ssl_verify    = true   # defaults to false
}

resource "nios_ip_allocation" "server" {
  name              = "server03.corp.example.com"
  view              = "default"
  configure_for_dns = true
  ipv4addrs         = [{ ipv4addr = "10.1.1.110" }]
}
```

Run `terraform refresh` when moving from `nios` 1.x to 2.x so state picks up UUIDs. The legacy provider's `sslmode` also defaults to skipping certificate verification; check it.

### Ansible

`infoblox.nios_modules` (1.10.0 adds NIOS 9.1.0 / WAPI 2.14 support; works with NIOS 9.0.x and 9.1.x).

```yaml
- name: Create host record with next available IP
  infoblox.nios_modules.nios_host_record:
    name: server04.corp.example.com
    ipv4:
      - address: {nios_next_ip: 10.1.1.0/24}
    state: present
    provider:
      host: "{{ nios_host }}"
      username: "{{ nios_user }}"
      password: "{{ nios_pass }}"
```

## Common Pitfalls

1. **No Grid Master Candidate** -- Running without a GMC means Grid Master failure is a management-plane outage. Always deploy a GMC for production Grids.

2. **WAPI version mismatch** -- Using an older WAPI version may miss newer object types or fields. Always query the Grid for supported WAPI version and use the latest available.

3. **Ignoring extensible attributes** -- EAs are the foundation of Infoblox automation and reporting. Define a standard EA schema (Site, Environment, Owner, Application) from Day 1.

4. **DHCP failover without monitoring** -- Failover pairs need monitoring for split-brain conditions. Monitor Grid Manager health dashboard and set alerts for failover state changes.

5. **RPZ without testing** -- RPZ rules can block legitimate domains (false positives). Deploy in passthru/log mode first, analyze for 2-4 weeks, then switch to blocking.

6. **Network discovery disabled** -- Without SNMP/ARP discovery, IPAM records drift from reality. Enable discovery on all Grid Members with local subnet visibility.

7. **Not using func:nextavailableip** -- Manually selecting IPs via API creates race conditions in automation pipelines. Always use `func:nextavailableip` for automated allocation.

8. **Universal DDI vs NIOS API confusion** -- The Universal DDI API and NIOS WAPI are different APIs. Ensure automation code targets the correct platform.

## Official Vendor Sources
Cite and fetch only these domains for Infoblox; anything else needs owner vetting.
- Vendor: Infoblox
- Domains: `docs.infoblox.com`, `devdocs.infoblox.com`, `www.infoblox.com`, `github.com/infobloxopen`
- Key pages: https://docs.infoblox.com/space/nios90/280266998/SSL+and+TLS+Protocols, https://docs.infoblox.com/space/nios91x/2397471417/set+ssl_tls_protocols, https://docs.infoblox.com/download/attachments/15433773/Infoblox%20NIOS%20WAPI%209.x%20Reference%20Guide.pdf

## Post-Quantum Cryptography (PQC)

As of 2026-12, no Infoblox NIOS or Universal DDI PQC statement or roadmap was found in this review [UNVERIFIED -- docs.infoblox.com searched 2026-12-05 with no PQC hit, but its pages render client-side and could not be read; check current NIOS release notes]. PQC on Infoblox is decided by the appliance's embedded TLS stack and DNS engine (NIOS DNS is BIND-derived), so treat it as classical until Infoblox documents otherwise.

- **Always inventory the HNDL legs**: Grid communication (VPN between members and Grid Master), GUI/WAPI HTTPS, DoT/DoH if enabled, and Infoblox Portal (csp.infoblox.com) connections. These are harvest-now-decrypt-later exposed; DNSSEC signing is authentication only.
- **Always front WAPI/GUI access with a PQ-capable path** (management VLAN, a PQC-capable reverse proxy or VPN -- see the `nginx`, `haproxy`, `ipsec` skills) and run automation from clients with OpenSSL 3.5+; never use `curl -k` in production.
- **Never expect PQC DNSSEC** -- keep ECDSA P-256 (or RSA where required), use TSIG HMAC-SHA256+ for transfers (symmetric, fine), and ask Infoblox for its PQC/CNSA 2.0 roadmap during renewals.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge:

- `references/encryption.md` -- NIOS/WAPI TLS settings, HSM objects, Grid and cloud transport, PQ status, actions, sources.
- `references/architecture.md` -- NIOS Grid internals, WAPI object model, Universal DDI architecture, Threat Defense, NetMRI. Read for "how does X work" questions.
