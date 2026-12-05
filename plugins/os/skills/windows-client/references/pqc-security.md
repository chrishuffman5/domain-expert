# Windows 10/11 Client: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Server-side detail (AD CS, RDP host, IIS, Quantum Safe Program roadmap) lives in the `windows-server` skill's PQC reference; this file covers what a desktop fleet owner must decide.

## Quantum exposure inventory

| Surface | Crypto | Exposure | Priority |
|---|---|---|---|
| Schannel/WinHTTP clients (Outlook, Office, Windows Update, Intune agent, .NET apps, PowerShell `Invoke-WebRequest`) | TLS ECDHE | Harvest-now-decrypt-later (HNDL) | Urgent |
| Browsers (Edge, Chrome, Firefox) | Their own TLS stacks (BoringSSL / NSS), not Schannel | HNDL | Already mitigated by browser defaults [UNVERIFIED for Edge default] |
| RDP client (mstsc) | Schannel TLS | HNDL | High for admins |
| VPN client (Always On VPN IKEv2, third-party) | IKEv2 DH, certs | HNDL | High |
| Wi-Fi 802.1X EAP-TLS | TLS + device/user certs | HNDL | Medium |
| Windows Hello for Business, smart cards, Kerberos PKINIT | RSA/ECC keys in TPM | Forgery later / PKINIT HNDL | Medium |
| BitLocker / Device Encryption | AES-XTS, TPM sealing | Data at rest not Shor-exposed; recovery-key escrow rides on TLS | Low |
| Code signing, SmartScreen, Secure Boot | RSA/ECDSA signatures | Forgery later; vendor-controlled | Track vendor |

## Vendor PQC status

- **CNG APIs**: ML-KEM and ML-DSA GA on Windows 11 24H2/25H2 from the November 2025 update (KB5068861, build 26100.7171), plus .NET 10 (released 2025-11-11; verified on support.microsoft.com 2026-12-05). No Windows 10 support is mentioned in Microsoft's announcements; treat Windows 10 (including ESU/LTSC) as having no PQC [UNVERIFIED as an explicit Microsoft statement].
- **Schannel TLS 1.3**: hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` and pure `mlkem512/768/1024` are supported but **disabled by default** (TLS 1.3 only, not in legacy FIPS mode). Windows 11 24H2/25H2 from KB5089573 (May 26, 2026 preview, builds 26100.8524 / 26200.8524); Windows 11 26H1 from KB5095091 (June 23, 2026 preview, build 28000.2340); pure ML-KEM Schannel update KB5120998 (Aug 27, 2026 preview).
- **ML-DSA certificates**: Windows 11 24H2/25H2 with KB5067036 (2025-10 non-security update) or later is the client requirement for AD CS ML-DSA certificates. ML-DSA TLS client/server certificates in Schannel are not documented.
- **Intune**: Microsoft said the Certificate Connector is being enhanced for PQC keys/signatures (SCEP and PKCS #12) with no date.

## Configuration

```powershell
# Elevated; system-wide; no reboot
Enable-TlsEccCurve -Name "x25519_mlkem768" -Position 0
Get-TlsEccCurve
```

- Fleet-wide: GPO or Intune ADMX/Settings Catalog equivalent of Computer Configuration > Administrative Templates > Network > SSL Configuration Settings > **ECC Curve Order**, listing hybrids first then `curve25519`, `nistP256`, `nistP384`. Policy overrides the cmdlet; pick one method.
- Pilot in a ring first: some legacy servers and middleboxes fail on the larger ClientHello. Microsoft itself frames enabling as opt-in because the list applies to every Schannel consumer.
- BitLocker: use `-EncryptionMethod XtsAes256` (already the pattern in SKILL.md).

## Verification

- `Get-TlsEccCurve` shows hybrid groups first.
- Wireshark filter `tls.handshake.extensions_key_share_group` on traffic from Schannel apps.
- Edge/Chrome DevTools > Security shows the browser's negotiated group (browser stack, not Schannel).
- `Get-HotFix` / `winver` to confirm the build meets the KB minimums above.

## Interim hardening

- Prioritize moving Windows 10 devices to Windows 11; Windows 10 has no announced PQC path.
- Disable TLS 1.0/1.1; keep TLS 1.3 enabled.
- Use XTS-AES-256 for BitLocker; escrow recovery keys only over managed channels (Entra ID/Intune, AD).
- Keep certificate templates on CNG KSPs (TPM KSP) so devices can move to ML-DSA when AD CS/Intune support lands.
- Prefer VPNs/ZTNA clients whose vendors publish ML-KEM support for remote-access tunnels.

## Gaps and roadmap

- No default-on date for hybrid Schannel groups [UNVERIFIED].
- No PQC statement for Windows Hello for Business, EAP-TLS, IKEv2 client, or Secure Boot.
- Microsoft Quantum Safe Program targets transition by 2029 (accelerated from early adoption 2029 / completion 2033); see the `windows-server` skill.

## Sources

- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (CNG/.NET ML-KEM, ML-DSA GA; fetched 2026-12-05 by the hyper-v batch)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04)
- https://techcommunity.microsoft.com/blog/microsoft-security-blog/post-quantum-cryptography-comes-to-windows-insiders-and-linux/4413803 (fetched 2026-12-04)
- https://learn.microsoft.com/windows-server/identity/ad-cs/post-quantum-cryptography-overview (fetched 2026-12-04)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04)
- https://www.microsoft.com/security/blog/2025/08/20/quantum-safe-security-progress-towards-next-generation-cryptography/ (fetched 2026-12-04)
