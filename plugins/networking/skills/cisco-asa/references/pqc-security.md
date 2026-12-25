# Cisco ASA Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Site-to-site IPsec (IKEv1/IKEv2, crypto maps, VTI) | (EC)DH key exchange; PSK or RSA/ECDSA certs | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| Remote access VPN for Secure Client (TLS + DTLS, or IKEv2) | TLS/DTLS ECDHE, IKEv2 DH, server and client certs | HNDL | High |
| Clientless WebVPN (9.16 and earlier) | TLS | HNDL | High |
| ASDM / HTTPS management, SSH, SNMPv3, syslog over TLS | TLS, SSH | HNDL on admin sessions and configs | Medium |
| Local CA, identity certificates, SAML signing | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |
| Image signing / Secure Boot | Vendor signatures, hardware root of trust | Forgery later; hardware-bound | Vendor-owned |

## Vendor PQC status (Cisco Secure Firewall PQC roadmap, April 2026)

| Capability | ASA version | Status |
|---|---|---|
| Post-quantum preshared keys, PPK (RFC 8784) | 9.18+ | Available |
| IKEv2 multiple key exchanges (RFC 9370) + IKE_INTERMEDIATE (RFC 9242) | 9.20(1)+ per the ASA New Features page (Cisco's roadmap blog says 9.19) | Available (framework; KEM choices before 9.25 are classical) [UNVERIFIED which groups] |
| ML-KEM (FIPS 203) in IKEv2 | 9.25 | Roadmap, GA targeted late 2026; not in ASA release notes through 9.24(x) as of 2026-12-05 |
| SKIP (Secure Key Integration Protocol, external key source) | 9.25 | Roadmap |
| ML-DSA (FIPS 204) and SLH-DSA (FIPS 205) | 11.0 (unified ASA/FTD train) | Roadmap, 2H CY2027 |
| Remote access VPN TLS/DTLS with ML-KEM and ML-DSA | 11.0 | Roadmap, pending IETF drafts; DTLS depends on DTLS 1.3 in OpenSSL (no timeline) |
| TLS client features (management/monitoring connections) | 11.0 | Roadmap |
| Management web server (ASDM/HTTPS) PQC | Not scheduled | Depends on underlying web-server library |
| PQC Secure Boot | Secure Firewall 1200 and 6100 via future software; pre-2025 platforms mostly lack the hardware | Roadmap |

## Configuration

### Today: RFC 8784 PPK on IKEv2 site-to-site (9.18+)

Configure a post-quantum preshared key on the IKEv2 tunnel group so a high-entropy out-of-band secret is mixed into SKEYSEED. Exact command syntax is in the ASA VPN CLI configuration guide for 9.18+ ("Post-Quantum Preshared Key"); confirm on your release with `tunnel-group <peer> ipsec-attributes` then `ikev2 ?`. [UNVERIFIED exact keywords]

- PPK requires IKEv2 and a peer that implements RFC 8784 (IOS XE, strongSwan, FortiOS `ppk`, PAN-OS 11.1+).
- Use a unique, random PPK per peer (at least 256 bits); rotate it like any long-term secret.
- Mandatory vs optional PPK: start optional during migration, then require it.

### Strengthen the classical baseline in the same change

```
crypto ikev2 policy 10
  encryption aes-gcm-256
  integrity null
  group 21 20
  prf sha384
  lifetime seconds 28800

crypto ipsec ikev2 ipsec-proposal AES256GCM
  protocol esp encryption aes-gcm-256
  protocol esp integrity null

crypto map OUTSIDE_MAP 10 set pfs group20
crypto map OUTSIDE_MAP 10 set ikev2 ipsec-proposal AES256GCM
```

### ML-KEM (9.25+, when GA)

Expect ML-KEM as an RFC 9370 additional key exchange alongside group 20/21. Do not plan around command names until the 9.25 configuration guide is published. Interop depends on the peer using the draft-ietf-ipsecme-ikev2-mlkem transform IDs (ML-KEM-768 = 36, ML-KEM-1024 = 37).

## Verification

- `show crypto ikev2 sa detail` -- negotiated encryption, PRF, DH group; check for PPK / additional key-exchange indicators. [UNVERIFIED field names]
- `debug crypto ikev2 protocol 127` and `debug crypto ikev2 platform 127` -- watch for IKE_INTERMEDIATE and PPK notify payloads (USE_PPK, PPK_IDENTITY).
- `show vpn-sessiondb detail l2l filter name <peer>` -- confirm SA parameters and rekeys.
- Remote access: `openssl s_client -connect <asa>:443 -groups X25519MLKEM768` will fail to negotiate hybrid until the 11.0 roadmap ships; use it to confirm what clients actually get.

## Interim hardening

- IKEv2 only; remove IKEv1 (`no crypto ikev1 enable outside`).
- AES-256-GCM, PRF SHA-384, DH 20/21, PFS group 20 on every crypto map/profile; shorter SA lifetimes.
- Add RFC 8784 PPK to tunnels carrying long-lived sensitive data now.
- Secure Client: raise the `ssl server-version` floor to TLS 1.2+ (TLS 1.3 where the release and clients support it) with a high-strength `ssl cipher` list; AES-256 ciphers only on the IKEv2 RA path.
- Restrict ASDM/SSH to a management interface and jump hosts.
- Plan migration of long-lived local CA/identity certificates; shorten certificate lifetimes.
- Inventory platforms for PQC Secure Boot capability; pre-2025 hardware likely needs replacement for hardware-rooted PQ boot.

## Gaps and roadmap

- No ML-KEM on ASA before 9.25; no PQ signatures before 11.0; RA VPN PQC (TLS/DTLS) not before 11.0.
- ML-KEM for IKEv2 is still an IETF draft (draft-ietf-ipsecme-ikev2-mlkem-09) as of 2026-12-04.

## Sources

- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-04, re-fetched 2026-12-05; post dated 2026-04-13)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (title seen 2026-12-04)
- https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asa_new_features.html (multiple key exchanges in 9.20(1); SSH KEX options; fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asaroadmap.html (ASA documentation roadmap; title seen 2026-12-04)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc8784 , https://www.rfc-editor.org/rfc/rfc9370 , https://www.rfc-editor.org/rfc/rfc9242 (IETF)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0 FAQ; fetched 2026-12-04)
