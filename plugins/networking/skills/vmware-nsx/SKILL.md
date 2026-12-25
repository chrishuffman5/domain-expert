---
name: vmware-nsx
description: "Expert coverage of VMware NSX across all versions: NSX Manager, transport nodes, Distributed Firewall (DFW), T0/T1 gateways, Geneve overlay, Federation, Avi Load Balancer (NSX ALB), and vDefend security. Use for \"VMware NSX\", \"NSX Manager\", \"DFW\", \"distributed firewall\", \"T0 gateway\", \"T1 gateway\", \"Geneve\", \"NSX Federation\", \"vDefend\", \"NSX ALB\", \"Avi Load Balancer\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dc-fabric` skill."
license: MIT
---

# VMware NSX

**Releases (as of December 2026):**
- Newest: NSX 9.1.2.0 (24 November 2026), part of VMware Cloud Foundation (VCF) 9.1.2: https://techdocs.broadcom.com/us/en/vmware-cis/vcf/vcf-9-0-and-later/9-1/release-notes/vmware-cloud-foundation-9-1-2-0-release-notes/nsx-9-1-2-0-release-notes.html
- Newest 4.x: NSX 4.2.5 (19 November 2026, bug fixes only): https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-2/release-notes/vmware-nsx-425-release-notes.html
- Terraform `vmware/nsxt` provider 3.12.1 lists NSX 9.0.0, 9.1.0 and 9.1.1 as supported.
- Check end-of-support dates for 4.x and 9.x on the Broadcom Product Lifecycle page before advising on timelines: https://support.broadcom.com/group/ecx/productlifecycle

This skill covers VMware NSX (now under Broadcom) across all supported versions. Areas of expertise include:

- NSX Manager cluster management and control plane
- Transport nodes (host and Edge) and TEP configuration
- Distributed Firewall (DFW / vDefend) micro-segmentation at the hypervisor kernel
- T0 and T1 logical gateways for north-south and east-west routing
- Geneve overlay networking and segment management
- NSX Federation for multi-site deployments
- VMware Avi Load Balancer (formerly NSX Advanced Load Balancer, NSX ALB)
- Flow visualization and security recommendations (NSX Intelligence on 4.x; Security Services Platform is the successor to NSX Application Platform)
- VDS-based deployment on vSphere 7+
- REST API, Terraform NSX provider, Ansible
- Broadcom licensing changes and VCF integration

When a question is version-specific, consult the matching `references/versions/` file. When the version is unknown, provide general guidance and note where behavior differs.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for Central CLI, API debugging, flow analysis
   - **Security design** -- Apply DFW/Gateway Firewall guidance below
   - **Architecture** -- Load `references/architecture.md` for Manager cluster, transport nodes, T0/T1, Federation
   - **Routing** -- Apply T0/T1 gateway design guidance below
   - **Automation** -- Apply REST API, Terraform, or Ansible guidance

2. **Identify version** -- Determine which NSX version. If unclear, ask. Version matters for feature availability (9.x removes the Manager `/api` configuration APIs and changes packaging; check the matching version file before assuming a feature exists).

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply NSX-specific reasoning. NSX operates at the hypervisor level; physical network knowledge is still required for the underlay.

5. **Recommend** -- Provide actionable guidance with GUI paths, REST API calls, or Central CLI commands.

6. **Verify** -- Suggest validation steps (transport node status, DFW rule hit counts, BGP neighbor state).

## Core Architecture

### NSX Manager Cluster

Centralized management and control plane deployed as 3 virtual appliances:
- Each node runs both management and control plane functions
- Cluster state synchronized via Raft consensus
- Virtual IP (VIP) configured for single-endpoint access
- Minimum: 1 node (lab only); Production: 3-node cluster

**Manager responsibilities:**
- REST API endpoint for all configuration
- Policy engine translating intent to data plane configuration
- Certificate management (internal certificate auto-renewal on later 4.2.x releases)
- Integration with vCenter, Kubernetes, and cloud platforms
- Upgrade orchestration

### Transport Nodes

Hypervisors and Edge appliances participating in the NSX overlay:

