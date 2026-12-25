---
name: cisco-secure-client
description: "Expert coverage of Cisco Secure Client (formerly AnyConnect): VPN protocols (SSL/DTLS/IKEv2), modular architecture, SAML authentication, DAP, split tunneling, Always-On VPN, TND, ISE Posture, Secure Firewall Posture, deployment methods, and troubleshooting with DART. Use for \"Cisco Secure Client\", \"AnyConnect\", \"DTLS\", \"DAP\", \"dynamic access policy\", \"TND\", \"trusted network detection\", \"Always-On VPN\", \"split tunneling\", \"Cisco VPN client\", \"DART\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `vpn` skill."
license: MIT
---

# Cisco Secure Client

This skill covers Cisco Secure Client (formerly AnyConnect Secure Mobility Client). Areas of expertise include:

- VPN protocols: SSL/TLS with DTLS, IPsec/IKEv2
- Modular architecture: VPN, Umbrella, AMP Enabler, ISE Posture, Secure Firewall Posture, NVM, ZTA
- Authentication: SAML (Azure AD/Entra ID, Okta, Ping), certificate, LDAP, RADIUS/MFA (Duo)
- DAP (Dynamic Access Policies) for per-session access control
- Split tunneling: include, exclude, dynamic (FQDN-based), per-app (mobile)
- Always-On VPN and Trusted Network Detection (TND)
- Posture assessment (Secure Firewall Posture/HostScan, ISE Posture)
- Deployment methods: web deploy, pre-deploy (MSI/PKG), MDM
- Headend configuration: ASA and FTD
- Profile XML configuration
- Troubleshooting with DART and debug commands

**Current version (as of December 2026):** 5.1.20.333 (released 2026-09-11) is the newest release in the 5.1 release notes; check the download page for a later build or a suggested-release mark. All 5.x fixes ship in 5.1.x only, so 5.0.x clients must upgrade. Caution: Cisco advises SAML external-browser users not to upgrade to build 5.1.17.3382; use a later build.

## How to Approach Tasks

1. **Classify**: Deployment, authentication configuration, split tunneling, posture, or troubleshooting
2. **Identify headend**: ASA or FTD? Version matters for available features
3. **Load context** from `references/architecture.md` for module details and protocol mechanics
4. **Analyze** using Secure Client-specific knowledge
5. **Recommend** with ASA CLI examples or FMC GUI paths as appropriate

## VPN Protocols

### SSL/TLS with DTLS (Primary)
- **TLS (TCP 443)**: Initial connection and fallback. Set TLS 1.2 as the headend minimum; TLS 1.3 needs ASA 9.19(1)+ and client 5.0.01242+
- **DTLS (UDP 443)**: Preferred data transport. Avoids TCP-over-TCP retransmission issues. Use DTLS 1.2; do not rely on DTLS 1.0.
- Protocol flow: TLS establishes control channel -> DTLS negotiated in parallel -> data over DTLS; TLS fallback if UDP/443 blocked

### IPsec/IKEv2
- Supported on ASA and FTD headends (on FTD, enabled per access interface in the remote access VPN policy)
- Client-side IKEv2 is included with the Advantage license on Windows, macOS and Linux

## Module Architecture

| Module | Function | License |
|---|---|---|
| VPN | Core remote access | Advantage, Premier or VPN Only |
| Umbrella | DNS-layer security off-network (Windows, macOS) | Advantage or Premier, plus Umbrella licensing |
| AMP Enabler | Deploy Cisco Secure Endpoint (not on macOS from 5.1.10) | Secure Endpoint licensing |
| ISE Posture | Endpoint compliance for ISE NAC | Premier for most features (CoA and ACIDex: Advantage) |
| Secure Firewall Posture | Posture for ASA/FTD (formerly HostScan) | Premier |
| NVM | Endpoint flow telemetry (IPFIX) | Premier |
| ZTA | Per-app zero trust access | Cisco Secure Access |
| Start Before Login | VPN before Windows login | Advantage (Windows) |

Tiers are **Advantage**, **Premier** and the perpetual **VPN Only**. TND and Always-On need Advantage (Always-On: Windows and macOS only). SAML SSO and the external browser package need Premier or VPN Only. Release 5.1.20 also added an Endpoint Data Loss Prevention capability (Windows and macOS predeploy, Apple silicon only on Mac).

## Authentication

