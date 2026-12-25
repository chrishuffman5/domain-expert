---
name: vpn
description: "Cross-platform comparison and architecture guidance for all VPN technologies: IPsec/IKEv2, WireGuard, SSL VPN, remote access VPN, site-to-site VPN, crypto algorithm selection, and VPN architecture design. Use for \"VPN comparison\", \"VPN architecture\", \"site-to-site VPN\", \"remote access VPN\", \"IPsec vs SSL\", \"VPN selection\", \"crypto algorithms\", \"VPN tunnel\", \"VPN troubleshooting\". Do NOT use for ipsec-, wireguard-, or cisco-secure-client-specific configuration -- use that technology's own skill."
license: MIT
---

# VPN

This skill covers all VPN technologies, providing cross-platform expertise in IPsec/IKEv2, WireGuard, SSL/TLS VPN, remote access architectures, site-to-site design, and cryptographic algorithm selection. Sibling technology skills provide deep implementation details.

## When to Use This Skill vs. a Technology Skill

**Use this skill when the question is cross-platform or architectural:**
- "Which VPN technology should I use for our remote workforce?"
- "Compare IPsec vs WireGuard for site-to-site"
- "Design a VPN architecture for 50 branch offices"
- "What crypto algorithms should I use in 2026?"
- "IPsec vs SSL VPN -- trade-offs?"

**Route to a technology skill when the question is implementation-specific:**
- "Configure IKEv2 tunnel between FortiGate and ASA" --> the `ipsec` skill
- "WireGuard AllowedIPs routing" --> the `wireguard` skill
- "Cisco Secure Client SAML authentication" --> the `cisco-secure-client` skill

**Current releases (as of December 2026):** strongSwan 6.2.0 (IKEv1 disabled by default since 6.1.0), libreswan 5.4.2 (fixes CVE-2026-115846), wireguard-tools 1.0.20260223, WireGuard for Windows 1.1.1, Cisco Secure Client 5.1.20.333. Check the technology skill before quoting a build.

**Browser and SSL VPN removals:** FortiOS removed SSL VPN tunnel mode in 7.6.3 (including 8.0); web mode continues as Agentless VPN on supported models. Cisco ASA removed clientless SSL VPN in 9.17(1). Never design new access on either; check the vendor release notes before any upgrade that crosses these versions.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture / Design** -- Load `references/concepts.md` for protocol fundamentals
   - **Technology selection** -- Compare options in the platform comparison below
   - **Algorithm selection** -- Apply CNSA guidance below
   - **Troubleshooting** -- Identify the VPN technology and consult the specific technology skill
   - **Migration** -- Map current to target technology, identify feature gaps

2. **Gather context** -- Use case (site-to-site vs remote access), scale, existing infrastructure, compliance requirements, team expertise, client platform support

3. **Analyze** -- Consider security, performance, operational complexity, and interoperability

4. **Recommend** -- Provide specific guidance with trade-offs

## VPN Technology Comparison

### IPsec / IKEv2

**Strengths:**
- Industry standard with widest interoperability (every enterprise firewall supports it)
- Hardware acceleration on most platforms (FortiASIC, PAN-OS SP, Cisco ASIC)
- Strong crypto flexibility (AES-GCM, SHA-384, ECP-384, hybrid ML-KEM via RFC 9370, PPK via RFC 8784)
- Mature protocol suite with RFC standards (RFC 7296, 4303, 3948)
- Route-based VPN (VTI) supports dynamic routing protocols over tunnels

**Considerations:**
- Complex configuration with many knobs (proposals, transforms, DH groups, traffic selectors)
- Interoperability issues between vendors (proposal mismatch is the most common failure)
- Requires UDP/500 and UDP/4500 (or ESP protocol 50) -- can be blocked by restrictive firewalls

**Best for:** Site-to-site VPN between enterprise firewalls, hub-and-spoke with dynamic routing, DMVPN/ADVPN, compliance-driven environments requiring CNSA-grade cryptography.

### WireGuard

**Strengths:**
- Simple configuration and a small code base
- High performance (kernel data path on Linux, ChaCha20-Poly1305); benchmark on your own hardware
- 1-RTT handshake
- Fixed cryptography (no negotiation = no downgrade attacks)
- Built into Linux kernel 5.6+; cross-platform support

**Considerations:**
- No built-in user authentication (key-based only; needs external layer for SSO)
- No built-in key distribution (manual or external orchestration required)
- UDP only (can be blocked; no native TCP fallback)
- No built-in tunnel address assignment (needs static configuration or external tooling)
- No enterprise management features natively (no centralized management, no logging)

**Best for:** Linux-to-Linux site-to-site, developer/IT team VPNs, container networking (Calico/Flannel), mesh VPN (Tailscale/Headscale/Netmaker/NetBird), simple road warrior setups.

### Cisco Secure Client (AnyConnect)

**Strengths:**
- Full enterprise remote access platform with VPN + posture + NAC + ZTNA
- DTLS for optimal performance (avoids TCP-over-TCP)
- Deep integration with Cisco ecosystem (ISE, FMC, Umbrella, XDR)
- SAML authentication with system browser (SSO, biometric, hardware tokens)
- DAP (Dynamic Access Policies) for granular per-session access control
- Always-On VPN, split tunneling, per-app VPN (mobile), TND

**Considerations:**
- Requires Cisco headend (ASA or FTD)
- Client software required on endpoints
- Licensed separately (Advantage, Premier, or VPN Only)
- Primarily remote access (not site-to-site)

**Best for:** Enterprise remote access with full endpoint compliance, organizations deep in the Cisco ecosystem, environments requiring per-session dynamic access control.

## Site-to-Site vs Remote Access

