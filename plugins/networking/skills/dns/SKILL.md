---
name: dns
description: "Cross-platform comparison and architecture guidance for all DNS technologies: authoritative vs recursive DNS, zone types, DNSSEC, DoH/DoT, DNS security (RPZ, DNS firewall), and hybrid DNS architecture. Use for \"DNS\", \"name resolution\", \"DNSSEC\", \"zone transfer\", \"DNS security\", \"authoritative DNS\", \"recursive DNS\", \"DoH\", \"DoT\", \"split-horizon\". Do NOT use for windows-dns-, bind-, powerdns-, unbound-, coredns-, route53-, cloudflare-dns-, or azure-dns-specific configuration -- use that technology's own skill."
license: MIT
---

# DNS

This skill covers all DNS technologies, providing cross-platform expertise spanning Windows DNS, BIND, PowerDNS, Unbound, CoreDNS, Route 53, Cloudflare DNS, Azure DNS, and general DNS fundamentals. Sibling technology skills provide deep implementation details.

## When to Use This Skill vs. a Technology Skill

**Use this skill when the question is cross-platform, comparative, or conceptual:**
- "Explain how DNS resolution works end-to-end"
- "Compare authoritative vs recursive DNS servers"
- "How does DNSSEC chain of trust work?"
- "Should I use DoH or DoT?"
- "Design a split-horizon DNS architecture"
- "What's the best DNS security strategy?"

**Route to a technology skill when the question is platform-specific:**
- "Configure AD-integrated zones" --> the `windows-dns` skill
- "BIND RPZ configuration" --> the `bind` skill
- "Route 53 weighted routing policy" --> the `route53` skill
- "Cloudflare proxy vs DNS-only mode" --> the `cloudflare-dns` skill

**Current self-managed releases (as of December 2026):** Windows Server 2025 (Server 2016 support ends 2027-01-12); BIND 9.20.32 (9.18 reached end of life in June 2026); PowerDNS Authoritative 5.1.8, Recursor 5.4.9 and DNSdist 2.1.4; Unbound 1.26.3; CoreDNS 1.15.0. Route 53, Cloudflare DNS and Azure DNS are managed services. Confirm patch levels in the technology skill before quoting them.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture / Design** -- Load `references/concepts.md` for DNS fundamentals
   - **Platform comparison** -- Compare relevant platforms, then route for implementation
   - **Troubleshooting** -- Identify authoritative vs recursive issue, then consult the technology skill
   - **Security** -- DNSSEC, RPZ, DNS firewall concepts, then route for implementation
   - **Migration** -- Assess source/target platforms, load concepts for compatibility

2. **Gather context** -- Authoritative vs recursive role, internal vs external DNS, scale (zones, queries/sec), security requirements (DNSSEC, RPZ), hybrid (on-prem + cloud)

3. **Analyze** -- Apply DNS principles. Consider resolution flow, caching, TTL impact, security layers.

4. **Recommend** -- Provide specific guidance with platform trade-offs

5. **Qualify** -- State assumptions about DNS role, scale, and security posture

## Platform Comparison

### When to Use Each Platform

| Platform | Best For | Key Strengths |
|---|---|---|
| **Windows DNS** | AD environments, Windows-centric infrastructure | AD-integrated zones, secure dynamic updates, DNS policies, PowerShell |
| **BIND** | Linux authoritative/recursive, high flexibility | Views (split-horizon), RPZ, KASP (DNSSEC), catalog zones, most configurable |
| **Route 53** | AWS-hosted applications, global traffic management | Alias records, routing policies (weighted/latency/geolocation/geoproximity/failover/AZ-affinity), health checks, DNS Firewall, Global Resolver |
| **Cloudflare DNS** | Internet-facing authoritative, DDoS protection | Anycast, one-click DNSSEC, proxy mode (WAF/CDN), Foundation DNS, Internal DNS |
| **Azure DNS** | Azure-hosted workloads and hybrid resolution | Public and private zones, Private Resolver, DNS resolver policy, Traffic Manager |
| **PowerDNS** | Database-backed authoritative, separate recursor and DNS load balancer | Pluggable backends, REST API, Lua, DNSdist |
| **Unbound** | Validating recursive resolver | DNSSEC validation, DoT/DoH/DoQ service |
| **CoreDNS** | Kubernetes cluster DNS | Plugin chain, DoT/DoH/DoQ forwarding |

