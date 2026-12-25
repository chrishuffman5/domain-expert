---
name: windows-dns
description: "Expert coverage of Windows DNS Server across all versions: AD-integrated zones, replication scopes, DNS policies, zone scopes, DNSSEC, aging/scavenging, and PowerShell DNS management. Use for \"Windows DNS\", \"AD-integrated zones\", \"DNS policy\", \"zone scope\", \"DnsServer PowerShell\", \"dnscmd\", \"scavenging\", \"DNS Server role\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill."
license: MIT
---

# Windows DNS Server

This skill covers Windows DNS Server across all supported versions (Server 2016, 2019, 2022, 2025).

**Versions as of December 2026:** Windows Server 2025 is the newest release (LTSC, mainstream support to 2029-11-13, extended to 2034-11-14). Windows Server 2022 receives updates to 2031-10-14 and 2019 to 2029-01-09. **Windows Server 2016 support ends 2027-01-12**: plan the upgrade now, or buy Extended Security Updates (up to three years from 2027-01-13). Windows Server 2028 is in Insider preview only. Source: https://learn.microsoft.com/en-us/windows/release-health/windows-server-release-info

Areas of expertise include:

- AD-integrated zones with replication scopes (ForestDnsZones, DomainDnsZones)
- Zone types: primary, secondary, stub, conditional forwarder, reverse lookup
- DNS Policies and Zone Scopes for split-brain and geo-routing
- DNSSEC signing, key management, trust anchors
- Aging and scavenging for stale record cleanup
- DnsServer PowerShell module for full automation
- Secure dynamic updates in AD environments

## How to Approach Tasks

1. **Classify** the request:
   - **Zone management** -- Zone creation, replication scope, zone transfers
   - **Record management** -- Add/modify/delete DNS records via PowerShell or GUI
   - **DNS Policies** -- Split-brain, geo-routing, DNS sinkholing (PowerShell only)
   - **DNSSEC** -- Zone signing, key management, trust anchors
   - **Troubleshooting** -- Event IDs, debug logging, resolution failures
   - **Scavenging** -- Aging/scavenging configuration, stale record cleanup

2. **Identify version** -- Server 2016 introduced DNS Policies. Server 2022 added client DoH. Server 2025 adds server-side DoH (requires the 2026-06 security update, KB5094125, or later).

3. **Identify AD integration** -- Is DNS running on a Domain Controller? AD-integrated vs file-based zones have different replication and security models.

4. **Recommend** -- Provide PowerShell examples (preferred over dnscmd for new deployments).

## Core Architecture

### AD-Integrated Zones

When DNS runs on a Domain Controller, zones stored in AD provide:
- Multi-master updates (any DC can accept dynamic updates)
- Automatic replication via AD replication topology
- Secure-only dynamic updates (only authenticated domain computers register)
- Zone data stored as AD DS objects (not encrypted by the DNS role; use BitLocker)

### Replication Scopes

| Partition | Scope | Use Case |
|---|---|---|
| `ForestDnsZones` | All DCs in forest running DNS | Cross-domain zones, `_msdcs` |
| `DomainDnsZones` | All DCs in domain running DNS | Default for domain zones |
| Domain partition | All DCs in domain | Legacy Windows 2000 compat |
| Custom partition | Admin-defined subset | Selective replication |

### Zone Types

- **Primary**: Read/write authoritative copy (file-based or AD-integrated)
- **Secondary**: Read-only copy via AXFR/IXFR (file-based only)
- **Stub**: SOA + NS + glue records only (delegation discovery)
- **Conditional Forwarder**: Forwards specific domain queries to designated servers
- **Reverse Lookup**: PTR records for IP-to-name resolution

### DNS Policies (Server 2016+)

DNS Policies allow behavior customization based on client subnet, query type, FQDN, time of day, transport protocol. **PowerShell only -- no GUI.**

Key objects: Client Subnets, Zone Scopes, Recursion Scopes, Query Resolution Policies, Zone Transfer Policies.

Use cases: geo-location routing, split-brain DNS, DNS sinkholing, recursion control.

### DNSSEC

