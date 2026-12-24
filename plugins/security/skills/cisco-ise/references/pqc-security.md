# Cisco ISE and Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note (2026-12-05): the ISE 3.5 release notes and the "Configure ciphers in ISE 3.3 and later" guide were fetched; neither mentions ML-KEM, ML-DSA or post-quantum. The Cisco Quantum-Safe Communications roadmap PDF was located but not fetched.

## 1. Quantum exposure inventory

| ISE surface | Public-key crypto | Risk type | Urgency |
|---|---|---|---|
| EAP-TLS / TEAP / PEAP tunnel (PSN ↔ supplicant, carried in RADIUS) | TLS key exchange + EAP server certificate + client certificate | Harvest-now-decrypt-later (HNDL) on the tunnel. PEAP/TEAP inner credentials (MSCHAPv2 hashes) recorded over the air or wire become crackable later | **High** for PEAP/TEAP, medium for EAP-TLS |
| RADIUS over UDP (NAD ↔ PSN) | None (MD5 shared-secret obfuscation) | Not a quantum issue, but classically weak (Blast-RADIUS, CVE-2024-3596) | High. Fix classically |
| RADIUS over DTLS / RadSec (TLS) | TLS key exchange + certificates | HNDL on RADIUS attributes (identities, VLANs, SGTs) | Medium/high |
| TACACS+ (NAD ↔ PSN) | None (MD5 obfuscation) | Not quantum-specific. Device-admin commands and passwords are protected only by the shared secret | High. Isolate or tunnel |
| Admin GUI / ERS / OpenAPI (443, 9060) | TLS + admin certificate | HNDL on admin sessions and API payloads | Medium |
| pxGrid 2.0 (WebSocket/REST over mTLS) | TLS + pxGrid certificates | HNDL on session/SGT context shared with consumers | Medium/high |
| Guest/BYOD/sponsor portals | TLS + portal certificate | HNDL on guest credentials | Medium |
| Inter-node (PAN ↔ MnT ↔ PSN replication, intra-cluster) | TLS + system certificates | HNDL on the full policy and identity database | Medium/high |
| ISE internal CA (BYOD/pxGrid certs) | RSA/ECDSA issuance | Forgery later. Long-lived internal roots matter | Medium |
| AD join (Kerberos/LDAPS), SCEP to external CA | TLS/Kerberos | Mostly inherited from AD/PKI | Medium |

## 2. Vendor PQC status (as found 2026-12-04)

- **Hybrid ML-KEM key exchange in ISE TLS (admin, portals, EAP, pxGrid):** No PQC statement found in the ISE 3.5 release notes or 3.3+ cipher guide as of 2026-12-05; no key-exchange group setting is documented.
- **ML-DSA certificates (system, EAP, pxGrid, internal CA):** No PQC statement found in the same documents as of 2026-12-05; the cipher guide lists only RSA/ECDSA (secp256r1/384r1/521r1) server certificates.
- **TLS 1.3:** ISE 3.3 added "Allow TLS 1.3" for the Admin GUI and 443 APIs only; "AAA communications and all types of internode communications do not support TLS 1.3". ISE 3.5 adds TLS 1.3 for guest/sponsor/hotspot portals, pxGrid, TACACS+ (TACACS+ over TLS 1.3 to NADs), Catalyst Center, Meraki, Duo, PEAP workflows and posture feed. EAP-TLS 1.3, RADIUS DTLS and inter-node are not listed (verified 2026-12-05).
- **Cisco-wide roadmap:** Cisco publishes a Quantum-Safe Communications roadmap and product-specific PQC pages (for example, 8000 Secure Router PQC FAQ and the Secure Firewall PQC roadmap). Whether ISE is listed and with what dates is [UNVERIFIED].
- **FIPS:** ISE 3.5 supports FIPS 140-3 mode (release notes, 2026-12-05). Whether its validated module includes ML-KEM/ML-DSA is [UNVERIFIED].

## 3. Configuration and where PQC is decided

