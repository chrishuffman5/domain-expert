# Cisco Secure Firewall Threat Defense (FTD) Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| Site-to-site VPN (IKEv1/IKEv2, policy- and route-based) | (EC)DH key exchange; PSK or certificates | Harvest-now-decrypt-later (HNDL) | **Urgent** |
| Remote access VPN for Secure Client (TLS/DTLS, IKEv2) | TLS/DTLS ECDHE, IKEv2 DH, certificates, SAML | HNDL | High |
| TLS/SSL decryption policy (Decrypt-Resign, Decrypt-Known-Key), QUIC decryption | FTD terminates both legs; internal CA re-signs | HNDL on both legs; PQC clients (Chrome, Firefox) send X25519MLKEM768 | High |
| FMC <-> FTD sftunnel, FMC/FDM web UI, REST API, SSH, CDO/cdFMC links | TLS, SSH, device certs | HNDL on policy and event channels | Medium |
| Internal CAs, identity certs, SAML | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |
| Secure Boot / image signing | Vendor signatures, hardware trust anchor | Forgery later | Vendor-owned |

## Vendor PQC status (Cisco Secure Firewall PQC roadmap, April 2026)

| Capability | FTD version | Status |
|---|---|---|
| Any PQC (PPK, ML-KEM, PQ TLS) | 7.x and 10.0 | Not available |
| PPK (RFC 8784), IKEv2 multiple key exchanges (RFC 9370) + IKE_INTERMEDIATE (RFC 9242) | 10.5 | Roadmap ("coming to FTD in 10.5"); already on ASA 9.18/9.19 |
| ML-KEM (FIPS 203) for IKEv2 | 10.5 | Roadmap, GA targeted late 2026 |
| SKIP (Secure Key Integration Protocol) | 10.5 | Roadmap, IETF draft |
| TLS decryption of PQC (hybrid ML-KEM) sessions | 10.5 | Roadmap |
| PQC metadata logging; PQC-enabled QUIC decryption | 11.0 | Roadmap |
| ML-DSA / SLH-DSA | 11.0 | Roadmap, 2H CY2027 |
| Remote access VPN TLS/DTLS with ML-KEM and ML-DSA | 11.0 | Roadmap, pending IETF drafts; DTLS 1.3 in OpenSSL is a dependency |
| FMC PQC (management TLS, sftunnel) | Not stated | No PQC statement in the roadmap blog or the FMC Hardening Guide v10 as of 2026-12-05 |
| PQC Secure Boot | Secure Firewall 1200/6100 via future software; new platforms at FCS | Roadmap |

Before 10.5, FTD decryption cannot complete hybrid ML-KEM TLS 1.3 handshakes itself; it must either negotiate a classical group with the client or leave the flow undecrypted. [UNVERIFIED exact 7.x/10.0 behaviour; check TLS server identity/decryption release notes for "post-quantum" handling]

## Configuration

### Site-to-site VPN (10.5+ when GA)

Configure in FMC: Devices > VPN > Site To Site > topology > IKE / IPsec tab. Expect PPK and additional key-exchange (ML-KEM) options in the IKEv2 policy/proposal objects, mirroring ASA. Do not script against field names until the 10.5 FMC configuration guide is published. [UNVERIFIED UI labels]

Classical baseline to set now (FMC Objects > Object Management > VPN):
- IKEv2 Policy: AES-GCM-256, PRF SHA-384, DH group 20/21, lifetime 8 h or less.
- IKEv2 IPsec Proposal: ESP AES-GCM-256; PFS group 20 on the topology.
- Remove IKEv1 from topologies.

### Decryption

- Keep FTD on a release with current TLS server identity discovery and Snort 3; review decryption rules for sites that start failing as clients move to hybrid ML-KEM.
- Use Do-Not-Decrypt for categories where PQC confidentiality matters more than inspection until 10.5 decryption ships.

## Verification

From the diagnostic CLI (`system support diagnostic-cli`) or CLISH:
- `show crypto ikev2 sa detail` -- negotiated algorithms and (10.5+) additional key exchanges/PPK. [UNVERIFIED output fields]
- `show vpn-sessiondb detail l2l` -- SA parameters, rekey counters.
- Unified events / Connection events: SSL fields show the negotiated TLS version and cipher; 11.0 adds PQC metadata logging.
- Client side: `openssl s_client -connect <ftd-ra-vpn>:443 -groups X25519MLKEM768` (OpenSSL 3.5+) to see what remote-access TLS negotiates.

## Interim hardening

- IKEv2 only, AES-256-GCM, SHA-384, group 20/21 with PFS, shorter SA lifetimes.
- For tunnels that need PQ protection before 10.5, terminate them on a PQC-capable device (ASA 9.18+ with PPK, IOS XE, or a third-party gateway) and route through FTD.
- RA VPN: TLS 1.2 minimum, AES-256 ciphers, certificate + SAML/MFA; plan for 11.0 PQC.
- Inventory hardware for PQC Secure Boot capability (1200/6100 upgradable; most pre-2025 platforms not).

## Gaps and roadmap

- No PQC in releases before 10.5; first PQC (PPK, ML-KEM, PQ TLS decryption) targeted for 10.5.
- ML-KEM for IKEv2 is still an IETF draft (draft-ietf-ipsecme-ikev2-mlkem-09).

## Sources

- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-04, re-fetched 2026-12-05; post dated 2026-04-13)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (title seen 2026-12-04)
- https://www.cisco.com/c/en/us/td/docs/security/secure-firewall/hardening/management_center/cisco-secure-firewall-management-center-hardening-guide-v10.html (no PQC mention; fetched 2026-12-05)
- https://www.cisco.com/go/firewall-release-notes (FTD release notes index; title seen 2026-12-04)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem (fetched 2026-12-04)
- https://www.rfc-editor.org/rfc/rfc8784 , https://www.rfc-editor.org/rfc/rfc9370 (IETF)
