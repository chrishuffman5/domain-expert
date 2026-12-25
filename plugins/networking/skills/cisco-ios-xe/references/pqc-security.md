# Cisco IOS XE Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. Cisco's Quantum-Safe Communications Roadmap PDF was fetched, and the IOS XE IKEv2 facts reuse the `ipsec` skill's fetch of the Cisco developer blog. Release numbers for SSH/TLS/MACsec PQC on IOS XE were not confirmed and are marked. Re-verification 2026-12-05: the IOS XE PQC-for-SSHv2 configuration guide page was fetched; SSH PQC is confirmed for 26.1 on Cisco 8000 Secure Routers.

## Quantum exposure inventory

| IOS XE function | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| SSH (CLI, NETCONF on 830, SCP/SFTP config and image transfer) | ECDH/DH key exchange; RSA/ECDSA host keys | Key exchange is harvest-now-decrypt-later (HNDL): recorded sessions expose configs, keys and secrets typed at the CLI | **Urgent** |
| RESTCONF/HTTPS, gNMI/gRPC (9339), Catalyst Center/SD-WAN Manager control connections, syslog/TLS, RadSec | TLS key exchange; X.509 certificates | Key exchange HNDL; certificates forgeable later | **Urgent** for key exchange |
| IKEv2 IPsec (FlexVPN, DMVPN, SD-WAN IPsec) | DH/ECDH; RSA/ECDSA certificates or PSK | HNDL on tunnel traffic | **Urgent** (see the `ipsec` skill) |
| MACsec (MKA) | Data plane AES-GCM is symmetric. CAK from a static PSK is symmetric; CAK derived from 802.1X EAP-TLS depends on TLS key exchange | Static CAK: Grover only. EAP-TLS-derived CAK: HNDL | Medium |
| 802.1X / RADIUS / TACACS+ | RADIUS MD5 / TACACS+ obfuscation (symmetric); EAP-TLS and RadSec use TLS | TLS parts HNDL | Medium |
| Routing protocol auth (OSPF HMAC-SHA, IS-IS, BGP MD5/TCP-AO, HSRP MD5, NTP keys) | Symmetric keys | Not exposed to Shor; use 256-bit-strength HMAC where offered | Low |
| Image signing, Secure Boot, Trust Anchor module (TAm), SUDI | Vendor RSA/ECDSA signatures, hardware root of trust | Forgery later; hardware-bound and long-lived | Vendor-owned; track hardware |
| PKI trustpoints (self-signed or enterprise CA) | RSA/ECDSA | Forgery later | Plan CA agility |

## Vendor PQC status (as of 2026-12-04)

| Capability | Status | Source |
|---|---|---|
| IKEv2 hybrid ML-KEM (RFC 9370 additional key exchange) | IOS XE 26.1+: `pqc mlkem768` in the IKEv2 proposal (optional/required) | Cisco developer blog, IPsec series part 9 |
| IKEv2 RFC 8784 PPK | Supported: `ppk manual` in the IKEv2 keyring | Cisco developer blog, IPsec series part 9 |
| ML-DSA signatures (IKEv2 authentication) | Listed for IOS XE 26.2 | Cisco developer blog (via the `ipsec` skill) |
| Roadmap, routing (IOS XE): IKEv2 IPsec, DMVPN, FlexVPN, SD-WAN IPsec, MACsec, SSH, TLS | "By 2026 Dec"; further TLS, DTLS and authentication "By June 2027" | Cisco Quantum-Safe Communications Roadmap (updated 2026-11-04) |
| Roadmap, switching (IOS XE): IPsec, MACsec, SSH, TLS | "By 2026 Dec"; more TLS use cases "By June 2027" | Same roadmap |
| Roadmap, wireless and IIoT (IOS XE): IPsec, MACsec, SSH, TLS | "By 2026 Dec" | Same roadmap |
| Quantum-safe "Core" platforms | Secure Router 8131H, 8151H-C, 8211, 8221, 8221L, 8225, 8650; 8255 Secure Router Node; Catalyst C9550 and C9350 | Same roadmap |
| SSH hybrid ML-KEM KEX | IOS XE 26.1+ on Cisco 8000 Series Secure Routers (C8100-C8500), autonomous mode: `mlkem768x25519-sha256`, `mlkem768nistp256-sha256`, `mlkem1024nistp384-sha384`; off by default; not supported in FIPS mode | IOS XE Security and VPN Configuration Guide, PQC for SSHv2 (fetched 2026-12-05) |
| TLS group names for RESTCONF/gNMI/HTTPS | Not stated | [UNVERIFIED] |
| SKIP (Secure Key Integration Protocol) for importing PPKs from an external key source / QKD | Cisco-authored IETF draft; IOS XE support and CLI not confirmed in this pass | [UNVERIFIED] |
| PQC Secure Boot / LMS or ML-DSA image signing on Catalyst/ISR | No IOS XE-specific statement found; "Core" platforms likely carry PQ-capable hardware | [UNVERIFIED] |
| FIPS 140-3 validation of IOS XE PQC primitives | Not found | [UNVERIFIED] |

## Configuration

### IKEv2 (26.1+), from the Cisco blog

```
crypto ikev2 proposal PQC-PROPOSAL
 encryption aes-gcm-256
 prf sha384
 group 20
 pqc mlkem768 optional          ! switch to "required" once every peer supports it
!
crypto ikev2 fragmentation mtu 1400
```

