# IPsec/IKEv2 Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| IPsec component | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| IKE_SA_INIT key exchange (DH/ECDH groups 14, 19-21, 31) | Finite-field / elliptic-curve DH | Harvest-now-decrypt-later (HNDL): a recorded handshake + future CRQC recovers SKEYSEED, then every Child SA key | **Urgent** |
| CREATE_CHILD_SA PFS / rekey | Same DH groups | HNDL per rekey | **Urgent** |
| IKE_AUTH (RSA, ECDSA, EdDSA certificate signatures; PSK) | Signatures | Forgery only after a CRQC exists (live impersonation, not retroactive); PSK auth is symmetric and not exposed | Lower, but CA roots are long-lived |
| ESP (AES-GCM, ChaCha20-Poly1305) | Symmetric | Grover only; AES-256 keeps 128-bit PQ margin | Use 256-bit keys |
| IKEv1 | DH, no extension mechanism | HNDL with no PQ path | Retire |

## Standards status (as of December 2026)

| Mechanism | Document | Status | What it does |
|---|---|---|---|
| Post-quantum preshared keys (PPK) | RFC 8784 (2020) | Proposed Standard | Mixes an out-of-band symmetric PPK into SKEYSEED derivation; quantum-resistant if PPK is high-entropy; no new KEM needed |
| IKE_INTERMEDIATE exchange | RFC 9242 (2022) | Proposed Standard | Extra exchange between IKE_SA_INIT and IKE_AUTH so large PQ payloads can use IKE fragmentation (RFC 7383) |
| Multiple key exchanges | RFC 9370 (2023) | Proposed Standard | Up to 7 "Additional Key Exchange" transforms (ADDKE1..ADDKE7) negotiated alongside the classical group; key material is chained, so the result is at least as strong as the strongest exchange |
| ML-KEM for IKEv2 | draft-ietf-ipsecme-ikev2-mlkem-09 (July 2026) | Internet-Draft in the RFC Editor queue, **no RFC number yet** | Defines Transform Type 4 IDs **35 = ML-KEM-512, 36 = ML-KEM-768, 37 = ML-KEM-1024**; ML-KEM-768/1024 SHOULD NOT be in IKE_SA_INIT over UDP (no fragmentation there), so carry them as additional key exchanges in IKE_INTERMEDIATE; standalone ML-KEM allowed in CREATE_CHILD_SA rekeys |
| ML-DSA / SLH-DSA IKEv2 authentication | IETF drafts using RFC 7427 signature auth | Draft | PQ signatures for IKE_AUTH |
| NIST FIPS 203 / 204 / 205 | ML-KEM / ML-DSA / SLH-DSA | Final (Aug 2024) | Algorithm standards |
| NSA CNSA 2.0 | ML-KEM-1024, ML-DSA-87, AES-256, SHA-384 | Policy | VPN/network equipment: support and prefer CNSA 2.0 by 2026, exclusively by 2030 |

Drift corrected in this skill: the earlier "CNSA 2.0 by 2033" date does not apply to VPNs. NSA's CNSA 2.0 FAQ sets traditional networking equipment (VPNs, routers) to support and prefer CNSA 2.0 by 2026 and use it exclusively by 2030; all NSS are to be quantum-resistant by 2035.

## Vendor support snapshot

| Platform | PPK (RFC 8784) | ML-KEM via RFC 9370 | PQ signatures | Notes |
|---|---|---|---|---|
| Cisco IOS XE | Yes (`ppk manual` in keyring) | 26.1+ (`pqc mlkem768`) | ML-DSA in 26.2 | Cisco 8000 series tested |
| Cisco ASA | 9.18+ | Framework 9.19+, ML-KEM 9.25 (GA targeted late 2026) | 11.0 roadmap | See `cisco-asa` skill |
| Cisco FTD | 10.5 roadmap | 10.5 roadmap | 11.0 roadmap | See `cisco-ftd` skill |
| PAN-OS | 11.1+ | 11.2+ (up to 7 rounds) | Not documented | See `panos` skill |
| FortiOS | `ppk` option | 7.6.1+ (`addke1`..`addke7`) | ML-DSA/SLH-DSA 8.0 | See `fortios` skill |
| Check Point, Sophos and others | -- | -- | -- | Outside this skill's platform scope: see the `checkpoint` and `sophos-firewall` skills |
| strongSwan | Yes (`ppk_id`, `ppk_required` in swanctl.conf; `secrets.ppk<suffix>`) | 6.0+ (the `ml` ML-KEM plugin is new in 6.0; the OpenSSL backend supports ML-KEM since 6.0.2): up to seven `keX_` prefixed proposals (X = 1..7, e.g. `x25519-ke1_mlkem768`), keywords `mlkem512`/`mlkem768`/`mlkem1024` (IANA 35/36/37) | ML-DSA via plugins in 6.2.0 | ML-KEM from the `ml` plugin or the Botan, wolfSSL, OpenSSL/AWS-LC plugins; `keX_none` makes a round optional |
| libreswan | Yes | 5.4+ (ML-KEM-768 in IKE_SA_INIT and IKE_INTERMEDIATE) | -- | Use 5.4.2 or later (CVE-2026-115846) |