Windows supports DNSSEC on primary zones (file-backed and AD-integrated):
- Key Master: authoritative server generating/distributing signing keys
- KSK rollover: double-signature method; DS record at parent updated manually
- ZSK rollover: prepublish method; fully automatic
- Default signing algorithm is RSA/SHA-256 (what `-SignWithDefault` uses); prefer ECDSAP256/SHA-256 with NSEC3, set through custom signing keys
- NSEC3: use 0 additional iterations and no salt (RFC 9276, https://www.rfc-editor.org/rfc/rfc9276)

### Aging and Scavenging

Removes stale dynamically-registered records:
- **No-refresh interval** (default 7 days): suppress refresh writes to AD
- **Refresh interval** (default 7 days): window for record refresh
- Total record lifetime before scavenging = no-refresh + refresh = 14 days
- Must be enabled at BOTH server level AND zone level
- Keep no-refresh + refresh equal to or less than the DHCP lease duration (Microsoft guidance)
- Scavenge each zone from one server (`Set-DnsServerZoneAging -ScavengeServers`); confirm runs with event ID 2501
- Only dynamic records (non-zero timestamp) are eligible

```powershell
Set-DnsServerScavenging -ScavengingState $True -ScavengingInterval 7.00:00:00
Set-DnsServerZoneAging -ZoneName "contoso.com" -Aging $True
```

## Key PowerShell Cmdlets

```powershell
# Zone management
Add-DnsServerPrimaryZone -Name "example.com" -ReplicationScope "Forest"
Add-DnsServerSecondaryZone -Name "partner.com" -ZoneFile "partner.com.dns" -MasterServers 10.1.1.53
Add-DnsServerConditionalForwarderZone -Name "cloud.com" -MasterServers "10.1.1.53" -ReplicationScope "Domain"

# Records
Add-DnsServerResourceRecord -ZoneName "example.com" -A -Name "www" -IPv4Address "10.0.0.10"
Get-DnsServerResourceRecord -ZoneName "example.com" -RRType "A"

# Forwarders
Set-DnsServerForwarder -IPAddress "8.8.8.8","8.8.4.4" -UseRootHint $True

# DNSSEC
Invoke-DnsServerZoneSign -ZoneName "example.com" -SignWithDefault -Force
Get-DnsServerDnsSecZoneSetting -ZoneName "example.com"

# Policies
Add-DnsServerClientSubnet -Name "InternalSubnet" -IPv4Subnet "10.0.0.0/8"
Add-DnsServerZoneScope -ZoneName "example.com" -Name "InternalScope"
Add-DnsServerQueryResolutionPolicy -Name "InternalPolicy" -Action ALLOW -ClientSubnet "eq,InternalSubnet" -ZoneScope "InternalScope,1" -ZoneName "example.com"

# Diagnostics
Get-DnsServerStatistics
Set-DnsServerDiagnostics -Queries $True -Answers $True
```

## Troubleshooting Event IDs

| Event ID | Description |
|---|---|
| 4000 | Cannot open Active Directory -- zone data unavailable |
| 4007 | Cannot find AD -- disabling AD zones |
| 4013 | Waiting for AD DS initialization |
| 4015 | Critical error from Active Directory |
| 1014 (client) | Name resolution timed out |

## Common Pitfalls

1. **Scavenging not enabled at both levels** -- Scavenging requires enablement at server level AND zone level. Missing either means no cleanup.
2. **Scavenging too aggressive** -- A refresh interval shorter than the time clients take to re-register deletes records for active clients. Keep no-refresh + refresh equal to or less than the DHCP lease duration.
3. **Static records aged out** -- Manually created records have timestamp 0 (exempt). But `dnscmd /ageallrecords` makes ALL records eligible -- use with caution.
4. **DNS Policies invisible in GUI** -- DNS Policies are PowerShell-only. Admins using only DNS Manager will not see configured policies.
5. **Conditional forwarder not AD-replicated** -- If not using `-ReplicationScope`, conditional forwarders must be configured on each DNS server manually.
6. **Forwarders unresponsive on 2022 and later** -- If no forwarder answers, the server keeps using only the first server in the dynamic list until the DNS service restarts. Disable reordering (`Set-DnsServerForwarder -EnableReordering $false`) to cycle through all forwarders.
7. **DoH bypasses transport filters** -- DNS policies filtering on Transport Protocol (for example `EQ,TCP`) do not match DoH queries.
8. **DNSSEC DS record not updated at parent** -- After KSK rollover, the DS record at the parent zone must be updated manually. Failure causes validation failures.

## DNS over HTTPS (Server 2025)

Requires KB5094125 (2026-06) or later and a server certificate (Server Authentication EKU, SAN matching the URI host, private key without strong protection).

```powershell
netsh http add sslcert ipport=0.0.0.0:443 certhash=<thumbprint> appid="{<guid>}"
Set-DnsServerEncryptionProtocol -EnableDoh $true -UriTemplate "https://dns.contoso.com:443/dns-query"
Restart-Service -Name DNS
Get-DnsServerEncryptionProtocol
```

- Event ID 822 confirms the listener; 823-826 are startup failures. Counters: `\DNS-over-HTTPS\*`.
- Plain port 53 keeps answering unless you disable it. Forwarders, zone transfers and (by default) dynamic updates stay unencrypted.
- Source: https://learn.microsoft.com/en-us/windows-server/networking/dns/enable-dns-over-https-server

## Official Vendor Sources
Cite and fetch only these domains for Windows DNS Server; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`, `www.microsoft.com`, `microsoft.com`, `techcommunity.microsoft.com/blog`
- Key pages: https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later, https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c, https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389

## Post-Quantum Cryptography (PQC)

As of December 2026, Windows DNS Server has no DNS-specific PQC feature; DoH (server on 2025 with KB5094125+, client on 2022+/Windows 11) inherits SChannel, whose hybrid `x25519_mlkem768` groups exist in 2026 updates but are off by default. DNSSEC supports only RSA/ECDSA.

- **Always enable hybrid groups in SChannel** (`Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0`, or the ECC Curve Order GPO) before relying on DoH for confidentiality; the order is system-wide, so pilot first.
- **Never treat forwarder traffic as protected** -- upstream queries are still plaintext port 53; encrypt via a DoT/DoH-capable forwarder if needed.
- **Never wait on PQC DNSSEC** -- no algorithm is standardized or supported; keep ECDSAP256SHA256 + NSEC3. GSS-TSIG/Kerberos updates are symmetric and low risk.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, SChannel KB levels, verification and interim hardening.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 2016 | `references/versions/2016.md` | DNS policies, RRL, DANE, unknown records; support ends 2027-01-12 |
| 2019 | `references/versions/2019.md` | No DNS Server changes listed; support to 2029-01-09 |
| 2022 | `references/versions/2022.md` | Client-side DoH, forwarder reordering behavior |
| 2025 | `references/versions/2025.md` | Server-side DoH |

## Reference Files

- `references/architecture.md` -- AD-integrated zones, replication, DNS policies, zone scopes, DNSSEC key management
- `references/best-practices.md` -- Aging/scavenging, forwarder design, split-brain, PowerShell management, secure dynamic updates
- `references/encryption.md` -- Storage (zones, DNSSEC keys) and transport (DoH, zone transfer, updates) encryption, PQ status, actions, sources
- `references/pqc-security.md` -- PQC: DoH over SChannel hybrid ML-KEM, DNSSEC status, verification