Peers without ML-KEM: use RFC 8784 PPK.

```
crypto ikev2 keyring KR
 peer R3
  ppk manual id PPK-R1R3 key hex <hex-ppk> required
!
crypto ikev2 profile PROF
 keyring ppk KR
```

Full design rules (hybrid only, fragmentation, matching ADDKE rounds) are in the `ipsec` skill.

### SSH, RESTCONF, gNMI

- PQ SSH is opt-in (corrected 2026-12-05: it is not on by default). On 26.1+ Secure Routers add it explicitly with a classical fallback: `ip ssh server algorithm kex mlkem768x25519-sha256 curve25519-sha256` (client side: `ip ssh client algorithm kex ...`). A PQC-only list rejects non-PQ clients; FIPS-mode devices cannot use it; unsupported platforms log `%SSH-3-KEX_PQC_NOT_SUPP`.
- Where the device does not offer a PQ KEX (other platforms, FIPS mode), reach it only through a PQ-capable jump host (OpenSSH 10.0 defaults to `mlkem768x25519-sha256`) on an out-of-band management network, so the long-haul leg is hybrid and the last hop is local.
- For RESTCONF/gNMI, terminate at the device only from the management VRF; collectors and controllers should use OpenSSL 3.5+ or Go 1.24+ clients so they negotiate hybrid as soon as the device offers it.

### MACsec

- Prefer `gcm-aes-xpn-256` (or `gcm-aes-256`) cipher suites and 256-bit CAKs. A high-entropy static CAK (PSK keychain) has no public-key exchange to harvest.
- With 802.1X-derived CAKs, the CAK's secrecy depends on the EAP-TLS handshake to ISE; treat it as HNDL-exposed until the RADIUS/EAP path is PQ (see the `cisco-ise` skill).
- Rotate static CAKs on a schedule; never reuse a CAK across links.

## Verification

```
show crypto ikev2 sa detailed | include Quantum      ! "PQC Key Exchange: ML-KEM-768" or "using Manual PPK"
show crypto ikev2 stats | include Quantum
show ip ssh                                          ! lists enabled KEX, host-key and cipher algorithms
show macsec summary ; show mka sessions detail
show crypto pki trustpoints status
```

From a management client:

```
ssh -vv admin@<device> 2>&1 | grep 'kex: algorithm'           # e.g. mlkem768x25519-sha256 vs curve25519-sha256
nmap -p22 --script ssh2-enum-algos <device>                     # full server KEX offer
openssl s_client -connect <device>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Temp Key'
```

The `openssl s_client` check needs an OpenSSL 3.5+ client; run the same against the gNMI port (default 9339).

## Interim hardening

- SSHv2 only (17.18 removed SSHv1); strongest classical KEX (`ecdh-sha2-nistp384`/`curve25519`), AES-256-GCM ciphers, 3072-bit RSA or ECDSA P-384 host keys.
- TLS 1.3 only for RESTCONF/HTTPS where supported; disable the HTTP server where it is not used.
- Keep management on a dedicated VRF behind a PQ-capable jump host or VPN head-end.
- Use IKEv2 PPK on tunnels to peers without ML-KEM; shorten IKE/Child SA lifetimes.
- Inventory: platform, release, Trust Anchor/Secure Boot generation, management protocols in use. Hardware refresh plans should favour the roadmap's "Core" platforms if PQ boot trust matters.
- Use AES-256 and SHA-256+ for SNMPv3 privacy/auth and routing-protocol keychains.

## Gaps and roadmap

- SSH PQC shipped in 26.1 for Cisco 8000 Secure Routers (also documented for IR1800/ESR6300); Catalyst 9000 switching support not confirmed. MACsec PQC (ML-KEM in the TLS 1.3 handshake) is listed for Catalyst 9300 in 26.2.1 (https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/26-2/release_notes/ol-26-2-x-9300.html). General TLS PQC remains a roadmap item "by 2026 Dec". [UNVERIFIED for Catalyst 9000 SSH and for TLS]
- ML-KEM transform IDs in IKEv2 come from an Internet-Draft; re-check interop when the RFC publishes.
- No public statement located on PQ image signing (LMS/ML-DSA) for IOS XE images or SUDI certificates. [UNVERIFIED]

## Sources

- https://www.cisco.com/c/en/us/td/docs/routers/ios-xe/security-vpn/security-vpn/pqc-for-ssh.html (fetched 2026-12-05; updated 2026-09-28)
- https://www.cisco.com/c/en/us/td/docs/routers/ios-xe/security-vpn/security-vpn/m-pqc-ikev2.html (PQC for IKEv2 on Cisco 8000 Secure Routers; located via search 2026-12-05, not fetched)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; last updated 2026-11-04)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (fetched 2026-12-04 by the `ipsec` skill pass)
- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-04 by the `cisco-asa` pass; SKIP and PQC Secure Boot context)
- https://www.rfc-editor.org/rfc/rfc8784 , https://www.rfc-editor.org/rfc/rfc9370 (IETF)
- https://csrc.nist.gov/pubs/fips/203/final (NIST)
- https://media.defense.gov/2022/Sep/07/2003071836/-1/-1/1/CSI_CNSA_2.0_FAQ_.PDF (NSA CNSA 2.0: networking equipment support and prefer by 2026, exclusive by 2030)