## Configuration

### Design rules

1. IKEv2 only. Keep a classical group (19/20/21/31) in the initial exchange and add ML-KEM as ADDKE1 (hybrid). Never offer ML-KEM-768/1024 as the only IKE_SA_INIT group over UDP.
2. Prefer ML-KEM-768 for general use, ML-KEM-1024 for CNSA 2.0 / NSS. Never use pre-standard Kyber or experimental KEMs (Frodo, BIKE, HQC) toward third parties; IDs differ.
3. Enable IKE fragmentation (RFC 7383) and IKE_INTERMEDIATE (RFC 9242); ML-KEM adds ~1.5 KB per exchange.
4. Match ADDKE rounds in order on both peers for both IKE and Child SA proposals; mismatches often appear only at rekey.
5. Where a peer cannot do RFC 9370, use RFC 8784 PPK (random, >= 256-bit, unique per peer pair, rotated) and plan to migrate.
6. Start optional (fallback allowed) during rollout; switch to required once all peers are upgraded, otherwise a downgrade to classical is silent.

### Cisco IOS XE (26.1+)

```
crypto ikev2 proposal PQC-PROPOSAL
 encryption aes-gcm-256
 prf sha384
 group 20
 pqc mlkem768 optional          ! change to "required" after all peers support it
!
crypto ikev2 fragmentation mtu 1400
```

PPK alternative (for peers without ML-KEM):

```
crypto ikev2 keyring CLASSICAL-KEYRING
 peer R3
  ppk manual id PPK-R1R3 key hex <hex-ppk> required
!
crypto ikev2 profile CLASSICAL-PROFILE
 keyring ppk CLASSICAL-KEYRING
```

Run `clear crypto ikev2 sa` after changing proposals.

### strongSwan (swanctl.conf)

```
connections {
  site-b {
    version = 2
    proposals = aes256gcm16-prfsha384-ecp384-ke1_mlkem768
    children {
      net {
        esp_proposals = aes256gcm16-ecp384-ke1_mlkem768
      }
    }
  }
}
```

Vendor example: `x25519-ke1_mlkem768`. For CNSA 2.0 use `ecp384-ke1_mlkem1024`. Append `-ke1_none` to make the ML-KEM round optional during migration (peers without it still connect, classically).

PAN-OS, FortiOS, Check Point, ASA/FTD: see the vendor skills; each has its own `references/pqc-security.md`.

## Verification

- IOS XE: `show crypto ikev2 sa detailed | include Quantum` -> `PQC Key Exchange: ML-KEM-768` / `Quantum-safe Encryption using PQC: ML-KEM-768` (or `using Manual PPK`); `show crypto ikev2 stats | include Quantum` counts quantum-resistant sessions.
- FortiOS 8.0: `diagnose vpn ike gateway list` -> `PQC-KEM (IKE): yes`.
- strongSwan: `swanctl --list-sas` shows the negotiated proposal including additional key exchanges. [UNVERIFIED output format]
- Packet capture: Wireshark decodes IKE_INTERMEDIATE (exchange type 43) and Transform Type 6+ (ADDKE1..7); confirm an IKE_INTERMEDIATE exchange appears between IKE_SA_INIT and IKE_AUTH and that IKE fragments reassemble.
- Negative test: set one side to `required` and the other without PQC; the SA must fail rather than fall back.

## Interim hardening (no PQ support on one side)

- IKEv2 only, AES-256-GCM, PRF-HMAC-SHA-384, group 20/21, PFS on every Child SA.
- Add RFC 8784 PPKs where both sides support them.
- Shorter IKE SA (8 h) and Child SA (1 h) lifetimes limit how much traffic one recorded handshake exposes.
- Inventory every tunnel: peer, platform, firmware, PQ capability, data sensitivity/lifetime. Prioritise long-lived-secret flows.
- Certificate auth: keep CA hierarchies short-lived and crypto-agile; PQ signatures can follow after key exchange.

## Gaps and roadmap

- ML-KEM IKEv2 transform IDs 35/36/37 come from the draft awaiting RFC publication.
- PQ signature authentication for IKEv2 remains draft; vendor support is sparse (IOS XE 26.2, FortiOS 8.0).
- Vendors that shipped Kyber before FIPS 203 (e.g. FortiOS `kyber*` values; Check Point: see the `checkpoint` skill) do not interoperate with ML-KEM peers.

## Sources

- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (fetched 2026-12-04)
- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-04)
- https://docs.paloaltonetworks.com/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features (fetched 2026-12-04)
- https://docs.fortinet.com/document/fortigate/8.0.0/new-features/316673 (fetched 2026-12-04)
- https://docs.strongswan.org/docs/latest/config/proposals.html (fetched 2026-12-05)
- https://docs.strongswan.org/docs/6.0/news/whatsNew.html (fetched 2026-12-05)
- https://github.com/strongswan/strongswan/blob/6.2.0/NEWS , https://github.com/libreswan/libreswan/blob/v5.4.2/CHANGES (checked 2026-12-25)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc8784 , https://www.rfc-editor.org/rfc/rfc9242 , https://www.rfc-editor.org/rfc/rfc9370 (IETF)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0 FAQ; fetched 2026-12-04)