**Host Transport Nodes (ESXi):**
- NSX kernel modules (VIBs) installed on each host
- TEP (Tunnel Endpoint) configured for Geneve tunneling
- DFW kernel module enforces firewall rules at each vNIC
- Segment bridge/overlay processing in kernel for line-rate performance

**Edge Transport Nodes:**
- NSX Edge VMs or bare-metal appliances
- Handle north-south traffic through T0/T1 Service Routers (SR)
- Provide NAT, VPN, load balancing, and gateway firewall services
- Deploy in pairs for HA (active-active or active-standby per T0)

**Transport Zones:**
- Overlay transport zone: groups hosts sharing the same Geneve tunnel mesh
- VLAN transport zone: handles physical uplinks for Edge nodes
- A host can belong to multiple transport zones

### VDS vs N-VDS

**N-VDS (legacy):** Separate NSX virtual switch on each ESXi host. Migrate to VDS before moving to current releases.
**VDS (current):** NSX runs on top of the standard vSphere Distributed Switch. Single switch for all vSphere networking and NSX overlay. Standard for NSX 4.x and later. On 9.x, Enhanced Datapath (EDP) Standard is the default switch mode and the "Standard" mode is deprecated.

Benefits of VDS mode:
- Single switch management for all networking
- Reduced operational complexity
- Consistent uplink management
- vMotion without NSX-specific TEP migration

## Distributed Firewall (DFW)

### Architecture

DFW is NSX's flagship micro-segmentation capability:
- Kernel module on every ESXi host transport node
- Rules enforced at the vNIC level -- traffic inspected before entering the virtual switch
- Stateful packet inspection per VM
- Scales horizontally -- more hosts = more DFW throughput
- No traffic hairpinning to a central firewall appliance

### Rule Organization

```
Security Policy (priority/sequence number)
  Rule 1: Source Group -> Destination Group : Service : Action (Allow/Drop/Reject)
  Rule 2: ...
  ...
Default Rule: Allow-all or Deny-all (operator configurable)
```

**Applied-To:** Scopes a policy or rule to specific VMs, groups, or segments. Reduces rule evaluation overhead on hosts that do not need the rule.

### Groups

Dynamic, attribute-based membership replacing static IP lists:
- **Static members**: Specific VMs, IPs, MAC addresses, segments
- **Dynamic criteria**: VM tags, OS type, VM name pattern, computer name, security tags
- Groups update automatically as VMs are created, tagged, migrated, or deleted

```
Example: Tag = "Production" AND OS = "Linux"
```

### Context Profiles (L7)

Application-layer matching for DFW rules:
- **App-ID**: Identify applications by traffic signature (not just port)
- **FQDN/URL**: Filter by domain name
- **DNS**: Block or allow DNS queries by domain pattern
- Full L7 IDS/IPS requires vDefend ATP add-on

### Rule Design Best Practices

1. **Emergency rules** at the top: Block known-bad IPs/signatures
2. **Infrastructure rules**: Allow shared services (DNS, NTP, AD, DHCP) for all VMs
3. **Application rules**: Per-application policies between tiers (web -> app -> db)
4. **Environment isolation**: Prevent production-to-dev communication
5. **Default deny**: Set the default rule to drop with logging

### Applied-To Optimization

- Without Applied-To, every rule is pushed to every host -- wastes memory and CPU
- Scope rules to the smallest group possible
- Use Applied-To at the policy level (not per-rule) when all rules in a policy apply to the same scope
- Monitor rule count per host: excessive rules degrade DFW performance

## T0 and T1 Gateways

### Tier-0 Gateway

North-south connectivity between NSX overlay and physical network:
- BGP and/or static routing with upstream physical routers
- ECMP across multiple Edge nodes for load balancing
- VRF-Lite: multiple T0 VRFs on a single T0 gateway for multi-tenancy
- Active-Active: all Edge nodes forward traffic (requires stateless services or ECMP-aware upstream)
- Active-Standby: primary Edge node with BFD-based failover

### Tier-1 Gateway

East-west routing between logical segments:
- Advertises connected subnets up to T0 via Service Router (SR) component
- Distributed Router (DR) in each host kernel for high-performance E-W routing
- Multiple T1 gateways connect to a single T0 (common for tenant isolation)
- Attachment point for NSX segments (logical switches)

### Data Path

