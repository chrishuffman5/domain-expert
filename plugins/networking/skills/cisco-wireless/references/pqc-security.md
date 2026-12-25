# Cisco Catalyst 9800 Wireless Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. The only Cisco source fetched was the Quantum-Safe Communications roadmap page (last updated Nov 4, 2026), and its extracted text lost some column alignment. No Catalyst 9800 configuration guide or release note covering PQC was reached.

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| 802.1X / EAP-TLS, PEAP, TEAP (client ↔ ISE/RADIUS, relayed by the WLC) | TLS key exchange inside EAP; server and client certificates | Harvest-now-decrypt-later (HNDL). An over-the-air recording of the EAP exchange plus the 4-way handshake gives, after a CRQC break of the (EC)DHE, MSK → PMK → PTK and **decrypts all recorded Wi-Fi frames** for that session. PEAP also exposes inner MSCHAPv2 | **High** |
| WPA3-Personal (SAE) | Dragonfly PAKE over elliptic curves (group 19 by default) | Not quantum-safe. A CRQC turns a recorded SAE exchange into an offline password-guessing target. Each guess needs a separate discrete-log solution, so a strong passphrase still raises the cost substantially [UNVERIFIED: academic "quantum-annoying" PAKE analysis, not a vendor source] | Medium |
| WPA2-Personal (PSK) | None (symmetric PSK + nonces) | Grover only. A classical offline dictionary attack already applies to captured handshakes, so passphrase strength is the real issue | Classical |
| Data frames (CCMP-128, GCMP-256) | Symmetric | Grover only. GCMP-256 (WPA3-Enterprise 192-bit mode) keeps a 128-bit PQ margin | Low |
| CAPWAP control DTLS (AP ↔ WLC), optional data DTLS | DTLS ECDHE/RSA + AP certificates (MIC/LSC) | HNDL on AP config, keys pushed to APs, and client data when data DTLS is on | High |
| RADIUS / RadSec (RADIUS over DTLS/TLS), TACACS+, LDAP | MD5 shared secret (UDP RADIUS/TACACS+); TLS for RadSec/LDAPS | UDP RADIUS is a classical weakness (Blast-RADIUS). RadSec/LDAPS is HNDL | High |
| WLC WebUI, NETCONF/RESTCONF, SSH, Catalyst Center ↔ WLC, DNA Spaces connector | TLS / SSH | HNDL on admin sessions and config | Medium |
| AP join certificates (MIC/LSC), WLC device certificate, guest portal certificate | RSA/ECDSA signatures | Forgery once a CRQC exists. MIC roots are long-lived and vendor-controlled | Medium |

## Vendor PQC status

From Cisco's Quantum-Safe Communications roadmap (fetched; column reading approximate):

- **Wireless (IOS XE), Timeline 1 (by December 2026):** IPsec, MACsec, SSH, TLS. **Timeline 2 (by June 2027):** "TLS more use-cases".
- **Over-the-air:** a row for PQC support via "security profiles 16 and 18", "coming early Jan 2027". The page does not explain what profiles 16 and 18 are. They may be 802.11 AKM suite selectors, but that reading is [UNVERIFIED].
- **DTLS** for RADSec, TACACS, LDAP, CAPWAP and VxLAN is listed alongside the over-the-air row. Timeline placement is [UNVERIFIED].
- CW9800-family controller SKUs (CW9800H1, CW9800H2, CW9800M, CW9800L and MCG variants) appear among future shipments marked quantum-safe. Their mapping to the Catalyst 9800 WLCs covered here is [UNVERIFIED].
- **IOS XE IKEv2 ML-KEM** (`pqc mlkem768`, IOS XE 26.1+, see the `ipsec` skill) is router-focused. Applicability to the 9800's rarely used IPsec features is [UNVERIFIED].
- **IOS XE 26.2.1** (release notes updated October 16, 2026): the controller web server migrates to TLS 1.3, which enables PQC algorithms such as ML-KEM. Group names and configuration commands are [UNVERIFIED].
- **17.x releases:** no PQC feature found. [UNVERIFIED]

## Configuration

Where PQC is decided:

- **EAP tunnels:** negotiated between the RADIUS server (ISE/ClearPass) TLS stack and the client supplicant. The WLC only relays EAP. Windows SChannel hybrid groups are **off by default** (see the `windows-client` and `windows-server` skills in the os plugin). wpa_supplicant/Android/Apple each follow their own TLS stack. See the `cisco-ise` and `clearpass` skills.
- **CAPWAP DTLS, RadSec, WebUI, SSH:** decided by the 9800's IOS XE crypto stack. No group-list command is documented for 17.x. [UNVERIFIED] 26.2.1 adds PQC-capable TLS 1.3 on the web server; watch later 26.x release notes for the other roadmap items.

