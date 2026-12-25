# Check Point Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Site-to-site IPsec (VPN communities, IKEv1/IKEv2) | (EC)DH key exchange; certificate (internal ICA) or PSK auth | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| Remote Access VPN (Endpoint Security VPN, Mobile/SSL VPN) | IKE / TLS key exchange, certificates | HNDL | High |
| HTTPS Inspection (outbound and inbound) | Gateway terminates both TLS legs; outbound CA signs leaf certs | HNDL on both legs; browsers already offer hybrid ML-KEM | High |
| SIC (Secure Internal Communication) between management and gateways | Internal CA certificates, TLS | HNDL on policy/log channel; ICA root is long-lived | Medium |
| Gaia Portal / SmartConsole / Management API, SSH | TLS, SSH | HNDL on admin sessions | Medium |
| ICA and VPN certificates | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium (long-lived root) |

## Vendor PQC status

| Capability | Version | Notes |
|---|---|---|
| Quantum Safe Key Exchange for IPsec (RFC 9370 multiple key exchanges + RFC 9242 IKE_INTERMEDIATE) | R82+ gateways | IKEv2 only; Simplified Mode VPN communities only (not Traditional Mode) |
| Kyber KEM in Quantum Safe Key Exchange | R82 GA | Pre-standard CRYSTALS-Kyber |
| ML-KEM (FIPS 203) | R82 Jumbo Hotfix Accumulator Take 41+; listed in R82.10 What's New | Specific parameter sets (768/1024) are not named on the admin-guide page |
| PQC-only mode (drop tunnel if peer will not do PQC) | R82, via Management API | Default is hybrid with classical fallback |
| PPK (RFC 8784) | Not documented | No vendor statement found |
| Hybrid `X25519MLKEM768` in HTTPS Inspection | R82.10 | Per R82.10 What's New (fetched 2026-12-05); which leg(s) (client, server or both) not stated |
| Post-quantum key exchange for SIC | R82.20 | Established SIC relationships, backward compatible; algorithm not named |
| PQC in management TLS (Portal, API) | Not documented | No vendor statement found |
| ML-DSA / SLH-DSA certificates | Not documented | No vendor statement found as of 2026-12-04 |

Drift note: earlier text in this skill described R82 PQC as "NIST-certified Kyber". Kyber is the pre-standard round-3 algorithm; the NIST standard is ML-KEM (FIPS 203), which Check Point added in R82 JHF Take 41. Prefer ML-KEM.

## Configuration

### Enable Quantum Safe Key Exchange (SmartConsole, default profile)

1. Objects > Object Explorer (Ctrl+E) > VPN Communities > open the community > **Encryption** page.
2. Select **Quantum Safe Key Exchange** (uses the default multiple-key-exchange profile).
3. Vendor best-practice suite on the same page:
   - Encryption Method: **IKEv2 only**
   - Encryption Suite: Custom; encryption AES-GCM-128 or stronger (prefer AES-256-GCM), data integrity SHA-384
   - Diffie-Hellman group above 15 (prefer group 20/ECP-384)
   - **Use Perfect Forward Secrecy** checked
4. Install the Access Control policy on every participating gateway. All members must run R82+.

### Non-default profiles and PQC-only mode (Management API)

Use the Management API objects named in the admin guide: `add multiple-key-exchanges` to define a profile, then `set vpn-community-meshed` / `set vpn-community-star` with `use-multiple-key-exchanges` and `use-standard-proposal` under `ike-phase-1` and `ike-phase-2`. Setting `use-standard-proposal` false yields PQC-only behaviour (the tunnel drops if the peer refuses PQC); setting both flags false is rejected. Check the R82 Management API reference for exact field syntax before scripting. [UNVERIFIED] exact JSON field nesting beyond the names above.

### Force ML-KEM over Kyber (mixed environments, JHF Take 41+)

If the SmartConsole profile still selects Kyber, enforce ML-KEM on the gateway in Expert mode:

```
fw ctl set -f int use_mlkem_over_kyber 1
```

See sk184080 for gateway compatibility and behaviour in mixed Kyber/ML-KEM environments.

## Verification

- `vpn tu` (tunnel utility) to list and reset IKE/IPsec SAs after enabling.
- IKE debug: `vpn debug ikeon` / `vpn debug ikeoff`, then review `$FWDIR/log/ike.elg` (IKEView) for the IKE_INTERMEDIATE exchange and additional key-exchange transforms. [UNVERIFIED] exact log strings for ML-KEM.
- SmartConsole Logs & Monitor: VPN key-install logs show the IKE parameters negotiated.
- Third-party interop: confirm the peer offers the same KEM transform ID (ML-KEM-768 = 36, ML-KEM-1024 = 37 in draft-ietf-ipsecme-ikev2-mlkem); a Kyber-only R82 gateway will not interoperate with an ML-KEM peer.

## Interim hardening (pre-R82 gateways or non-PQ peers)

- Move communities to IKEv2 only; Traditional Mode and IKEv1 have no PQ path.
- AES-256-GCM, SHA-384, DH group 20/21, PFS on, shorter IKE/IPsec SA lifetimes.
- Upgrade gateways to R82 + JHF Take 41 or later before enabling, so the standard ML-KEM is used rather than Kyber.
- For HTTPS Inspection, upgrade to R82.10 for hybrid `X25519MLKEM768`, keep TLS 1.3 on both legs where possible, and inventory which sites are bypassed.
- Plan the ICA and VPN certificate hierarchy for a later PQ signature migration; keep certificate lifetimes short.

## Gaps and roadmap

- No PPK (RFC 8784) or PQ signature (ML-DSA) support documented for IKE.
- Remote Access VPN client and management TLS PQC are not documented as of December 2026. SIC gains post-quantum key exchange in R82.20; HTTPS Inspection gained hybrid `X25519MLKEM768` in R82.10.
- ML-KEM for IKEv2 is an IETF draft (draft-ietf-ipsecme-ikev2-mlkem-09), not yet an RFC.

## Sources

- https://sc1.checkpoint.com/documents/R82.20/WebAdminGuides/EN/CP_R82.20_RN/CP_R82.20_ReleaseNotes.pdf (fetched 2026-12-25; PQ key exchange for SIC)

- https://sc1.checkpoint.com/documents/R82/WebAdminGuides/EN/CP_R82_SitetoSiteVPN_AdminGuide/Content/Topics-VPNSG/Quantum-Safe-Key-Exchange.htm (fetched 2026-12-04)
- https://sc1.checkpoint.com/documents/R82.10/WebAdminGuides/EN/CP_R82.10_RN/Content/Topics-RN/Whats-New.htm (fetched 2026-12-05; HTTPS Inspection X25519MLKEM768, S2S ML-KEM, ICA RSA 3072 default)
- https://checkpoint.com/downloads/products/check-point-quantum-software-r82-feature-list.pdf (title seen 2026-12-04)
- https://blog.checkpoint.com/security/check-points-quantum-leap-integrating-nist-pqc-standards/ (title seen 2026-12-04)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc9242 (IETF)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203)