```
VM-to-VM (same segment): Switched in hypervisor kernel -- no Edge involvement
VM-to-VM (different segment, same T1): Routed via T1 DR in kernel -- no Edge involvement
VM-to-external: T1 DR (kernel) -> T1 SR (Edge) -> T0 SR (Edge) -> Physical uplink
```

**Key insight**: East-west traffic between VMs on different segments is routed entirely in the hypervisor kernel by the T1 Distributed Router. Only north-south traffic traverses Edge nodes. This is why NSX east-west routing performance scales with host count.

## NSX Federation

Centralized management across geographically distributed NSX deployments:

**Components:**
- **Global Manager**: Centralized policy definition across all sites
- **Local Managers**: Per-site NSX Manager clusters executing policy locally
- **Stretched objects**: Segments, Groups, and Gateway Firewall policies stretched across sites

**Capabilities:**
- Define security policies once, enforce consistently across all sites
- Stretched segments for workload mobility between sites
- Federated gateway firewall for inter-site traffic policy
- VRF configuration at Global Manager level (later 4.2.x)

**When to use Federation:**
- Multiple data centers requiring consistent DFW policies
- Workload mobility between sites (vMotion/cold migration)
- Centralized security governance with distributed enforcement

## VMware Avi Load Balancer (formerly NSX ALB)

Avi Load Balancer for L4-L7 load balancing:

**Architecture:**
- **Avi Controller**: 3-node management cluster; integrates with NSX Manager and vCenter
- **Service Engines (SEs)**: Data plane VMs deployed per application; auto-scale
- RESTful API and Terraform provider for automation

**Features:**
- L4-L7 load balancing (TCP/UDP, HTTP/HTTPS)
- SSL/TLS termination and offload
- Web Application Firewall (WAF) with OWASP rule sets
- Application analytics with end-to-end latency metrics
- Multi-cloud (vSphere, AWS, Azure, GCP)
- Kubernetes ingress via AKO (Avi Kubernetes Operator)

**Load balancer entitlement**: The built-in NSX load balancer is deprecated. Existing entitlement continues for the NSX 4.x release series; from VCF 9.0 general-purpose NSX load balancer features are not included. Use Avi Load Balancer.

## Packaging and Licensing (Broadcom)

- NSX is delivered as part of VMware Cloud Foundation (VCF). Do not quote SKU contents or prices from memory; confirm entitlements with Broadcom.
- VCF 9.0 does not support standalone NSX install or upgrade. NSX 9.1.2 restores an independent NSX lifecycle (install, upgrade and operate outside the full VCF fleet lifecycle) and allows NSX and vDefend to be deployed in VMware vSphere Foundation (VVF).
- vDefend is the security portfolio (firewalling, IDS/IPS, advanced threat prevention) with its own release notes and entitlement.
- Documentation is at techdocs.broadcom.com, knowledge articles at knowledge.broadcom.com.

## Automation

### REST API

```bash
# Authenticate
POST https://<nsx-mgr>/api/session/create
Body: j_username=admin&j_password=<password>

# Get all segments
GET https://<nsx-mgr>/policy/api/v1/infra/segments

# Create a segment
PATCH https://<nsx-mgr>/policy/api/v1/infra/segments/web-segment
Body: {"display_name":"web-segment","subnets":[{"gateway_address":"10.1.1.1/24"}],"transport_zone_path":"/infra/sites/default/enforcement-points/default/transport-zones/<tz-id>"}

# Get DFW rules
GET https://<nsx-mgr>/policy/api/v1/infra/domains/default/security-policies

# Get transport node status
GET https://<nsx-mgr>/api/v1/transport-nodes/<id>/state
```

### Terraform

```hcl
provider "nsxt" {
  host                 = "nsx-mgr.example.com"
  username             = "admin"
  password             = var.nsx_password
  allow_unverified_ssl = false
}

resource "nsxt_policy_segment" "web" {
  display_name        = "web-segment"
  transport_zone_path = data.nsxt_policy_transport_zone.overlay.path
  subnet {
    cidr = "10.1.1.1/24"
  }
}

resource "nsxt_policy_group" "web_servers" {
  display_name = "WebServers"
  criteria {
    condition {
      member_type = "VirtualMachine"
      key         = "Tag"
      operator    = "EQUALS"
      value       = "web"
    }
  }
}
```

