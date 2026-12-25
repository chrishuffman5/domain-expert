---
name: ipsec
description: "Expert coverage of IPsec/IKEv2 VPN across all platforms: IKEv2 negotiation, ESP, crypto suite selection, CNSA 1.0/2.0 compliance, vendor-specific configuration (Cisco, PAN-OS, FortiOS, StrongSwan), DMVPN, ADVPN, VTI, troubleshooting, and interoperability. Use for \"IPsec\", \"IKEv2\", \"site-to-site VPN\", \"crypto map\", \"VTI\", \"DMVPN\", \"ADVPN\", \"IKE proposal\", \"ESP\", \"DH group\", \"PFS\", \"NAT-T\", \"DPD\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `vpn` skill."
license: MIT
---

# IPsec/IKEv2

This skill covers IPsec/IKEv2 VPN across all major platforms. Areas of expertise include:

- IKEv2 protocol mechanics (IKE_SA_INIT, IKE_AUTH, CREATE_CHILD_SA)
- ESP encapsulation (tunnel mode, transport mode)
- Crypto suite selection (CNSA 1.0 current, CNSA 2.0 post-quantum transition)
- Vendor-specific configuration: Cisco IOS-XE, Cisco ASA, Cisco FTD, PAN-OS, FortiOS, StrongSwan
- Route-based VPN (VTI) vs policy-based (crypto map)
- Dynamic VPN architectures (DMVPN, ADVPN)
- NAT Traversal (NAT-T), DPD, PFS, anti-replay
- Multi-vendor interoperability troubleshooting

## Current Versions and Standards (as of December 2026)

- **strongSwan 6.2.0** is the latest release. It removes 3DES and SHA-1 from the default proposals; since 6.1.0 IKEv1 is disabled by default and will be removed later. Both releases fix numerous CVEs, so upgrade older 6.x.
- **libreswan 5.4.2** (2026-11-16). ML-KEM-768 since 5.4; 5.4.2 fixes an IKE_INTERMEDIATE additional-key-exchange bypass (CVE-2026-115846), so never stay on 5.4.0/5.4.1 with PQ enabled. IKEv1 is dropped by default since 5.0.
- **IKEv1** is deprecated by RFC 9395, which also updates the algorithm requirements of RFC 8221 (ESP/AH) and RFC 8247 (IKEv2).
- **NIST SP 800-77 Rev. 1** (June 2020) is the current NIST IPsec VPN guide; it predates the PQ standards.
- **ML-KEM for IKEv2** is still draft-ietf-ipsecme-ikev2-mlkem-09: approved and in the RFC Editor queue, with no RFC number yet.

## How to Approach Tasks

1. **Classify**: Configuration, troubleshooting, algorithm selection, or architecture design
2. **Identify platforms**: Which vendors are involved? Multi-vendor interop requires careful proposal matching
3. **Load context** from `references/` for deep protocol knowledge and best practices
4. **Analyze** with protocol-level understanding (not just config templates)
5. **Recommend** with platform-specific CLI and caveats

## Crypto Suite Recommendations

### CNSA 1.0 (Use Today)
```
IKE: AES-256-GCM + PRF_HMAC_SHA2_384 + ECP-384 (Group 20)
ESP: AES-256-GCM-16 + PFS Group 20
```

### CNSA 2.0 / Post-Quantum (VPNs: support and prefer by 2026, exclusive by 2030)
```
IKE: AES-256-GCM + PRF_HMAC_SHA2_384 + ECP-384 (Group 20) + ADDKE1 ML-KEM-1024 (RFC 9370 hybrid)
ESP: AES-256-GCM-16 + PFS Group 20 + ADDKE1 ML-KEM-1024
```
ML-KEM-768 is the common commercial choice; ML-KEM-1024 is the CNSA 2.0 requirement. See the PQC section below.

### Avoid
- DH Groups 1, 2, 5, 22, 23, 24 (broken/weak)
- MD5 or SHA-1 for integrity/PRF
- DES or 3DES
- IKEv1 (deprecated, RFC 9395)

## Vendor Configuration Patterns

### Route-Based VPN (VTI) -- Preferred
VTI creates a routable tunnel interface. Supports dynamic routing (OSPF, BGP) over tunnel. Simpler than crypto maps.

