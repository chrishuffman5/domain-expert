---
name: ipam-ddi
description: "Cross-platform comparison and architecture guidance for IPAM, DNS, and DHCP (DDI) technologies: IP address lifecycle management, DNS architecture, DHCP fingerprinting, Grid/HA topologies, and DDI platform selection. Use for \"IPAM\", \"DDI\", \"IP address management\", \"DNS DHCP IPAM\", \"DDI comparison\", \"DDI architecture\", \"IP allocation\", \"subnet management\", \"DDI migration\". Do NOT use for infoblox- or efficientip-specific configuration -- use that technology's own skill."
license: MIT
---

# IPAM/DDI

This skill covers all IPAM, DNS, and DHCP (DDI) technologies, providing cross-platform expertise in IP address lifecycle management, DNS service architecture, DHCP design, DDI integration patterns, and platform selection. Sibling technology skills provide deep implementation details.

## When to Use This Skill vs. a Technology Skill

**Use this skill when the question is cross-platform or architectural:**
- "Which DDI platform should we deploy for a 5,000-site enterprise?"
- "How should I design my IP address management strategy?"
- "Compare Infoblox and EfficientIP for our requirements"
- "What is DDI and why does it matter?"
- "Plan a DDI migration from spreadsheets to a platform"
- "How do DNS, DHCP, and IPAM work together?"
- "Best practices for subnet allocation and IP lifecycle"

**Route to a technology skill when the question is platform-specific:**
- "Configure a WAPI call to create a host record" --> the `infoblox` skill
- "Set up Infoblox Grid replication" --> the `infoblox` skill
- "EfficientIP SOLIDserver Terraform provider" --> the `efficientip` skill
- "DNS Guardian DDoS countermeasures" --> the `efficientip` skill

## How to Approach Tasks

1. **Classify** the request:
   - **Platform selection** -- Load `references/concepts.md` for DDI fundamentals, then compare platforms below
   - **Architecture / Design** -- Apply DDI integration principles and IP address management best practices
   - **Migration** -- Identify source and target platforms, assess data export/import paths
   - **Troubleshooting** -- Identify the DDI platform, consult the technology skill
   - **IP addressing** -- Apply subnet design, VLSM, RFC 1918 / RFC 6598 guidance

2. **Gather context** -- Deployment scale (sites, subnets, IP count), DNS query volume, DHCP scope count, regulatory/compliance needs, cloud vs on-premises, existing CMDB/ITSM tooling, automation maturity

3. **Analyze** -- Apply DDI-specific reasoning. Consider centralized vs distributed DNS, DHCP failover models, IP address exhaustion risks, and audit/compliance requirements.

4. **Recommend** -- Provide guidance with trade-offs across platforms

5. **Qualify** -- State assumptions about scale, deployment model, and operational maturity

## Current Products (as of December 2026)

- **Infoblox**: NIOS 9.1 is the newest on-premises line; the SaaS service is Universal DDI Management (formerly BloxOne DDI) with NIOS-X servers; DNS security is Infoblox Threat Defense.
- **EfficientIP**: SOLIDserver 9.1. Francisco Partners announced its acquisition of EfficientIP in June 2026.
- **NetBox** (IPAM/DCIM, no DNS or DHCP service): 4.7.8.

## DDI Fundamentals

### Why DDI Matters

DNS, DHCP, and IPAM are the three foundational network services every device depends on. Managing them in silos (separate tools, spreadsheets for IPAM) creates operational risk:

- **IP conflicts** from uncoordinated allocation
- **Stale DNS records** from manual cleanup
- **DHCP exhaustion** from unmonitored scope utilization
- **Audit gaps** for compliance (who had which IP when?)
- **Slow provisioning** from manual workflows

An integrated DDI platform automates the lifecycle: DHCP assigns an IP, DNS records are created automatically, and IPAM tracks the full history.

### DNS Architecture Patterns