| Aspect | Site-to-Site | Remote Access |
|---|---|---|
| Endpoints | Firewall-to-firewall | Client device-to-firewall |
| Protocol | IPsec IKEv2, WireGuard | SSL/DTLS, IPsec IKEv2, WireGuard |
| Routing | Static or dynamic (BGP/OSPF over tunnel) | Full tunnel or split tunnel |
| Authentication | PSK or certificates (device-level) | User credentials + MFA + posture |
| Scale | Hundreds of tunnels per hub | Thousands of concurrent users |
| Topology | Point-to-point, hub-spoke, mesh | Hub-spoke (client to gateway) |

## Crypto Algorithm Selection (2026)

### Current Recommended (CNSA 1.0)
| Component | Algorithm | Notes |
|---|---|---|
| IKE Encryption | AES-256-GCM | CNSA (RFC 9206) requires GCM; AES-256-CBC only where a non-CNSA peer lacks GCM |
| IKE Integrity | None with GCM; SHA-384 with CBC | GCM is AEAD |
| PRF | PRF_HMAC_SHA2_384 or SHA2_512 | Must be set explicitly with AEAD encryption |
| DH Group | Group 20 (ECP-384/P-384) | CNSA also allows MODP 3072/4096; Group 19 (P-256) is acceptable only outside CNSA |
| IPsec Encryption | AES-256-GCM-16 | AEAD, no separate integrity needed |
| IPsec Integrity | SHA-384 (with CBC; SHA-256 outside CNSA) | Not used with GCM |
| PFS | Group 20 (ECP-384) | Always enable PFS on Child SAs |

### Post-Quantum Transition (CNSA 2.0: VPNs support/prefer by 2026, exclusive by 2030)
| Component | Algorithm | Notes |
|---|---|---|
| Key Exchange | ML-KEM-1024 (FIPS 203) | Hybrid: ECP-384 + ML-KEM as an RFC 9370 additional key exchange; ML-KEM-768 common in commercial use |
| Digital Signatures | ML-DSA-87 (FIPS 204) | Certificate authentication; IKEv2 PQ auth is still IETF draft |
| Hash/PRF | SHA-384 | Still compliant |

### Avoid
- DH Groups 1, 2, 5, 22, 23, 24 (all weak/broken)
- MD5 or SHA-1 for integrity/PRF
- DES or 3DES encryption
- IKEv1 (deprecated by RFC 9395; disable it)

## VPN Architecture Patterns

### Point-to-Point (Site-to-Site)
Two gateways with fixed peer IPs. Route-based (VTI) preferred over policy-based (crypto map).

### Hub-and-Spoke
Central hub with multiple spokes. Spoke-to-spoke traffic traverses hub unless shortcuts configured (DMVPN Phase 3, ADVPN).

### Dynamic Mesh (DMVPN / ADVPN)
- **DMVPN (Cisco)**: mGRE + IPsec + NHRP + dynamic routing.
- **ADVPN (Fortinet)**: IKEv2 extensions for automatic spoke-to-spoke shortcuts.
- Both allow direct spoke-to-spoke tunnels on demand while hub facilitates initial contact.

### Full Mesh
Every site connected to every other site. Scales as O(n^2). Only practical for <10 sites.

## Common Pitfalls

1. **Proposal mismatch**: The most common IPsec failure. Both sides must have at least one overlapping set of encryption, integrity, DH group, and PRF algorithms.
2. **PFS mismatch**: One side requires PFS with specific DH group; other has PFS disabled. Often surfaces only at the first Child SA rekey.
3. **Traffic selector mismatch**: Initiator proposes 10.1.0.0/24 but responder expects 10.0.0.0/8. Check both sides.
4. **NAT-T not enabled**: IPsec fails when NAT device is between peers. Enable NAT-T (UDP/4500) on all configurations.
5. **Clock skew with certificates**: Certificate validity checks fail when clocks are wrong. NTP is critical.
6. **WireGuard key management at scale**: Without orchestration (Tailscale, Netmaker, Ansible), manual key distribution quickly becomes unmanageable as peers grow.

## Technology Routing

| Request Pattern | Route To |
|---|---|
| IPsec, IKEv2, site-to-site, crypto proposals, DMVPN, VTI | the `ipsec` skill |
| WireGuard, wg-quick, AllowedIPs, Tailscale, Headscale, Netmaker | the `wireguard` skill |
| Cisco Secure Client, AnyConnect, DTLS, DAP, TND, posture | the `cisco-secure-client` skill |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, quantum-resistant VPN key exchange is shipping per protocol: IPsec via RFC 9370 hybrid ML-KEM (transform IDs from a draft in the RFC Editor queue) or RFC 8784 PPK, WireGuard only via its optional PSK (or Rosenpass-style PSK rotation), and TLS/DTLS remote-access clients largely not yet (Cisco Secure Client roadmap: headend 11.0).

- Always prioritise key exchange over signatures: recorded VPN traffic is harvest-now-decrypt-later exposed today, while certificate forgery needs a live quantum computer.
- Always choose hybrid (classical + ML-KEM), never PQ-only, for interop and defence in depth, and confirm both ends actually negotiate it; "optional" PQ settings fall back silently.
- Always inventory every tunnel and client by platform/firmware PQ capability and data lifetime, and upgrade the long-lived-secret paths first.

Route detail to the `ipsec`, `wireguard` and `cisco-secure-client` skills, and to the firewall vendor skills (`panos`, `fortios`, `checkpoint`, `cisco-asa`, `cisco-ftd`, `sophos-firewall`).

## Reference Files

- `references/concepts.md` -- IPsec protocol suite, IKEv2 exchange mechanics, ESP, tunnel vs transport mode, crypto algorithms, PFS, DPD, NAT-T. Read for protocol fundamentals.
