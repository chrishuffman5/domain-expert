# Cisco Secure Client Architecture Reference

## Rebranding
- AnyConnect 4.x -> Cisco Secure Client 5.x (2022)
- Package names: `cisco-secure-client-*` (was `anyconnect-*`)
- Profile XML still uses AnyConnect schema for backward compatibility
- Headend CLI still uses `anyconnect` in many commands

## VPN Protocol Details

### SSL/TLS + DTLS
- TLS (TCP 443): Control channel and data fallback
- DTLS (UDP 443): Preferred data transport
- DTLS avoids TCP-over-TCP retransmission
- Set TLS 1.2 as the headend minimum; TLS 1.3 needs ASA 9.19(1)+ and client 5.0.01242+
- Use DTLS 1.2; do not rely on DTLS 1.0

### Protocol Flow
1. Client connects TCP/443 (TLS)
2. Headend sends DTLS parameters in TLS channel
3. Client opens UDP/443 DTLS session in parallel
4. Data flows over DTLS; control on TLS
5. If DTLS fails, data falls back to TLS automatically

### IPsec/IKEv2
- Supported on ASA and FTD headends
- IKEv2 for key exchange; ESP tunnel for data
- Better performance than SSL for high throughput
- On FTD: enable IPsec IKEv2 on the access interface in the remote access VPN policy

## Headend Platforms

| Platform | Protocols | Management |
|---|---|---|
| Cisco ASA | SSL/DTLS, IKEv2 | ASDM, CLI, Security Cloud Control |
| Cisco FTD | SSL/DTLS, IKEv2 | FMC, FDM, Security Cloud Control |
| Catalyst SD-WAN | SSL (client VPN) | vManage |
| Cisco Secure Access | Cloud ZTNA + VPN | Dashboard |

## Authentication Methods

### SAML 2.0
- Azure AD/Entra ID, Okta, Ping Identity
- System browser support: true SSO with biometric, hardware tokens
- External (system) browser is selected on the headend connection profile, not in the client profile XML

### Certificate
- Machine cert for device trust
- Dual auth: cert + SAML for device AND user trust

### LDAP / Active Directory
```
aaa-server CORP-AD protocol ldap
aaa-server CORP-AD (inside) host 10.1.0.10
  ldap-base-dn dc=corp,dc=example,dc=com
  ldap-naming-attribute sAMAccountName
  ldap-login-dn cn=vpnbind,cn=Users,dc=corp,dc=example,dc=com
```

### RADIUS with MFA (Duo)
```
aaa-server DUO-RADIUS protocol radius
aaa-server DUO-RADIUS (inside) host 10.1.0.20
  key RADIUSSECRET
```

## DAP (Dynamic Access Policies)

### Evaluation Flow
1. User authenticates
2. ASA evaluates all DAP records against attributes
3. Matching records merged
4. Final policy: ACLs, bookmarks, group policy, or terminate

### Key Attributes
- `endpoint.os.version` -- OS version
- `endpoint.anyconnect.clientversion` -- Client version
- `endpoint.av.product-name` -- AV product
- `endpoint.disk.encrypted` -- Disk encryption
- `aaa.ldap.memberOf` -- AD group membership
- `aaa.radius.class` -- RADIUS class

## Split Tunneling

### Include (tunnel specified)
```
split-tunnel-policy tunnelspecified
split-tunnel-network-list value INCLUDE-ACL
```

### Exclude (exclude specified)
```
split-tunnel-policy excludespecified
split-tunnel-network-list value EXCLUDE-ACL
```

### Dynamic (FQDN-based)
```
anyconnect-custom dynamic-split-exclude-domains value "zoom.us,*.microsoft.com"
```

### Per-App VPN (Mobile)
iOS/Android: only specified app traffic through VPN. Configured via MDM.

## TND (Trusted Network Detection)

### Detection Methods
1. DNS domain match (DHCP DNS suffix)
2. DNS server match (configured DNS IPs reachable)
3. Trusted HTTPS server probe (URL returns expected certificate)