### SAML (Recommended for SSO)
```
! ASA: SAML with Azure AD
webvpn
  saml idp https://sts.windows.net/<tenant>/
    url sign-in https://login.microsoftonline.com/<tenant>/saml2
    url sign-out https://login.microsoftonline.com/<tenant>/saml2
    trustpoint idp AZURE-SAML
    trustpoint sp SELF-SIGNED

tunnel-group CORP-VPN webvpn-attributes
  authentication saml
  saml identity-provider https://sts.windows.net/<tenant>/
```

**Embedded vs system browser**: this is a headend setting, not a client profile XML element. Select the default OS browser on the connection profile (in FMC, together with the external browser package object) to get true SSO (biometric, hardware tokens, existing browser sessions).

### Certificate + SAML (Dual Auth)
```
tunnel-group CORP-VPN webvpn-attributes
  authentication saml certificate    ! Certificate first, then SAML
```
Satisfies both device trust (certificate) and user identity (SAML).

### RADIUS with MFA (Duo)
Duo Authentication Proxy intercepts RADIUS, performs primary AD auth, then Duo second factor (push, TOTP, SMS).

## DAP (Dynamic Access Policies)

Dynamically adjusts per-session access based on endpoint attributes and group membership:

1. User connects and authenticates
2. ASA evaluates all DAP records against user/endpoint attributes
3. Matching records merged/aggregated
4. Final policy applied: ACLs, group policies, bookmarks, or terminate

**Key attributes**: `endpoint.os.version`, `endpoint.av.product-name`, `endpoint.disk.encrypted`, `aaa.ldap.memberOf`, `aaa.radius.class`

**Example**: Deny access if disk is not encrypted:
```
dynamic-access-policy-record REQUIRE-ENCRYPTION
  action terminate
  message "Disk encryption required."
! Condition: endpoint.disk.encrypted = false
```

## Split Tunneling

### Include List (Tunneled Only)
Only specified subnets via VPN; all else to local network:
```
access-list SPLIT-INCLUDE permit ip 10.0.0.0 255.0.0.0 any
group-policy GP attributes
  split-tunnel-policy tunnelspecified
  split-tunnel-network-list value SPLIT-INCLUDE
```

### Exclude List (All Except)
All traffic via VPN except specified destinations. List the excluded networks as the ACL network (source) entries:
```
access-list SPLIT-EXCLUDE standard permit 192.168.1.0 255.255.255.0
group-policy GP attributes
  split-tunnel-policy excludespecified
  split-tunnel-network-list value SPLIT-EXCLUDE
```

### Dynamic Split Tunneling (FQDN-based)
Exclude FQDNs (e.g., `zoom.us`, `microsoft.com`) dynamically using the `dynamic-split-exclude-domains` custom attribute. It is defined under `webvpn`, given a named value, and referenced from the group policy; verify the exact syntax in the ASA VPN configuration guide for your release:
```
group-policy GP attributes
  anyconnect-custom dynamic-split-exclude-domains value EXCLUDED-DOMAINS
```

## Always-On VPN
```xml
<AlwaysOn>true</AlwaysOn>
<AllowVPNDisconnect>false</AllowVPNDisconnect>
<CaptivePortalRemediationBrowserFailover>true</CaptivePortalRemediationBrowserFailover>
```
VPN auto-connects; traffic blocked when disconnected (or fail-open per policy).

## Trusted Network Detection (TND)

Auto-connect/disconnect based on network trust:
```xml
<TrustedNetworkPolicy>Disconnect</TrustedNetworkPolicy>
<UntrustedNetworkPolicy>Connect</UntrustedNetworkPolicy>
<TrustedDNSDomains>corp.example.com</TrustedDNSDomains>
<TrustedDNSServers>10.1.0.1,10.1.0.2</TrustedDNSServers>
```

Detection methods: DNS domain match, DNS server match, trusted HTTPS server probe.
TND is client-side only (no ASA/FTD config needed). Only triggers on network change events.

## Posture

### Secure Firewall Posture (HostScan)
Checks OS version, AV presence/definitions, personal firewall, disk encryption, registry keys, process presence. Results evaluated in DAP on ASA.

### ISE Posture
Full ISE-based compliance with RADIUS CoA for dynamic policy:
1. Client connects -> ISE Posture module checks compliance
2. ISE returns: Compliant, Non-Compliant, or Unknown
3. CoA pushes updated policy to ASA/FTD/switch
4. Non-compliant: remediation portal or quarantine

## Deployment

### Web Deploy
User browses to `https://vpn.example.com`; downloads and installs client.
```
webvpn
  enable outside
  anyconnect image disk0:/cisco-secure-client-win-5.1.20.333-webdeploy-k9.pkg 1
  anyconnect enable
```

### Pre-Deploy (MDM/SCCM/GPO)
Silent install: `msiexec /package cisco-secure-client-*.msi /quiet /norestart`