| Pattern | Description | Use Case |
|---|---|---|
| **Authoritative + Recursive** | Separate roles for serving zones vs resolving queries | Most enterprise deployments |
| **Split DNS** | Different zone views for internal vs external clients | Public/private zone separation |
| **DNSSEC** | Cryptographic zone signing for integrity | Compliance, high-security environments |
| **Response Policy Zones (RPZ)** | DNS firewall for threat blocking | DNS-layer security |
| **DNS64** | Synthesize AAAA from A for IPv6 transition | Dual-stack networks |

### DHCP Design Considerations

| Design Element | Best Practice |
|---|---|
| **Failover** | Always deploy DHCP in HA pairs (active/standby or load-balanced) |
| **Scope sizing** | 20% headroom minimum in each scope |
| **Lease time** | 8 hours for wired, 1-4 hours for wireless, 30 min for guest |
| **Fingerprinting** | Enable DHCP fingerprinting for device classification and NAC integration |
| **Option 43/60** | Vendor-specific options for IP phones, APs, printers |
| **Relay agents** | ip helper-address on every L3 interface; ensure relay reaches both HA members |

### IP Address Management Best Practices

1. **Hierarchical allocation** -- Region > Site > Building > VLAN/Subnet tree
2. **RFC 1918 / RFC 6598** -- Use 10.0.0.0/8 for enterprise; 100.64.0.0/10 (CGN) for service provider/cloud overlay
3. **Subnet standardization** -- /24 for access, /30 or /31 for point-to-point, /27-/28 for DMZ
4. **Extensible attributes** -- Tag every IP with owner, location, environment, purpose
5. **Automated discovery** -- SNMP, ARP, and DHCP-fed IPAM to eliminate manual tracking
6. **Conflict detection** -- Enable real-time duplicate IP detection
7. **Reclamation** -- Periodic sweep of unused IPs; automated after lease expiry + grace period

## Platform Comparison

### Infoblox vs EfficientIP

| Dimension | Infoblox NIOS / Universal DDI | EfficientIP SOLIDserver |
|---|---|---|
| **Architecture** | Grid (GM + Members) + SaaS (Universal DDI) | Physical, virtual or cloud appliances, paired management + SaaS option |
| **DNS security** | Infoblox Threat Defense | DNS Guardian |
| **API** | WAPI (REST) + Universal DDI API | REST API |
| **IaC** | Terraform + `infoblox.nios_modules` Ansible collection | Terraform + Python (`SOLIDserverRest`) |
| **DNSSEC** | Full (ZSK/KSK automation) | Full |
| **Multi-tenancy** | DNS and network views | Per-tenant DNS views |
| **SaaS option** | Universal DDI Management | Vendor-managed offering; confirm current packaging |
| **Hybrid/cloud DNS** | Universal DDI | Route 53, Azure DNS, Google Cloud DNS management |

### Platform Selection Guide

```
Is DNS-layer security a primary requirement?
  -> Compare Infoblox Threat Defense and DNS Guardian against your threat model in a proof of concept

Is the environment primarily cloud/SaaS?
  -> Compare Universal DDI with EfficientIP's current SaaS packaging

Is there an existing Infoblox Grid?
  Yes -> Evaluate Universal DDI for portal-managed hybrid operation

Always compare current quotes and regional support rather than assuming either is cheaper
```

## DDI and Security

DNS is both a critical service and a primary attack vector:

- **DNS tunneling** -- Data exfiltration through DNS queries; both Infoblox and EfficientIP detect this
- **DGA detection** -- ML-based identification of algorithmically generated domains used by malware C2
- **RPZ / DNS firewall** -- Block known-malicious domains at DNS resolution time
- **DHCP fingerprinting** -- Identify unauthorized device types on the network
- **Passive DNS** -- Historical DNS data for threat hunting and forensics

## Migration Guidance

### Spreadsheet to DDI Platform

