# Fortinet SD-WAN Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Fortinet SD-WAN overlays are FortiOS IPsec tunnels, so the PQC capabilities are the FortiOS ones. This file covers what changes for SD-WAN overlays (hub-and-spoke, ADVPN, FortiManager, FortiSASE). The FortiOS facts below reuse what the `fortios` skill verified on 2026-12-04. Use that skill for full FortiOS CLI, deep-inspection and agentless-VPN detail.

## Quantum exposure inventory

| SD-WAN surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| Hub-spoke IPsec overlays (IKEv2/IKEv1 dial-up) | (EC)DH key exchange; PSK or certificate auth | Harvest-now-decrypt-later (HNDL): carrier/ISP recordings of every branch flow | **Urgent** |
| ADVPN / ADVPN 2.0 shortcut tunnels (spoke-to-spoke) | Same phase1 crypto as the parent overlay | HNDL | **Urgent** |
| FortiSASE PoP tunnels (SD-WAN member) | IPsec to Fortinet cloud | HNDL | High; vendor-controlled PoP side |
| BGP-on-loopback / overlay routing, health-check probes | Ride inside IPsec | Inherit tunnel protection | — |
| FortiManager (FGFM), FortiAnalyzer (OFTP), Fabric | TLS + device certificates | HNDL on config/log channels | Medium |
| Certificate-authenticated overlays (enterprise or Fortinet factory certs) | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |

## Vendor PQC status (FortiOS, as verified for the `fortios` skill)

| Capability | FortiOS version |
|---|---|
| IKEv2 additional key exchanges `addke1`..`addke7` with ML-KEM-512/768/1024 (RFC 9370) | 7.6.1+ (IKEv2 only) |
| RFC 8784 post-quantum preshared key (`ppk` disable/allow/require) | In the phase1-interface schema; first release [UNVERIFIED] |
| ML-DSA / SLH-DSA certificate authentication for IKEv2 | 8.0.0 |
| Hybrid PQC TLS in flow-mode SSL deep inspection; agentless VPN PQC | 7.6.5 |

SD-WAN-specific statements, such as ADVPN shortcut behaviour with `addke*`, FortiManager SD-WAN overlay template support, and FortiSASE PoP support, were not found in vendor documentation in this pass. [UNVERIFIED]

This skill covers FortiOS 7.2 through 7.6. **7.2 and 7.4 have no ML-KEM option**, so plan the upgrade to 7.6.1+ (preferably a mature 7.6.x patch) before you design PQ overlays.

## Configuration

### Overlay phase1 (hub and every spoke, FortiOS 7.6.1+)

```
config vpn ipsec phase1-interface
    edit "HUB1-INET"
        set ike-version 2              # addke* only appears with IKEv2
        set proposal aes256gcm-prfsha384
        set dhgrp 20 21
        set addke1 ml-kem-768          # confirm spelling on your build: set addke1 ?
        set fragmentation enable
    next
end
```

- **Always migrate overlays from IKEv1 to IKEv2 first.** Many older SD-WAN/ADVPN designs use IKEv1 dial-up, which has no `addke*`. Re-test `auto-discovery-*` (ADVPN) settings, `net-device`, and BGP-on-loopback after the IKE version change.
- **Match addke rounds on the hub and every spoke.** A dial-up hub phase1 serves all spokes, so a spoke with a mismatched or missing `addke1` fails to connect. FortiOS does not document an "optional" setting for a round. [UNVERIFIED]
- **ADVPN shortcuts:** shortcuts are negotiated from the spoke's own phase1 settings, so give every spoke the same `addke*` configuration. Confirm the shortcut SA shows the PQ round (see Verification). [UNVERIFIED that shortcuts always inherit addke]
- **Prefer ML-KEM values.** Never use `kyber*`, `frodo-*`, `bike-*` or `hqc*` toward non-Fortinet peers, because those are pre-standard or experimental.

### Rollout pattern that suits SD-WAN

Do not flip production overlays in place. Instead:

1. Upgrade the hub(s), then the spokes, to 7.6.1+.
2. Add a **parallel PQ overlay** per transport (a new phase1 with `addke1`) and add it as an SD-WAN member in the same zone. Give it a better cost/priority than the classical overlay.
3. Use SD-WAN rules and health checks to steer traffic onto the PQ member. The classical overlay stays as automatic fallback.
4. Retire the classical overlays once all spokes run on PQ members, so no branch can silently fall back.

In FortiManager, if the SD-WAN overlay or IPsec templates do not expose `addke*`, push it with a CLI template. [UNVERIFIED template field support]

### Where peers lack ML-KEM

Use RFC 8784 PPK (`set ppk require`, `ppk-identity`, `ppk-secret`) toward third-party peers that support it. The syntax is in the `fortios` skill.

## Verification

```
diagnose vpn ike gateway list name HUB1-INET     # 8.0 shows "PQC-KEM (IKE): yes"
diagnose vpn ike gateway list | grep -i -E 'name|addke|PQC'
diagnose debug application ike -1 ; diagnose debug enable   # watch IKE_INTERMEDIATE exchange
diagnose sys sdwan member                        # PQ overlay is an active member
diagnose sys sdwan service                       # rules steer to the PQ member
```

- On 7.6.x builds without the `PQC-KEM` field, use the IKE debug output to confirm the additional key exchange. [UNVERIFIED exact 7.6 output]
- Negative test: remove `addke1` on one lab spoke. The PQ member must stay down, not come up classically.

## Interim hardening (7.2/7.4 or mixed fleets)

- Use IKEv2, AES-256-GCM, PRF-SHA384 and DH 20/21, with PFS on phase2. Shorten `keylife`.
- Use PPK where both ends support it.
- Use certificate authentication from a short-lived, re-issuable enterprise CA instead of fleet-wide PSKs.
- Keep FortiManager/FortiAnalyzer links on a management VRF or inside IPsec. Restrict admin access.
- Inventory overlays by branch, transport, FortiOS version and data sensitivity. Upgrade the branches carrying long-lived secrets first.

## Gaps and roadmap

- ADVPN 2.0 shortcut, FortiManager template and FortiSASE PoP support for `addke*` are not documented in sources reached. [UNVERIFIED]
- ML-KEM for IKEv2 is still draft-ietf-ipsecme-ikev2-mlkem (IDs 35/36/37), not an RFC.
- PQ signatures need 8.0, which is outside this skill's 7.2 to 7.6 range.

## Sources

- https://community.fortinet.com/t5/FortiGate/Technical-Tip-Unable-to-configure-enhancing-security-with-Post/ta-p/379968 (fetched 2026-12-04 by a sibling agent for the `fortios` skill: 7.6.1 addke, IKEv2 requirement)
- https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/229631 (Post-Quantum Cryptography for IPsec key exchange; title seen 2026-12-04)
- https://docs.fortinet.com/document/fortigate/8.0.0/new-features/316673 (IKEv2 ML-DSA/SLH-DSA; fetched 2026-12-04 by a sibling agent)
- https://docs.ansible.com/projects/ansible/latest/collections/fortinet/fortios/fortios_vpn_ipsec_phase1_interface_module.html (addke/ppk schema; fetched 2026-12-04 by a sibling agent)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem ; https://www.rfc-editor.org/rfc/rfc9370 ; https://www.rfc-editor.org/rfc/rfc8784 (IETF)
- Standards primer: see the `pki` and `overview` skills in the security plugin.
