# Windows Server: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Windows Server is a crypto provider other software inherits from: anything built on CNG/SymCrypt, Schannel, http.sys, WinHTTP, .NET on Windows, RDP, SMB over QUIC, LDAPS, AD CS, IIS and WinRM-over-HTTPS gets its PQC posture from the OS settings described here.

## Quantum exposure inventory

| Surface | Public-key crypto used | Exposure type | Priority |
|---|---|---|---|
| Schannel TLS (IIS, http.sys, WinRM HTTPS, LDAPS, ADFS, WAC, SQL TLS, RDP TLS) | ECDHE/RSA key exchange, RSA/ECDSA certs | Key exchange: harvest-now-decrypt-later (HNDL) | Urgent |
| RDP | TLS 1.3 via Schannel (CredSSP/NLA inside) | HNDL on session content | Urgent for internet-exposed/jump hosts |
| SMB over QUIC (TCP 443/UDP) | TLS 1.3 handshake, ECDSA/RSA server cert | HNDL | Urgent for edge file servers |
| SMB 3.x over TCP 445 (signing/encryption) | Keys derived from Kerberos/NTLM session keys (symmetric) | Low direct Shor exposure; depends on how the auth exchange was protected | Medium |
| Kerberos (AES etypes) | Symmetric; PKINIT (smart card, Windows Hello for Business cert trust, macOS PSSO) uses RSA/ECDH | PKINIT key agreement is HNDL; AES tickets are not Shor-exposed | Medium |
| IPsec / IKEv2 (Always On VPN, RRAS, connection security rules) | DH/ECDH, cert auth | HNDL | High for site-to-site |
| OpenSSH server (installed by default on 2025) | KEX + host keys | HNDL on KEX | High if used for admin |
| AD CS (CA, templates, OCSP, NDES) | RSA/ECDSA signing | Forgery later; roots live 10-20 years | Plan now (long-lived roots) |
| Code signing, Secure Boot, driver signing, WDAC policies | RSA/ECDSA signatures | Forgery later; firmware trust anchors are hard to rotate | Plan now (vendor-driven) |
| BitLocker | AES-XTS with TPM-sealed keys (TPM uses RSA/ECC for sealing/attestation) | Data-at-rest AES-256 is not Shor-exposed; key escrow paths over TLS are | Low; prefer XTS-AES-256 |
| DPAPI-NG / gMSA / dMSA, LAPS encrypted passwords | Mix of symmetric and AD-stored secrets protected by RSA/ECDH [UNVERIFIED for exact algorithms] | HNDL if captured from network/AD replicas | Medium |

Key exchange is the urgent part (recorded traffic can be decrypted later). Signatures only matter once a quantum computer exists, except for long-lived trust anchors (root CAs, firmware and code-signing keys) that must stay valid for years.

## Vendor PQC status

**CNG / SymCrypt APIs**
- ML-KEM (FIPS 203) and ML-DSA (FIPS 204) are generally available in CNG and the certificate/cryptographic messaging functions on Windows Server 2025 and Windows 11 24H2/25H2 from the November 2025 update (KB5068861, OS build 26100.7171), and in .NET 10 (released 2025-11-11; verified on support.microsoft.com 2026-12-05). First shipped to Windows Insiders (Canary build 27852+) in May 2025.
- SLH-DSA is planned; no GA date published.

**Schannel TLS 1.3 hybrid / pure ML-KEM key exchange**
- Supported groups (TLS 1.3 only, not available in legacy FIPS mode, **disabled by default**): hybrids `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`; pure `mlkem512`, `mlkem768`, `mlkem1024`. Default enabled order stays `curve25519`, `nistP256`, `nistP384`.
- Microsoft's FAQ lists Windows Server 2025 support from the July 14, 2026 update (KB5099536, OS build 26100.33158); Windows 11 24H2/25H2 from KB5089573 (May 26, 2026 preview, builds 26100.8524/26200.8524). A pure-ML-KEM Schannel update followed (KB5120998, Aug 27, 2026 preview). The Learn "TLS supported groups" page still lists Insider minimums (Windows Server 2025 build 29550); trust the KB of your patch level and verify with `Get-TlsEccCurve`.
- Microsoft's own write-ups spell the groups with mixed case (`X25519_MLKEM768`, `SecP384r1_MLKEM1024`); the Learn table uses lowercase. Use the spelling `Get-TlsEccCurve` returns on your build.
- ML-DSA **certificates in TLS** are not part of this; servers keep classical RSA/ECDSA certificates for now, by design.

**AD CS**
- AD CS supports ML-DSA certificates ("Available (Phase 1)") on Windows Server 2025 with the 2026-05 security update (KB5087539) or later; clients need Windows 11 24H2/25H2 with KB5067036 or later. Requires CNG key storage providers (no legacy CSPs).
- Planned (Phase 2, no date): ML-KEM certificates, composite ML-DSA, composite ML-KEM, and full CEP/CES/NDES/OCSP support.

**RDP**
- Microsoft demonstrated RDP negotiating `SecP384r1MLKEM1024` between a patched Windows Server 2025 and Windows 11 by enabling the group system-wide; no RDP-specific setting exists. Microsoft advised it as an FYI, not yet a production recommendation, because the group order is system-wide.