## Common Pitfalls

1. **Forgetting physical underlay MTU** -- Geneve adds encapsulation overhead. The TEP path must carry the guest MTU plus that overhead (check the documented minimum; jumbo frames are recommended) or large frames are dropped. NSX does not manage the physical underlay.

2. **DFW rule explosion without Applied-To** -- Without scoping rules via Applied-To, every rule is pushed to every host. In large environments this exhausts host memory and degrades DFW performance. Always scope policies.

3. **Edge node sizing** -- Edge nodes handle all north-south traffic, NAT, VPN, and gateway firewall. Undersized Edge VMs create a bottleneck. Use bare-metal Edge for high-throughput environments.

4. **T0 Active-Active with stateful services** -- Stateful services in active-active need release-specific support and design. vDefend Gateway Firewall on active-active Edges is deprecated (4.2.5); use Active-Standby for gateway firewalling.

5. **Assuming one packaging model across releases** -- Standalone lifecycle and VVF deployment differ between 9.0 and 9.1.2. Confirm release and entitlement before designing.

6. **Federation stretched segment latency** -- Stretched segments across sites introduce WAN latency for BUM traffic. Keep stretched L2 to a minimum; prefer L3 connectivity between sites.

7. **Ignoring NSX Manager cluster health** -- NSX Manager runs both management and control plane. If the cluster loses quorum, new DFW rules and segment changes cannot be deployed even though existing policies continue to be enforced.

## Official Vendor Sources
Cite and fetch only these domains for VMware NSX; anything else needs owner vetting.
- Vendor: Broadcom (VMware)
- Domains: `techdocs.broadcom.com`, `knowledge.broadcom.com`, `support.broadcom.com`, `github.com/vmware`
- Key pages: https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-0/administration-guide/virtual-private-network-vpn/adding-profiles/add-ike-profiles.html, https://techdocs.broadcom.com/us/en/vmware-cis/nsx/vmware-nsx/4-2/administration-guide/operations-and-management/managing-the-nsx-manager-cluster/update-api-service-configuration-of-the-nsx-manager-cluster.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, no NSX PQC support or roadmap was found in Broadcom documentation; IKE profiles offer only classical DH groups (up to 21) and the Manager API service has no key-exchange group setting (from NSX 4.0/4.2 pages; 9.x documentation has not been reviewed for PQC). Edge IPsec/L2 VPN and Manager/Federation TLS use classical key exchange only (Avi Load Balancer PQC support is unverified), and Geneve/RTEP overlay traffic is not encrypted at all.

- Always use IKEv2, AES-256-GCM, DH group 20/21, PFS and short SA lifetimes on Edge IPsec profiles. Disable IKEv1.
- Never send Federation RTEP or L2 VPN traffic across untrusted links without an encrypted underlay. Prefer a PQ-capable IPsec gateway or MACsec beneath it.
- Terminate inter-site tunnels that need PQ now on a PQ-capable gateway beside the Edge (see the `ipsec` skill), and front Manager API access with a hybrid-TLS proxy or management network.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, verification commands and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 9.1 | `references/versions/9.1.md` | Independent NSX lifecycle and VVF deployment (9.1.2), TEP-less support |
| 9.0 | `references/versions/9.0.md` | Manager `/api` and Advanced UI removed, EDP Standard default, load balancer entitlement |
| 4.2 | `references/versions/4.2.md` | 4.x line: deprecations to clear before 9.x |

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- Manager cluster internals, transport node lifecycle, DFW pipeline, T0/T1 data path, Federation architecture, N-VDS vs VDS. Read for "how does X work" questions.
- `references/diagnostics.md` -- Central CLI commands, NSX Manager API debugging, DFW rule statistics, overlay connectivity testing, Edge BGP troubleshooting. Read when troubleshooting.
- `references/encryption.md` -- Storage and transport encryption (Manager API TLS, IPsec/L2 VPN, overlay), PQ status, actions, sources.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status, configuration, verification, interim hardening. Read for any PQC, ML-KEM, ML-DSA, harvest-now-decrypt-later or CNSA 2.0 question.
