---
name: dent
description: "Expert coverage of DENT (DentOS) open-source NOS for enterprise edge and retail networking: Linux switchdev model, PoE management, FRRouting, standard Linux networking tools, Amazon Just Walk Out deployments, and enterprise branch/retail use cases. Use for \"DENT\", \"DentOS\", \"switchdev\", \"enterprise edge NOS\", \"open source switch\", \"Just Walk Out\", \"Linux NOS edge\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dc-fabric` skill."
license: MIT
---

# DENT (DentOS)

This skill covers DENT (DentOS), the Linux Foundation open-source NOS for distributed enterprise edge and retail networking.

## Current Release (as of December 2026)

The latest release is **DentOS 3.2 "Cynthia"** (October 2023), built on a Debian 10 (buster) base. Debian ended long-term support for buster on 30 June 2024, so plan for base-OS patching risk. **DENT 4.0** is announced (Debian 12, in-kernel PoE, VXLAN, PoE++, among others) but not released. Check project activity before committing to a new deployment.

Areas of expertise include:

- Linux switchdev driver model: Kernel-native hardware offload, ip/bridge/tc tooling
- PoE/PoE+ management: Power over Ethernet for cameras, APs, VoIP phones, sensors
- FRRouting (FRR): BGP, OSPF for branch uplinks and WAN connectivity
- Standard Linux networking: iproute2, bridge, tc, netfilter, iptables
- 802.1X and MAC authentication, ACL/QoS with `tc`, IGMP snooping, VRF, VRRP, LACP, LLDP, RSTP
- Amazon Just Walk Out Technology infrastructure
- Enterprise edge, retail, and branch use cases

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- switchdev model, Linux kernel networking, hardware offload
   - **Configuration** -- Standard Linux networking commands (ip, bridge, tc)
   - **PoE management** -- Power budget, port priority, device power classification
   - **Routing** -- FRR configuration for branch uplinks (BGP, OSPF)
   - **Automation** -- Ansible and standard Linux automation over SSH
   - **Use case design** -- Retail, warehouse, branch, campus edge deployment

2. **Understand the switchdev difference** -- DENT uses the Linux kernel switchdev driver model, not SAI. This means Linux's own routing table is the source of truth, and standard Linux tools work directly. Hardware acceleration is transparent.

3. **Analyze** -- Apply DENT-specific reasoning. DENT is purpose-built for enterprise edge, not data center. Consider PoE budget, port density, simplified management, and cost sensitivity.

4. **Recommend** -- Provide actionable guidance using standard Linux commands and FRR configuration.

## switchdev vs SAI

DENT's fundamental architectural difference from SONiC is the use of Linux kernel switchdev:

| Aspect | DENT (switchdev) | SONiC (SAI) |
|---|---|---|
| **Abstraction** | Linux kernel switchdev driver | SAI vendor library |
| **Route programming** | Linux routing stack -> kernel -> ASIC offload | SwSS -> syncd -> vendor SAI |
| **OS integration** | Native Linux tooling works directly | Requires SONiC-specific CLI/API |
| **Management** | ip, bridge, tc, iproute2, iptables | SONiC CLI, ConfigDB, YANG |
| **ASIC support** | Kernel driver per ASIC family | Vendor-provided SAI per ASIC |
| **Transparency** | Full Linux stack visibility | Abstracted behind SAI |

switchdev means the Linux kernel's routing table is the source of truth. Forwarding entries are "offloaded" to the ASIC automatically when the switchdev driver supports the operation. If a feature cannot be offloaded, it falls back to software forwarding in the kernel.

## Core Capabilities

### L2 Switching

```bash
# Create a VLAN-aware bridge
ip link add name br0 type bridge vlan_filtering 1
ip link set br0 up

# Add ports to bridge
ip link set swp1 master br0
ip link set swp2 master br0

# Configure VLANs
bridge vlan add vid 100 dev swp1
bridge vlan add vid 100 dev swp2 pvid untagged

# Show bridge MAC table
bridge fdb show

# STP/RSTP
# Managed via standard Linux bridge STP support
```

### L3 Routing

```bash
# Configure IP on interface
ip addr add 192.168.1.1/24 dev swp1

# Static route
ip route add 10.0.0.0/8 via 192.168.1.254

# Show routing table (these routes are offloaded to ASIC via switchdev)
ip route show

# Verify hardware offload
ip route show | grep offload   # "offload" flag indicates ASIC programming
```

### PoE Management

PoE/PoE+ is critical for DENT's target deployments:

- **Port power control** -- Enable/disable PoE per port
- **Power budget** -- Monitor total switch power budget and per-port consumption
- **Priority** -- Set port priority for power allocation when budget is constrained
- **Standards** -- IEEE 802.3af (15.4W) and 802.3at (30W) per port. PoE++ is a DENT 4.0 roadmap item, so do not plan on 802.3bt with 3.x
- **Use cases**: IP cameras, wireless APs, VoIP phones, IoT sensors, entry/exit gates