What to configure now:

- **WPA3-Enterprise with EAP-TLS** as the default enterprise WLAN. Use 192-bit mode (GCMP-256, Suite B) where clients support it, for the symmetric margin.
- **Enable CAPWAP data DTLS** on APs carrying sensitive traffic over untrusted transport (FlexConnect over WAN, teleworker/OEAP).
- **RadSec or DTLS RADIUS** from the WLC to ISE where supported, plus Message-Authenticator on all RADIUS. Over WAN, carry RADIUS inside PQ-capable IPsec.
- **WPA3-Personal (SAE):** use long random passphrases (20+ characters) or per-device/identity PSKs, and enable SAE hash-to-element (H2E, required in 6 GHz).

## EAP sizing impact of ML-DSA certificates

ML-DSA public keys and signatures are large (FIPS 204):

| Algorithm | Public key | Signature |
|---|---|---|
| ML-DSA-44 | 1,312 B | 2,420 B |
| ML-DSA-65 | 1,952 B | 3,309 B |
| ML-DSA-87 | 2,592 B | 4,627 B |

A server chain of two ML-DSA-65 certificates plus a client certificate adds roughly 15 KB to EAP-TLS. That traffic is fragmented at ~1,000 to 1,400 bytes per EAP-Request, and each fragment is a RADIUS round trip through the WLC. Before you pilot PQ certificates, review the WLC EAP timers (Configuration > Security > Advanced > EAP: identity request timeout, max-login-ignore, EAPOL key timeout) [UNVERIFIED menu path] and the RADIUS server timeout/retransmit settings. Expect slower roams without 802.11r/OKC.

## Verification

```
show wireless client mac-address <mac> detail   ! AKM, cipher (CCMP/GCMP-256), EAP type
show ap config general | include DTLS           ! data DTLS state per AP  [UNVERIFIED exact match string]
show radius server-group all / show aaa servers  ! RADIUS/RadSec status
```

- **EAP key exchange:** capture on the RADIUS server or with a wireless sniffer, and decode the EAP-TLS ServerHello `key_share` in Wireshark (0x11EC = X25519MLKEM768). Classical groups (x25519 0x001D, secp256r1 0x0017) mean the session is HNDL-exposed.
- **WebUI/NETCONF:** from an OpenSSL 3.5+ client, run `openssl s_client -connect wlc:443 -tls1_3 -groups X25519MLKEM768`. A handshake failure means no hybrid support.

## Interim hardening

- Move PEAP-MSCHAPv2 users to EAP-TLS (or TEAP with EAP-TLS inner) to remove recordable password hashes.
- Use WPA3 with PMF required, GCMP-256 where possible, and 802.11r/OKC so roams do not repeat full EAP.
- Protect AP-to-WLC links across untrusted networks with data DTLS or a PQ-capable IPsec underlay.
- Use RadSec/DTLS and Message-Authenticator for RADIUS. Keep TACACS+ on management networks.
- Use LSCs from an enterprise CA with short, automated lifetimes so a later ML-DSA move is a re-issue. See the `pki` skill.
- Upgrade on Cisco's roadmap. Pilot the 2026/2027 wireless PQC releases in a lab with your client mix before production.

## Gaps and roadmap

- The exact 9800 release, configuration commands and client requirements for the roadmap's PQC items are [UNVERIFIED].
- The meaning of "security profiles 16 and 18" for over-the-air PQC is [UNVERIFIED].
- IEEE 802.11 has no standardised PQ SAE or PQ AKM as of this pass. [UNVERIFIED]

## Sources

- https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/26-2/release-notes/rn-26-2-x-9800.html (IOS XE 26.2.1 wireless release notes)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; "Last updated Nov 4, 2026")
- https://csrc.nist.gov/pubs/fips/204/final (NIST FIPS 204 ML-DSA parameter sizes)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (IOS XE 26.1 IKEv2 ML-KEM; fetched 2026-12-04 by a sibling agent)
- https://www.cisco.com/c/en/us/td/docs/wireless/controller/9800/17-18/config-guide/b_wl_17_18_cg/m-fips.html (FIPS/CC mode, AP DTLS 1.2, TLS 1.3 signature algorithms; no PQC mentioned; fetched 2026-12-05)
- Standards primer: see the `pki` and `overview` skills in the security plugin. RADIUS/EAP server side: the `cisco-ise` skill.
