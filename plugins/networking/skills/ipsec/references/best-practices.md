# IPsec/IKEv2 Best Practices Reference

## Algorithm Recommendations

### CNSA 1.0 (Current, Use Today)
- IKE Encryption: AES-256-GCM or AES-256-CBC
- IKE/IPsec Integrity: SHA-384 (with CBC; not with GCM)
- PRF: PRF_HMAC_SHA2_384
- DH Group: Group 20 (ECP-384/P-384) minimum; Group 19 acceptable
- IPsec: AES-256-GCM-16 (ESP)
- PFS: Always enable; DH Group 20

### CNSA 2.0 (Post-Quantum; NSA dates for VPN equipment: support/prefer by 2026, exclusive by 2030)
- Key Exchange: ML-KEM-1024 (FIPS 203) -- hybrid with ECP-384 via RFC 9370 additional key exchange during transition
- Digital Signatures: ML-DSA-87 (FIPS 204) -- IKEv2 PQ authentication is still IETF draft
- Hash/PRF: SHA-384 (still compliant); AES-256 symmetric
- Interim: RFC 8784 post-quantum preshared keys (PPK) where peers lack ML-KEM
- Details, vendor matrix and config: `pqc-security.md`

### Deprecated (Do Not Use)
- DH Groups 1-5, 22-24
- MD5, SHA-1 for integrity/PRF
- DES, 3DES encryption
- IKEv1 (ISAKMP), deprecated by RFC 9395

Baseline references: RFC 8221 (ESP/AH) and RFC 8247 (IKEv2) algorithm requirements as updated by RFC 9395, and NIST SP 800-77 Rev. 1.

## AEAD Note
When using AES-GCM (AEAD encryption), do NOT include a separate integrity algorithm in the same IKE proposal. Include an explicit PRF instead. AES-GCM provides both encryption and integrity.

## Lifetime Settings

| SA Type | Recommended | Notes |
|---|---|---|
| IKE SA | 86400s (24h) | 28800s (8h) for higher security |
| IPsec SA | 3600s (1h) | Never below 300s |
| Rekeying | ~90% of lifetime | Platforms differ (FortiGate rekeys at 80%) |
| Byte-based | 4GB (optional) | Some platforms support byte limits |

strongSwan swanctl defaults: IKE `rekey_time` 4h, Child SA rekey 1h.

## DPD (Dead Peer Detection)
- Enable on all tunnels
- Interval: 30-60s
- Action: restart (re-initiate) or clear (delete SA)
- Cisco: `dpd 30 5 periodic`
- FortiGate: `set dpd on-idle`
- Test DPD by simulating peer failure

## Anti-Replay
- Default window varies by platform (often 64; strongSwan `replay_window` defaults to 32)
- High-throughput or asymmetric routing: increase to 512 or 1024
- Cisco: `crypto ipsec security-association replay window-size 1024`
- FortiGate: `set anti-replay loose` or `strict`
- ESN for >2^32 packet tunnels

## General Recommendations
1. IKEv2 exclusively; disable IKEv1 where possible
2. Route-based (VTI) over policy-based (crypto map) for scalability and dynamic routing
3. Enable NAT-T even without current NAT
4. Certificate auth over PSK for >10 tunnels
5. Enable PFS on all Child SAs; same or higher DH group as Phase 1
6. Unique traffic selectors per Child SA for simpler troubleshooting
7. Rotate PSKs periodically; 32+ character random strings
8. Monitor SA lifetimes and rekey events

## Interoperability Notes
- Verify proposal overlap between vendors before deployment
- Test with real traffic (not just IKE negotiation) to catch traffic selector issues
- Some vendors default to IKEv1; explicitly configure IKEv2 on both sides
- Cisco uses `group 20` = ECP-384; FortiGate uses `dhgrp 20`; PAN-OS uses `group19/group20`
- PRF handling differs between vendors; some auto-derive PRF from integrity algorithm