The `poed` agent manages PoE and `poecli` is its CLI (persistent config in `/etc/poe_agent/poe_perm_cfg.json`):

```bash
poecli show -a                      # Port, system and mask information
poecli show -p 1-4 -j               # Selected ports, JSON
poecli set -p 1 -e 1                # Enable PoE on port 1 (-e 0 disables)
poecli set -p 1,2 -e 1 -l 1         # Priority: 1=critical, 2=high, 3=low
systemctl restart poed
```

### NAT

```bash
# NAT via Linux netfilter (offloaded to ASIC where supported)
iptables -t nat -A POSTROUTING -o swp48 -j MASQUERADE
```

### FRRouting

Same FRR stack as SONiC, Cumulus Linux, and OPNsense:

```
# FRR configuration for branch BGP uplink
router bgp 65500
  bgp router-id 10.0.0.1
  neighbor 10.0.0.2 remote-as 65000
  address-family ipv4 unicast
    network 192.168.0.0/16
```

### Network Management

Manage DentOS with standard Linux tooling over SSH. `tc` rules need the documented persistence mechanism to survive reboot. DENT's documentation does not describe NETCONF, RESTCONF or a YANG management interface; open config support is listed as future work.

## Target Use Cases

DENT targets environments where SONiC is over-engineered and proprietary NOS is over-priced:

| Use Case | Requirements | Why DENT |
|---|---|---|
| **Retail stores** | High port density, PoE, simplified management | Cost-effective, open source, PoE-native |
| **Warehouses** | Sensor/device connectivity, automation | Linux tooling, API-driven |
| **Branch offices** | WAN uplink routing, local switching | FRR routing, standard Linux |
| **Campus edge** | Access switching, PoE for APs/phones | Replace proprietary with open hardware |

### Amazon Just Walk Out

DENT platforms and software power networking for Amazon's Just Walk Out Technology (checkout-free retail):

- Connects cameras, sensors, entry/exit gates and access points
- Demonstrates high-density PoE edge networking in production
- Amazon is a DENT Premier Member

## Common Pitfalls

1. **Assuming DENT is for data centers** -- DENT targets enterprise edge, not DC fabric. For data center leaf/spine, use SONiC instead.

2. **Expecting vendor CLI** -- DENT uses standard Linux tools (ip, bridge, tc), not Cisco-like CLI. Teams must be comfortable with Linux networking.

3. **Ignoring PoE budget** -- PoE switches have finite power budgets. Plan total power consumption before deploying high-power devices (PTZ cameras, multi-radio APs).

4. **Not verifying hardware offload** -- Check `ip route show` for the "offload" flag. Routes without this flag are forwarded in software (slower, higher CPU).

5. **Treating switchdev as SAI** -- switchdev and SAI are fundamentally different abstractions. Do not apply SONiC troubleshooting patterns to DENT; use standard Linux tools instead.

## Official Vendor Sources
Cite and fetch only these domains for DENT; anything else needs owner vetting.
- Vendor: DENT project (Linux Foundation)
- Domains: `dent.dev`, `docs.dent.dev`, `www.debian.org` (base OS)
- Key pages: https://docs.dent.dev/, https://docs.dent.dev/PlatformConfigurations/POEManagement.html, https://docs.dent.dev/PlatformConfigurations/IEEE802.1xPortBasedAuthentication.html, https://dent.dev/category/announcements/

## Post-Quantum Cryptography (PQC)

As of December 2026, no DENT project PQC statement was located; DentOS inherits SSH and TLS from the OpenSSH/OpenSSL packages in its Linux base, so PQ key exchange is decided by those versions (OpenSSH 9.0+ defaults to the `sntrup761x25519` hybrid and 10.0+ to `mlkem768x25519-sha256`; ML-KEM TLS needs OpenSSL 3.5+).

- Always check the base on the box (`ssh -V`, `openssl version`, `sshd -T | grep -i kexalgorithms`) and measure from a client with `ssh -vv` (and `openssl s_client -groups X25519MLKEM768` against any TLS service you add).
- Never pin `KexAlgorithms` to a classical-only list, because that removes the default PQ hybrid.
- Always keep management (SSH and any added API) on a management network behind a PQ-capable jump host, and carry branch-to-site traffic over PQ-capable IPsec (see the `ipsec` skill).
- Routing protocol authentication in FRR (MD5, HMAC keychains) is symmetric and not exposed to Shor's algorithm; no change is needed beyond strong keys.

Read `references/encryption.md` for storage and transport encryption, PQ status (Debian base inheritance), actions and sources.
