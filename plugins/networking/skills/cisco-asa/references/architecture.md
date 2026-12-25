# Cisco ASA Architecture Reference

## Security Levels

Interfaces assigned levels 0 (lowest/outside) to 100 (highest/inside):
- Higher -> Lower: Permitted by default (NAT may apply)
- Lower -> Higher: Denied unless permitted by ACL
- Same -> Same: Denied unless `same-security-traffic permit inter-interface`

## Operating Modes

### Routed Mode (Default)
- L3 router/gateway; each interface in separate subnet
- NAT typically required; supports all features (VPN, ACL, MPF, failover, clustering)

### Transparent Mode
- L2 bridge; no IP on data interfaces (management IP on BVI)
- Up to 250 bridge groups; ACLs, MPF inspection, ARP inspection supported
- Does NOT support: NAT, routing protocols, DHCP server, VPN termination

### Multiple Context Mode
- Independent virtual firewalls with own interfaces, ACLs, NAT, routing
- System context manages chassis; user contexts are independent firewalls
- Supports routed and transparent per context (not mixed)
- FTD does NOT support contexts

## Failover

### Active/Standby
- Active owns IP/MAC; standby synchronized
- Stateful: connections, NAT xlate, ARP, VPN tunnels, routing replicated
- VPN sessions survive failover
- Triggers: interface failure, hardware failure, process crash, manual
- Dedicated failover link (100Mbps+ recommended)

### Active/Active
- Requires multi-context mode
- Two failover groups; each active on different ASA
- Each group independently fails over
- VPN only on admin context (significant limitation)

## Clustering (Firepower 4100/9300, Secure Firewall 3100/4200)

- Up to 16 nodes as a single logical ASA (16 on 3100/4200 since 9.22); the limit is platform-dependent
- Control node: management plane, routing elections
- Data nodes: traffic forwarding via Spanned EtherChannel
- CCL (Cluster Control Link) for inter-node state

### VPN in Clustering
- **Centralized**: All VPN to control node only (no scaling)
- **Distributed S2S (IKEv2)**: VPN distributed across nodes; platform-dependent (Secure Firewall 4200 from 9.23(1), inter-site from 9.24(10))
- AnyConnect/RA VPN remains centralized

## Modular Policy Framework (MPF)

### Components
1. **Class-Map**: Traffic classifier (match criteria)
2. **Policy-Map**: Actions for matched traffic (inspect, set connection, police, priority, drop)
3. **Service-Policy**: Binds policy to interface or global

### Processing Order
Actions applied in predefined order: `set connection` -> `inspect` -> `police`

### Default Inspection Class
`class inspection_default` uses `match default-inspection-traffic`. Which inspections are actually enabled is set by the policy map; verify with `show running-config policy-map`.

## NAT (Same as FTD)

### Processing Order
1. Section 1 (Manual NAT, pre-auto): First match wins
2. Section 2 (Auto-NAT): Object-based, auto-ordered
3. Section 3 (Manual NAT, `after-auto`): Catch-all

## ASA 9.x Releases (as of December 2026)

| Release | Date | Highlights |
|---|---|---|
| 9.24(15) | 2026-12-16 | Live Protect vulnerability shields (refresh after upgrading to a fixed release); no hitless Active/Standby upgrade |
| 9.24(10) | 2026-09-21 | HTTP cut-through proxy removed; inter-site distributed S2S VPN; flow offload for asymmetric cluster traffic on 6100; multiple DHCPv6 relay link addresses |
| 9.22(3) | 2026-03-26 | ASAc high availability, SSH X.509 authentication, AES-256-GCM SSH cipher |
| 9.24(1) | 2025-12-03 | Secure Firewall 220, 6160, 6170; UEFI Secure Boot; AWS dual-arm clustering; ASDM 7.24 on Java 11; ASAv cannot downgrade |
| 9.23(1) | 2025-03-05 | Secure Firewall 1230/1240/1250; ACME for TLS device certificates; RADIUS Message-Authenticator; multiple context on 1200; distributed S2S VPN on 4200 clusters |

9.22(1.1) added the Secure Firewall 1210/1220 and 16-node clustering on 3100/4200. 9.16, 9.18, 9.20, 9.22, 9.23 and 9.24 all received fixed builds in the September 2026 hardening release (see SKILL.md).

The ASA with FirePOWER Services (SFR module) design is legacy; migrate it rather than extend it.

Source: https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asa_new_features.html and https://www.cisco.com/c/en/us/td/docs/security/asa/asa924/release/notes/asarn924.html

## ASDM
- Java-based GUI; all config equivalent to CLI
- ASDM 7.24 requires Oracle JDK 11; later Java versions are not compatible
- ASDM version tracks ASA version
- For complex environments use the CLI or Security Cloud Control (formerly CDO)

## ASA vs FTD Feature Comparison

| Feature | ASA | FTD |
|---|---|---|
| Security contexts | Yes (up to 250) | No |
| Snort IPS | No | Yes (Snort 3) |
| Application ID | No | Yes (AppID) |
| URL filtering | No | Yes (licensed) |
| SSL decryption | No | Yes |
| File/malware inspection | No | Yes (AMP) |
| User identity policy | No | Yes (ISE, AD, Azure AD) |
| ZTNA | No | Yes (7.4+) |
| Clientless WebVPN | No (removed in 9.17(1)) | No (clientless Zero Trust Access instead) |
| VPN load balancing | Yes | No |
| Distributed S2S VPN | Yes (cluster, IKEv2) | Yes on Secure Firewall 4200 clusters (10.0+) |
| New hardware support | Includes Secure Firewall 200, 1200, 3100, 4200, 6100 models | Same families; check the compatibility guide |