### Behavior
- Client-side only; no headend config needed
- Only triggers on network/interface change events
- Does NOT disconnect manually initiated VPN
- ZTA module: pauses ZTA on trusted network

## Posture

### Secure Firewall Posture (HostScan)
- Checks: OS version, AV, firewall, disk encryption, registry, processes
- Results evaluated in DAP on ASA
- `hostscan enable` on ASA

### ISE Posture
- Full compliance via ISE Policy Service Node
- RADIUS CoA for dynamic policy enforcement
- Compliant/Non-Compliant/Unknown status
- Most features need Secure Client Premier (CoA and ACIDex: Advantage), in addition to ISE licensing

## Deployment

### Web Deploy
```
webvpn
  enable outside
  anyconnect image disk0:/cisco-secure-client-*.pkg 1
  anyconnect enable
  tunnel-group-list enable
```

### Pre-Deploy
```
msiexec /package cisco-secure-client-*-core-vpn-predeploy-k9.msi /quiet /norestart
msiexec /package cisco-secure-client-*-isecposture-predeploy-k9.msi /quiet /norestart
```

## Platform Support (5.1.x, as of December 2026)

| Platform | Supported |
|---|---|
| Windows | Microsoft-supported Windows 11 and 10 (x64) |
| Windows 11 ARM64 | Yes, except Network Access Manager and ThousandEyes |
| macOS | 15 (5.1.6.103+), 26 (5.1.12.146+), 27 (5.1.20.333+) |
| Linux x86_64 | RHEL 9.x and 10.x; Ubuntu 22.04, 24.04, 26.04; SLES 15 (limited VPN, for ISE Posture installation) |
| Linux ARM64 | RHEL 9.x; Ubuntu 22.04, 24.04 (ZTA is beta) |
| iOS / Android | Separate mobile releases; check their own release notes |

## Version Reference

| Version | Date | Key changes |
|---|---|---|
| 5.1.20.333 | 2026-09-11 | macOS 27; Endpoint Data Loss Prevention; NAM machine-authentication fallback on smart card removal |
| 5.1.19.1862 | 2026-07-31 | Maintenance release |
| 5.1.18.314 | 2026-06-25 | Maintenance release |
| 5.1.17.3394 | 2026-05-11 | Maintenance release (SAML external-browser users: avoid 5.1.17.3382) |
| 5.1.16.194 | 2026-03-11 | Maintenance release |
| 5.1.15.287 | 2026-02-19 | Linux moves to RPM/DEB packages |
| 5.1.14.145 | 2025-12-19 | Maintenance release |
| 5.0.x | 2022-2023 | First releases under the Secure Client name; upgrade to 5.1.x |

## Licensing

| Tier | Covers |
|---|---|
| Advantage | VPN, IKEv2, TND, Always-On, SBL, basic endpoint context, 802.1X supplicant, FIPS |
| Premier | Advantage plus NVM, posture, clientless VPN (ASA 9.16 and earlier), Suite B, SAML |
| VPN Only (perpetual) | VPN, clientless VPN termination on ASA (9.16 and earlier), FIPS, Suite B, SAML; no Umbrella, ISE Posture, NVM or NAM |

Zero Trust Access is licensed through Cisco Secure Access.

Sources: https://www.cisco.com/c/en/us/td/docs/security/vpn_client/anyconnect/Cisco-Secure-Client-5/release/notes/release-notes-cisco-secure-client-5-1.html and https://www.cisco.com/c/en/us/td/docs/security/vpn_client/anyconnect/Cisco-Secure-Client-5/feature/guide/cisco-secure-client-features-licenses-and-oss-release-5.html

## Troubleshooting Commands (ASA)

```
debug webvpn anyconnect 255        # Protocol debug
debug webvpn saml 25               # SAML flow
debug aaa authentication 255       # AAA events
debug aaa authorization 255        # Authorization/DAP
debug crypto ikev2 protocol 255    # IKEv2 (if used)
show vpn-sessiondb anyconnect      # Active sessions
show vpn-sessiondb detail anyconnect filter name <user>
show crypto ca certificates        # Certificate details
```