### Feature Matrix

| Feature | Windows DNS | BIND | Route 53 | Cloudflare |
|---|---|---|---|---|
| Authoritative | Yes | Yes | Yes | Yes |
| Recursive | Yes | Yes | Resolver (VPC), Global Resolver | 1.1.1.1 (public) |
| DNSSEC signing | Yes (GUI+PowerShell) | Yes (KASP) | Yes (KMS-based KSK) | Yes (one-click) |
| Split-horizon | DNS Policies/Scopes | Views | Private + Public zones | Internal DNS (Enterprise, via Gateway resolver policies) |
| RPZ/DNS firewall | Policies (limited) | RPZ (full) | DNS Firewall | Gateway DNS filtering |
| Dynamic updates | Secure (AD) | TSIG/GSS-TSIG | API/CLI only | API only |
| Zone transfers | AXFR/IXFR | AXFR/IXFR + TSIG | N/A (API-managed) | Incoming (secondary) and outgoing (Enterprise) |
| IaC support | PowerShell/DSC | Ansible/config files | Terraform/CloudFormation | Terraform, `cf` CLI |
| Encrypted DNS | DoH server (2025, KB5094125+) | DoT and DoH server (9.18+) | Resolver DoH; Global Resolver DoT/DoH | 1.1.1.1 (DoH/DoT/ODoH) |

## DNS Architecture Patterns

### Internal-Only (On-Premises)

```
AD Domain Controllers (Windows DNS)
  └── AD-integrated zones for internal domains
  └── Conditional forwarders for partner/cloud domains
  └── Global forwarders for internet resolution
```

### Split-Horizon (Internal + External)

```
Internal DNS (Windows DNS or BIND internal view)
  └── Internal records (private IPs, AD zones)
External DNS (Cloudflare, Route 53, or BIND external view)
  └── Public records (web servers, MX, SPF)
```

### Hybrid Cloud

```
On-Premises DNS (Windows DNS / BIND)
  └── Forward the public zone of each Azure private endpoint service (not privatelink.*) to the Private Resolver inbound endpoint
  └── Forward AWS private zones via Route 53 Resolver inbound endpoints
  └── Conditional forwarders for cloud-hosted services

AWS Route 53 Resolver
  └── Outbound endpoints forward corp.example.com to on-prem DNS
  └── Private hosted zones for VPC resources
```

### Multi-Provider (Resilience)

```
Provider A: Cloudflare DNS (authoritative)
Provider B: Route 53 (authoritative; no zone transfers, so publish records to both through IaC)
  └── Both sets of NS records at registrar
  └── Zone served even if one provider has outage
  └── With DNSSEC, two active providers need multi-signer DNSSEC
```

## DNS Security Layers

| Layer | Technology | Platform |
|---|---|---|
| Cache poisoning protection | DNSSEC validation | All platforms |
| Zone data integrity | DNSSEC signing | All platforms |
| Malware domain blocking | RPZ / DNS Firewall | BIND, PowerDNS Recursor, Unbound (RPZ), Route 53 (DNS Firewall), Azure (resolver policy), Windows (Policies) |
| Data exfiltration prevention | DNS Firewall / RPZ | Route 53 DNS Firewall, BIND RPZ |
| Encrypted transport | DoH / DoT / DoQ | BIND (DoT, DoH), Unbound, DNSdist, CoreDNS, Windows 2025 (DoH), Route 53 Resolver (DoH), Cloudflare 1.1.1.1 |
| Zone transfer security | TSIG / ACLs | BIND, Cloudflare Secondary DNS |

## Technology Routing

