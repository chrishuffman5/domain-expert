# Cisco Secure Client Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

## Quantum exposure inventory

| Surface | Public-key crypto used | Quantum risk | Priority |
|---|---|---|---|
| SSL VPN control channel (TLS 1.2/1.3 to ASA/FTD) | ECDHE key exchange, RSA/ECDSA server cert | Harvest-now-decrypt-later (HNDL) on all tunnelled traffic | **Urgent** |
| DTLS data channel (DTLS 1.2) | ECDHE (keys derived alongside TLS session) | HNDL | **Urgent** |
| IKEv2 remote access (IPsec) | DH/ECDH, EAP or certificate auth | HNDL | **Urgent** |
| Client certificate / machine certificate auth | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |
| SAML / SSO (embedded browser) to IdP | TLS to IdP, SAML signatures | HNDL on assertion transport; forgery later | Medium (IdP-owned) |
| Module traffic (Umbrella, ISE Posture, NVM, ZTA) | TLS to Cisco cloud / ISE | HNDL | Medium |
| Profile and package signing, web-deploy updates | Vendor code signing | Forgery later | Vendor-owned |

The client never decides PQC alone: the negotiated key exchange is the intersection of what Secure Client and the headend (ASA, FTD, IOS XE, Cisco Secure Access) support.

## Vendor PQC status

| Capability | Status as of 2026-12-04 | Source |
|---|---|---|
| Hybrid ML-KEM in Secure Client TLS/DTLS | Not available. Headend roadmap: RA VPN TLS/DTLS with ML-KEM and ML-DSA on ASA/FTD 11.0, pending IETF drafts | Cisco Secure Firewall PQC roadmap |
| DTLS PQC | Blocked on DTLS 1.3 support in OpenSSL; no confirmed timeline | Same |
| IKEv2 RA with RFC 8784 PPK or RFC 9370 ML-KEM | Not documented for Secure Client | [UNVERIFIED] no Secure Client release note found |
| ML-DSA client/server certificates | Roadmap with ASA/FTD 11.0 (2H 2027) | Same |
| TLS 1.3 remote access (classical) | ASA 9.19(1)+ with Secure Client 5.0.01242+ | ASA New Features by Release (fetched 2026-12-05) |
| Secure Client-specific PQC roadmap | Not published; the firewall roadmap does not mention Secure Client by name | Same |

## Configuration

There is no PQC knob in the Secure Client profile (XML) or headend group policy as of 2026-12-04. Configure the strongest classical posture now so PQC can be added later without redesign:

- Headend TLS: TLS 1.2 minimum, TLS 1.3 where the ASA/FTD release supports it; restrict ciphers to AES-256-GCM suites.
- DTLS: keep enabled for performance, but treat it as classical-only until DTLS 1.3 + ML-KEM ships.
- IKEv2 RA (where used): AES-256-GCM, PRF SHA-384, DH group 20/21 in the IKEv2 policy on the headend.
- Certificates: ECDSA P-384 or RSA-3072+ server certs with short validity; automate renewal (crypto agility for later ML-DSA).
- Keep Secure Client current (5.1.x MR train) so new TLS library capabilities arrive as soon as Cisco ships them.

For PQ protection of remote-access traffic before ASA/FTD 11.0, the options are architectural: terminate RA on a PQC-capable headend/ZTNA service, or carry high-value data over application-layer TLS that already negotiates hybrid ML-KEM (modern browsers, OpenSSL 3.5+, Go 1.24+) inside the tunnel.

## Verification

- DART bundle: `AnyConnect.txt`/`vpnagent` logs record the negotiated TLS version, cipher suite and DTLS cipher for each connection.
- Headend: `show vpn-sessiondb detail anyconnect filter name <user>` (ASA / FTD diagnostic CLI) lists TLS and DTLS encryption/hashing per session.
- From a test host: `openssl s_client -connect <headend>:443 -groups X25519MLKEM768` (OpenSSL 3.5+); a handshake failure or classical group shows the headend does not offer hybrid PQC.

## Interim hardening

- TLS 1.3 / strong AES-256 ciphers end to end; disable legacy TLS and 3DES/RC4 on the headend.
- Shorten session and certificate lifetimes; use certificate + SAML/MFA so a future signature forgery alone is insufficient.
- Inventory which user groups carry long-lived sensitive data over RA VPN and prioritise them for PQC-capable access paths.

## Gaps and roadmap

- No Secure Client PQC release yet; depends on headend 11.0 and IETF drafts for TLS/DTLS hybrid groups.
- DTLS 1.3 dependency has no committed date.

## Sources

- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-04, re-fetched 2026-12-05; post dated 2026-04-13)
- https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asa_new_features.html (fetched 2026-12-05)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (title seen 2026-12-04)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/ (IETF hybrid ML-KEM TLS groups)
- https://csrc.nist.gov/pubs/fips/203/final (NIST FIPS 203)