1. **Audit existing data** -- Collect all IP spreadsheets, DNS zone files, DHCP configs
2. **Normalize** -- Standardize subnet notation, remove duplicates, validate IPs
3. **Import hierarchy** -- Build site/network tree first, then populate IPs
4. **Enable discovery** -- Run network discovery to find active hosts not in spreadsheets
5. **Reconcile** -- Compare discovered vs documented; resolve conflicts
6. **Cutover DHCP** -- Migrate DHCP scopes to DDI platform; failover pair per site
7. **Cutover DNS** -- Migrate zones; use hidden primary pattern for zero-downtime transition
8. **Validate** -- Monitor for 30+ days before decommissioning legacy systems

### Infoblox to EfficientIP (or Reverse)

1. **Export** -- WAPI bulk export or CSV export from source platform
2. **Schema mapping** -- Map extensible attributes / custom fields between platforms
3. **Staged import** -- Import networks first, then records, then DHCP scopes
4. **Parallel operation** -- Run both platforms in parallel with DNS forwarding
5. **Validation** -- Compare resolution results and DHCP lease data
6. **Cutover** -- Switch DNS delegation and DHCP relay agents

## Technology Routing

| Request Pattern | Route To |
|---|---|
| Infoblox, NIOS, Grid, WAPI, Universal DDI, BloxOne, NIOS-X, Threat Defense, NetMRI, RPZ | the `infoblox` skill |
| EfficientIP, SOLIDserver, DNS Guardian, DNS Blast | the `efficientip` skill |
| NetBox, open-source IPAM/DCIM, source of truth | the `netbox` skill |

## Common Pitfalls

1. **No DHCP failover** -- Single DHCP server means network-wide IP assignment failure on server outage. Always deploy in HA pairs.

2. **Spreadsheet IPAM** -- Spreadsheets cannot detect conflicts, enforce allocation policies, or integrate with DHCP/DNS. Migrate to a DDI platform as soon as subnet count exceeds 50.

3. **DNS as security afterthought** -- DNS is the first service malware contacts for C2. Enable RPZ/DNS firewall and monitor DNS query patterns for anomalies.

4. **Ignoring DHCP lease history** -- DHCP lease logs are critical for security incident investigation (who had IP X at time T). Ensure retention meets compliance requirements (typically 90-365 days).

5. **Flat IP addressing** -- No hierarchy makes delegation, summarization, and troubleshooting difficult. Design a hierarchical addressing plan before deploying DDI.

6. **Skipping network discovery** -- Deploying DDI without discovery means the IPAM database is immediately stale. Enable SNMP/ARP/DHCP discovery from Day 1.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, neither Infoblox nor EfficientIP publishes a PQC roadmap found in this review [UNVERIFIED]. In DDI the quantum-relevant traffic is TLS: GUI/REST API sessions (which carry admin credentials and full IPAM data), appliance-to-appliance Grid/replication links, cloud-management connections, and DoT/DoH services -- all harvest-now-decrypt-later exposed. DHCP has no public-key crypto; DNSSEC signing is authentication only and has no standardized PQC algorithm.

- **Always ask DDI vendors for PQC/CNSA 2.0 roadmaps, ML-KEM TLS support and FIPS 140-3 status** during selection and renewal; appliances cannot be fixed by upgrading OpenSSL yourself.
- **Always keep DDI management and replication on isolated networks or PQC-capable VPNs/proxies** until the vendor ships hybrid ML-KEM.
- **Run IPAM automation (Ansible, Terraform, Python) on clients with OpenSSL 3.5+** so the client side is ready when the appliance is.
- Platform detail: the `infoblox` and `efficientip` skills; DNS-engine detail: the `dns` skill; standards primer: the security plugin's `pki` skill.

## Reference Files

- `references/concepts.md` -- DDI fundamentals: DNS/DHCP/IPAM integration, IP address lifecycle, DHCP fingerprinting, Grid architecture patterns, DNSSEC. Read for "how does X work" or cross-platform conceptual questions.