| Request Pattern | Route To |
|---|---|
| Windows DNS, AD-integrated zones, DNS policies, PowerShell DNS | the `windows-dns` skill |
| Windows DNS 2016 / 2019 specifics | the `windows-dns` skill's `references/versions/2016.md`, `2019.md` |
| Windows DNS 2022 specifics | the `windows-dns` skill's `references/versions/2022.md` |
| Windows DNS 2025 specifics (DoH) | the `windows-dns` skill's `references/versions/2025.md` |
| BIND, named.conf, zone files, RPZ, KASP, views | the `bind` skill |
| BIND 9.18 (end of life June 2026) and upgrade | the `bind` skill's `references/versions/9.18.md` |
| BIND 9.20 specifics (QP-trie, removed options) | the `bind` skill's `references/versions/9.20.md` |
| AWS Route 53, hosted zones, routing policies, health checks, DNS Firewall | the `route53` skill |
| Cloudflare DNS, proxy mode, Foundation DNS, 1.1.1.1, secondary DNS | the `cloudflare-dns` skill |
| PowerDNS Authoritative, Recursor, DNSdist | the `powerdns` skill |
| Unbound, unbound.conf, pfSense/OPNsense resolver | the `unbound` skill |
| CoreDNS, Corefile, Kubernetes DNS | the `coredns` skill |
| Azure DNS, private zones, Private Resolver, Traffic Manager | the `azure-dns` skill |

## Common Pitfalls

1. **Open recursive resolver** -- Never expose a recursive resolver to the internet without access controls. It will be abused for DNS amplification attacks.
2. **DNSSEC without monitoring** -- DNSSEC key rollover failures cause total zone unavailability. Monitor KSK/ZSK expiry and DS record synchronization.
3. **Low TTL without reason** -- Low TTLs increase query load on authoritative servers. Use low TTLs only when frequent changes are expected (pre-migration).
4. **Split-horizon inconsistency** -- Internal and external views must return consistent records for services accessed from both sides. Mismatches cause intermittent failures.
5. **Stale DNS records** -- Enable aging/scavenging (Windows) or manage zone files (BIND) to prevent stale records from causing connectivity issues.
6. **Single DNS server** -- Always deploy at least 2 DNS servers per zone for redundancy. Single-server DNS is a critical single point of failure.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, DNS has two separate quantum exposures. **Encrypted transport (DoT/DoH/DoQ, XoT)** is harvest-now-decrypt-later exposed and is fixable now by inheriting hybrid `X25519MLKEM768` from the TLS stack (OpenSSL 3.5+ for BIND/Unbound/DNSdist, Go 1.24+ for CoreDNS, SChannel 2026 updates for Windows, where the hybrid groups are off by default). **DNSSEC** is authentication only: no PQC algorithm is standardized in an RFC, PQC signatures (ML-DSA-44: 2420 B) exceed the 1232-byte EDNS buffer, and validators treat unknown algorithms as insecure.

- **Always prioritise encrypted legs that aggregate many clients' queries** (resolver-to-forwarder DoT, public DoH) over DNSSEC algorithm changes.
- **Never sign production zones with a PQC or unregistered algorithm**; keep ECDSAP256SHA256/ED25519 and keep algorithm rollovers rehearsed (crypto agility). ISC's 9.21 development branch is experimenting with ML-DSA-44 -- see the `bind` skill.
- **TSIG and GSS-TSIG are symmetric** -- keep HMAC-SHA256+ with 256-bit keys; no PQC change needed.
- Per-platform detail: the `bind`, `unbound`, `powerdns`, `coredns`, `windows-dns` skills (configuration and verification), and `cloudflare-dns`, `route53`, `azure-dns` (managed platforms). Standards primer: the security plugin's `pki` and `overview` skills.

## Reference Files

- `references/concepts.md` -- DNS resolution flow, record types, zone transfers (AXFR/IXFR), DNSSEC chain of trust, DoH/DoT, caching/TTL, split-horizon, DNS security patterns (RPZ, sinkholing, DNS firewall)