**Not addressed by vendor docs (as of 2026-12-04)**
- SMB over QUIC docs do not mention PQC; it uses TLS 1.3 so it should follow the Schannel group order [UNVERIFIED].
- No PQC statement found for Kerberos PKINIT, IKEv2/RRAS, Windows OpenSSH KEX defaults, BitLocker, Secure Boot/UEFI signing, or Windows Hello for Business.

**Roadmap**
- Microsoft Quantum Safe Program (Aug 2025): early adoption of quantum-safe capabilities by 2029, complete transition of products and services by 2033, in three phases (foundational components, core infrastructure, all services and endpoints).
- June 30, 2026 update: the program was accelerated, stating a goal to "transition products and services to PQC by 2029".

## Configuration

Enable hybrid ML-KEM first in the Schannel group list (elevated PowerShell, no reboot; takes effect on next connection):

```powershell
Get-TlsEccCurve                                         # current order
Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0  # browser-compatible hybrid first
Enable-TlsEccCurve -Name "secp256r1_mlkem768" -Position 1
# CNSA 2.0 environments (ML-KEM-1024):
Enable-TlsEccCurve -Name "secp384r1_mlkem1024" -Position 0
```

- Group Policy alternative: Computer Configuration > Administrative Templates > Network > SSL Configuration Settings > **ECC Curve Order**, listing every group you want, in priority order. GPO overrides the cmdlets; never mix the two on one machine.
- Keep `curve25519`, `nistP256`, `nistP384` after the hybrids so non-PQC clients still connect.
- Ensure TLS 1.3 is enabled (default on 2022+); hybrid groups are TLS 1.3 only.
- Applications calling Schannel/WinHTTP/.NET `SslStream` on Windows inherit the system group order. Software that bundles its own TLS (OpenSSL, Java, Go, Node) does **not**; configure those separately.
- AD CS: build ML-DSA CAs as a separate parallel hierarchy (pure ML-DSA certs require every relying party in the chain to understand ML-DSA). Follow the Learn "configure ML-DSA certification authority" and "configure ML-DSA certificate templates" articles.
- Developers: ML-KEM/ML-DSA via CNG (`BCrypt*` with the new algorithm identifiers) or .NET 10 `System.Security.Cryptography` types.

## Verification

```powershell
Get-TlsEccCurve                     # hybrid groups present and at the top?
Get-HotFix | Sort InstalledOn -Desc | Select -First 5   # confirm required KB
```

```bash
# From any OpenSSL 3.5+ client
openssl s_client -connect server:443 -tls1_3 -brief            # prints "Negotiated TLS1.3 group: X25519MLKEM768"
openssl s_client -connect server:3389 -tls1_3 -brief -groups SecP384r1MLKEM1024:SecP256r1MLKEM768   # RDP
```

- Wireshark filter: `tls.handshake.extensions_key_share_group` (add a `tcp.stream` column to pair ClientHello/ServerHello).
- Edge/Chrome DevTools > Security tab shows the key exchange group for HTTPS sites.
- Microsoft reports X25519 vs X25519MLKEM768 at about 3-6% handshake latency and under 1% CPU.

## Interim hardening

- Enforce TLS 1.3 where clients allow; disable TLS 1.0/1.1 and non-ECDHE suites.
- Prefer `XtsAes256` for BitLocker and AES-256 for SMB encryption (`Set-SmbServerConfiguration -EncryptionCiphers`).
- Inventory certs and key sizes (`Get-ChildItem Cert:\LocalMachine\My`), shorten issuing-CA and leaf lifetimes, and keep templates on CNG KSPs so they can move to ML-DSA.
- Remove hard-coded algorithms from scripts/apps (crypto agility); let Schannel policy decide.
- Front internet-facing IIS/RDP Gateway with a PQC-capable proxy if you cannot patch to the 2026 TLS updates.
- Move admin SSH to OpenSSH builds with `mlkem768x25519-sha256` (check `ssh -Q kex`); Windows' bundled OpenSSH version varies by update [UNVERIFIED].

## Gaps and roadmap

- Hybrid TLS groups are opt-in; Microsoft has not announced when they become default [UNVERIFIED for any default-on date].
- No ML-DSA TLS server certificates in Schannel yet; AD CS can issue ML-DSA certs but TLS relying-party support is not documented.
- No published PQC plan for Kerberos PKINIT, IKEv2, Secure Boot, or BitLocker key protectors.
- AD CS Phase 2 (ML-KEM, composite certs, NDES/OCSP) has no date.

## Sources

- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (CNG/.NET ML-KEM, ML-DSA GA; fetched 2026-12-05 by the hyper-v batch)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/remote-desktop-protocol-and-pqc-tls-1-3-hybrid/4562178 (fetched 2026-12-04)
- https://techcommunity.microsoft.com/blog/microsoft-security-blog/post-quantum-cryptography-comes-to-windows-insiders-and-linux/4413803 (fetched 2026-12-04)
- https://learn.microsoft.com/windows-server/identity/ad-cs/post-quantum-cryptography-overview (fetched 2026-12-04)
- https://learn.microsoft.com/windows-server/storage/file-server/smb-over-quic (fetched 2026-12-04)
- https://www.microsoft.com/security/blog/2025/08/20/quantum-safe-security-progress-towards-next-generation-cryptography/ (fetched 2026-12-04)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04)
- https://csrc.nist.gov/pubs/fips/203/final , https://csrc.nist.gov/pubs/fips/204/final (NIST standards; not re-fetched)