## Troubleshooting

### DART (Diagnostic and Reporting Tool)
Primary troubleshooting tool. Collects all module logs + system info -> zip file.
- Windows: `%ProgramFiles%\Cisco\Cisco Secure Client\DART\dartui.exe`
- macOS: `/Applications/Cisco/DART.app`

### Common Issues
- **Certificate invalid**: Headend cert not trusted. Deploy CA cert via GPO/MDM or use public cert.
- **DTLS unavailable**: UDP/443 blocked. Falls back to TLS. Check firewall/NAT.
- **Split tunnel not working**: DAP may override group policy. Check `show vpn-sessiondb detail anyconnect filter name <user>`.
- **SAML failure**: Check IdP metadata, certificate expiry, clock sync.
- **Connection stuck**: Check TCP/443 and UDP/443 reachability. Run DART for vpn.log.

### ASA Debug Commands
```
debug webvpn anyconnect 255        # Secure Client protocol
debug webvpn saml 25               # SAML flow
debug aaa authentication 255       # AAA events
show vpn-sessiondb anyconnect      # Active sessions
show vpn-sessiondb detail anyconnect filter name <user>
show webvpn group-policy           # Group policy summary
show run tunnel-group <name>       # Tunnel group config
```

## Common Pitfalls

1. **DTLS disabled by firewall**: Many corporate firewalls block UDP/443. Performance drops significantly in TLS-only mode. Ensure UDP/443 is open.
2. **DAP overriding split tunnel**: DAP rules take precedence over group policy. If split tunneling isn't working, check DAP configuration.
3. **SAML certificate expiry**: SAML signing certificates expire. Calendar reminders for renewal.
4. **Always-On with captive portals**: Configure CaptivePortalRemediationBrowserFailover to allow hotel/airport captive portal access.
5. **ARM64 Windows**: Windows 11 ARM64 is supported except for Network Access Manager and ThousandEyes; Windows 10 ARM64 support ended in 5.1.2.

6. **Upgrade surprises**: the Start Before Login preference was removed in 5.1.13, the Linux script installer was replaced by RPM/DEB packages in 5.1.15, and 5.1.17 removed non-PFS RSA cipher suites in FIPS mode.

## Official Vendor Sources
Cite and fetch only these domains for Cisco Secure Client; anything else needs owner vetting.
- Vendor: Cisco
- Domains: `www.cisco.com`, `blogs.cisco.com`, `sec.cloudapps.cisco.com`, `github.com/CiscoDevNet`
- Key pages: https://www.cisco.com/c/en/us/td/docs/security/vpn_client/anyconnect/Cisco-Secure-Client-5/release/notes/release-notes-cisco-secure-client-5-1.html, https://www.cisco.com/c/en/us/td/docs/security/vpn_client/anyconnect/Cisco-Secure-Client-5/feature/guide/cisco-secure-client-features-licenses-and-oss-release-5.html, https://github.com/CiscoDevNet/terraform-provider-fmc/blob/main/docs/resources/vpn_ra.md, https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap

## Post-Quantum Cryptography (PQC)

As of 2026-12, Secure Client has no PQC key exchange in TLS, DTLS or IKEv2; Cisco's roadmap places ML-KEM/ML-DSA for remote-access TLS/DTLS on ASA/FTD 11.0 (2H 2027), with DTLS gated on DTLS 1.3 in OpenSSL.

- Always treat SSL/DTLS and IKEv2 remote-access sessions as harvest-now-decrypt-later exposed today; route the highest-value data over paths that already negotiate hybrid ML-KEM.
- Always harden the headend now (TLS 1.2+ / 1.3, AES-256-GCM, group 20+, short-lived ECDSA P-384 certs) so PQC is an additive change later.
- Never claim PQC protection from the client version alone; the headend decides what is negotiated.

Read `references/encryption.md` for storage and transport encryption (config secrets, key stores, TLS/SSH/IPsec), PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, verification (DART, `show vpn-sessiondb`) and interim hardening.

## Reference Files

- `references/architecture.md` -- Module details, VPN protocols (SSL/DTLS/IKEv2), deployment methods, SAML config, DAP, split tunneling, TND, posture, platform support, version reference.
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor PQC status by version, configuration, verification, interim hardening. Read for any PQC, ML-KEM, PPK or CNSA 2.0 question.
- `references/encryption.md` -- Config/secret storage encryption (master key, password types), transport encryption (TLS/SSH/IPsec), post-quantum status, actions, vendor sources. Read for any encryption, FIPS or hardening-of-crypto question.