- **EAP tunnels** are negotiated between the PSN's TLS stack and the **supplicant's** TLS stack. Windows native supplicant uses SChannel, which added hybrid groups (`X25519_MLKEM768` etc.) in 2026 updates, **off by default**. macOS/iOS, Android and wpa_supplicant/OpenSSL builds each have their own defaults. Even a PQ-capable PSN negotiates classical ECDHE unless both ends offer the same hybrid group.
- **Admin/portal/pxGrid TLS** is decided by the ISE appliance's TLS stack (CiscoSSL per the 3.5 release notes; pxGrid Cloud uses Go 1.24.x). No user-configurable group list is documented in the 3.3+ cipher guide (checked 2026-12-05). Cipher-suite and TLS-version settings live under Administration > System > Settings > Security Settings.
- **Front-ending:** for admin GUI/API access you can put a PQ-capable reverse proxy or a ZTNA connector that terminates hybrid ML-KEM in front of the admin interface, and restrict direct access to a management network. Do not proxy EAP or RADIUS this way.
- **RADIUS transport:** prefer RADIUS over DTLS/RadSec between NADs and PSNs where both support it. Otherwise carry RADIUS/TACACS+ inside a PQ-capable IPsec tunnel (IKEv2 with ML-KEM additional key exchange, RFC 9370) on WAN paths.

## 4. EAP sizing impact (plan before PQ certificates)

- ML-DSA-65 public keys are ~1.9 KB and signatures ~3.3 KB, versus about 300 bytes for P-256. A two-certificate ML-DSA chain plus client certificate makes EAP-TLS handshakes several times larger.
- EAP fragments at the EAP-TLS layer (Framed-MTU, typically ~1000–1400 bytes), and each fragment costs a RADIUS round trip. Expect 3–5x more Access-Challenge exchanges. Tune supplicant and NAD EAP timeouts and the RADIUS retransmit settings before you pilot.
- Hybrid key exchange alone adds ~2.3 KB per handshake (1216 + 1120 bytes for X25519MLKEM768), which is manageable. Certificates are the larger problem.

## 5. Verification

```bash
# Admin portal / ERS / pxGrid: which groups does ISE accept? (OpenSSL 3.5+ client)
openssl s_client -connect ise-pan.corp.local:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -Ei 'Negotiated|group|Protocol'
openssl s_client -connect ise-pan.corp.local:8910 -tls1_3 -groups X25519MLKEM768 </dev/null   # pxGrid
# Failure to connect with only the hybrid group offered = no hybrid support on that port.
```

- EAP: capture on the PSN (Operations > Troubleshoot > Diagnostic Tools > TCP Dump) and decode the EAP-TLS ClientHello/ServerHello in Wireshark. Look at `key_share` (0x11EC = X25519MLKEM768) and the selected group.
- RADIUS Live Logs show the TLS version and cipher for EAP sessions (Authentication Details). The negotiated group is not shown there. [UNVERIFIED]

## 6. Interim hardening (do now)

- Move users from **PEAP-MSCHAPv2 to EAP-TLS** (or TEAP with EAP-TLS inner). Recorded PEAP tunnels plus a future quantum break expose crackable credential hashes. EAP-TLS exposes no reusable secret.
- Enable **TLS 1.3** where your ISE release supports it ("Allow TLS 1.3" for admin/API in 3.3+; more services in 3.5), and disable TLS 1.0/1.1 and non-AEAD ciphers. Prefer AES-256-GCM suites.
- Enforce **Message-Authenticator** on all RADIUS clients (Blast-RADIUS) and move WAN RADIUS to DTLS/RadSec or IPsec.
- Keep TACACS+ on an isolated management network, or tunnel it. Do not send it across untrusted links.
- **Shorten certificate lifetimes** for EAP, admin and pxGrid certificates, automate renewal (SCEP/EST from the enterprise PKI), and avoid long-lived ISE internal CA roots. This makes the later swap to ML-DSA a renewal.
- Put admin, ERS and pxGrid access behind a management network or PQ-capable proxy. Inventory every pxGrid consumer and its TLS stack.

## 7. Gaps and roadmap

- ISE hybrid ML-KEM support, ML-DSA certificates and the ISE internal CA PQC roadmap: none stated in the ISE 3.5 release notes as of 2026-12-05.
- EAP-TLS 1.3 interop with PQ-enabled supplicants (SChannel opt-in, wpa_supplicant + OpenSSL 3.5): untested in vendor docs. [UNVERIFIED]
- Re-check the ISE 3.5+ release notes and the Cisco Quantum-Safe Communications roadmap for current statements.

## Sources

- https://www.cisco.com/c/en/us/td/docs/security/ise/3-5/release_notes/cisco-ise-release-notes-35.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/support/docs/security/identity-services-engine-33/221570-configure-ciphers-in-ise-3-3-and-later.html (fetched 2026-12-05)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later — SChannel hybrid groups, off by default (fetched 2026-12-04 by a sibling agent; replaces the old tls-supported-groups URL, 404 on 2026-12-05)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- Standards primer (FIPS 203/204/205, NIST IR 8547, CNSA 2.0): see the `pki` and `overview` skills.