**Cisco IOS-XE:**
```
crypto ikev2 proposal PROP
  encryption aes-cbc-256
  integrity sha384
  group 20

crypto ikev2 profile PROFILE
  match identity remote address <peer-ip>
  authentication remote pre-share
  authentication local pre-share
  keyring local KEYRING
  dpd 30 5 periodic

crypto ipsec transform-set TS esp-aes-gcm-256
  mode tunnel

crypto ipsec profile IPSEC-PROF
  set transform-set TS
  set ikev2-profile PROFILE
  set pfs group20

interface Tunnel1
  ip address 10.255.0.1 255.255.255.252
  tunnel source GigabitEthernet0/0
  tunnel destination <peer-ip>
  tunnel mode ipsec ipv4
  tunnel protection ipsec profile IPSEC-PROF
```

**PAN-OS:** IKE Crypto Profile + IKE Gateway + IPsec Crypto Profile + IPsec Tunnel (tunnel.x interface). See `references/architecture.md` for full config.

**FortiOS:** `config vpn ipsec phase1-interface` + `config vpn ipsec phase2-interface`. Route-based by default (creates tunnel interface).

**StrongSwan:** `swanctl.conf` with connections/children blocks. See `references/architecture.md`.

### Policy-Based VPN (Crypto Map) -- Legacy
Uses ACLs to define "interesting traffic." Harder to scale. No dynamic routing over tunnel.

## Deployment Topologies

### Point-to-Point
Two gateways, fixed peers, static or BGP routing. Simplest topology.

### Hub-and-Spoke
Central hub with per-spoke tunnels. Spoke-to-spoke via hub unless shortcuts.

### DMVPN (Cisco)
mGRE + IPsec + NHRP + dynamic routing:
- Phase 1: mGRE on the hub only, static spoke tunnels; all traffic via hub
- Phase 2: mGRE on every site; dynamic spoke-to-spoke tunnels, no summarization toward the spokes
- Phase 3: NHRP redirect and shortcut switching; direct spoke-to-spoke tunnels with summarized routes. Requires `ip nhrp redirect` on the hub and `ip nhrp shortcut` on the spokes
- Scales to thousands of spokes

### ADVPN (Fortinet/Juniper)
Hub notifies spokes of better paths via IKEv2 extensions:
- Hub: `set auto-discovery-sender enable`
- Spoke: `set auto-discovery-receiver enable`
- Spokes establish direct IPsec SAs after hub-facilitated discovery
- ADVPN 2.0 (FortiOS 7.6+): Enhanced shortcut management for multiple underlays

## Troubleshooting

### Phase 1 Failures
- **Proposal mismatch**: Most common. Verify both sides have overlapping encryption + integrity + DH group + PRF.
- **Auth failure**: PSK case-sensitive mismatch, cert untrusted, wrong identity type (FQDN vs IP)
- **Reachability**: UDP/500 and UDP/4500 must be open. ESP (protocol 50) for non-NAT-T.
- **Clock skew**: Wrong clocks break certificate validity checks. NTP critical.

### Phase 2 Failures
- **PFS mismatch**: The first Child SA is keyed from IKE_AUTH without a separate key exchange, so a DH group mismatch often appears only at the first Child SA rekey (typically NO_PROPOSAL_CHOSEN or INVALID_KE_PAYLOAD).
- **Traffic selector mismatch**: Subnet disagreement between peers. Check local/remote selectors.
- **Anti-replay drops**: Increase replay window to 512 or 1024 for high-throughput or asymmetric routing.

### Debug Commands by Vendor

**Cisco IOS-XE:** `debug crypto ikev2 protocol` / `show crypto ikev2 sa` / `show crypto ipsec sa`
**Cisco ASA:** `debug crypto ikev2 protocol 255` / `show crypto ikev2 sa` / `show vpn-sessiondb l2l`
**FortiOS:** `diagnose debug application ike -1` + `diagnose vpn tunnel list` + `diagnose vpn ike gateway list`
**PAN-OS:** `show vpn ike-sa` / `show vpn ipsec-sa` / `test vpn ike-sa gateway <name>`
**StrongSwan:** `swanctl --list-sas` / `swanctl --log` / `journalctl -u strongswan`

## Best Practices

1. **Use IKEv2 exclusively** -- Disable IKEv1/ISAKMP where not required
2. **Route-based (VTI) over policy-based (crypto map)** for dynamic routing and simpler management
3. **Enable NAT-T on all configurations** even if NAT not currently present
4. **Certificate auth over PSK** for large deployments (>10 tunnels)
5. **Enable PFS on all Child SAs** -- DH Group 20 or higher
6. **DPD on all tunnels** -- 30-60s interval, restart action
7. **Unique traffic selectors per Child SA** for simpler troubleshooting
8. **Test DPD behavior** -- Simulate peer failure to verify cleanup and re-initiation

## Common Pitfalls

1. **AEAD with integrity algorithm**: When using AES-GCM (AEAD), do NOT include a separate integrity algorithm in the same IKE proposal. Include an explicit PRF instead.
2. **Crypto map vs VTI mixing**: Don't mix both approaches on the same interface or for the same peer.
3. **NAT-T keepalive timeout**: If NAT device has aggressive timeout, increase keepalive frequency or enable keepalives on both sides.
4. **IKEv1/IKEv2 mismatch**: Some legacy peers require IKEv1. Verify compatibility before assuming IKEv2.
5. **Certificate EKU**: Server certs need serverAuth, client certs need clientAuth in Extended Key Usage.

## Official Vendor Sources
Cite and fetch only these domains for IPsec; anything else needs owner vetting.
- Vendor: IETF (protocol standards) and the strongSwan project (reference implementation)
- Domains: `www.rfc-editor.org`, `datatracker.ietf.org`, `csrc.nist.gov`, `docs.strongswan.org`, `strongswan.org`, `github.com/strongswan`, `libreswan.org`, `github.com/libreswan`
- Platform rows: cite each covered vendor's own docs only (Cisco `blogs.cisco.com`, Palo Alto `docs.paloaltonetworks.com`, Fortinet `docs.fortinet.com`); deeper claims belong in those vendors' skills.
- Key pages: https://www.rfc-editor.org/rfc/rfc9370, https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem, https://docs.strongswan.org/docs/latest/config/proposals.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, hybrid IKEv2 uses RFC 9370 additional key exchanges carried in RFC 9242 IKE_INTERMEDIATE, with ML-KEM transform IDs 35/36/37 defined in draft-ietf-ipsecme-ikev2-mlkem-09 (in the RFC Editor queue, not yet an RFC); RFC 8784 PPK is the fallback. Shipping: IOS XE 26.1+, PAN-OS 11.2+, FortiOS 7.6.1+, strongSwan 6.0+, libreswan 5.4+ (ML-KEM-768); ASA 9.25 / FTD 10.5 on roadmap. Other platforms (Check Point, Sophos): see their own skills.

- Always keep a classical group in IKE_SA_INIT and add ML-KEM as ADDKE1 (hybrid); never put ML-KEM-768/1024 alone in IKE_SA_INIT over UDP, because IKE_SA_INIT cannot be fragmented.
- Always enable IKE fragmentation and match every ADDKE round in order on both peers for IKE and Child SA proposals; mismatches often fail only at rekey.
- Never use pre-standard Kyber or experimental KEMs (Frodo, BIKE, HQC) toward third parties; their IDs do not interoperate with ML-KEM peers.
- Use RFC 8784 PPK (random, unique per peer pair) where a peer lacks RFC 9370, and switch "optional" to "required" once all peers are upgraded so downgrades are not silent.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for standards status, vendor matrix, IOS XE/strongSwan config and verification.

## Reference Files

- `references/architecture.md` -- Protocol details, IKEv2 exchange mechanics, ESP/AH, vendor configs (Cisco IOS-XE, ASA, PAN-OS, FortiOS, StrongSwan), deployment topologies.
- `references/pqc-security.md` -- PQC: RFC 8784/9242/9370, ML-KEM IKEv2 draft, vendor support matrix, IOS XE and strongSwan config, verification. Read for any post-quantum or CNSA 2.0 question.
- `references/encryption.md` -- Key/secret storage, ESP/IKE transport defaults, PQ status, actions, sources.
- `references/best-practices.md` -- Algorithm recommendations (CNSA 1.0/2.0), lifetime settings, DPD, anti-replay, general VPN design principles.
