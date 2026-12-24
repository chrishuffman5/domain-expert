# Windows Server Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version and patch level.

Read this for: BitLocker on servers, SMB/WinRM/RDP/Schannel transport defaults, hybrid ML-KEM TLS groups, and what PQC inherits from the OS.

## Storage encryption

- **BitLocker** is an optional component on Windows Server 2016-2025 (install the BitLocker feature; add Enhanced Storage for hardware-encrypted drives). Not on by default on servers.
- Ciphers: AES in XTS or CBC mode, 128- or 256-bit. The device-encryption default is `XTS-AES 128`; set `XtsAes256` by policy **before** encryption starts (changing it later means decrypt and re-encrypt).
- Protectors: TPM (1.2+, TPM 2.0 needs native UEFI, no CSM), TPM+PIN, startup key (mandatory without a TPM), recovery password. Escrow recovery passwords to AD DS (policy "Choose how BitLocker-protected operating system drives can be recovered" must be enabled).
- With a PIN or startup key, resume from hibernation also requires it. Pagefile handling is not described on the BitLocker overview; the pagefile sits on the OS volume and is covered when that volume is encrypted.
- SMB encryption does not cover data at rest; BitLocker does (Microsoft's own split). CSVs and Hyper-V hosts: see the `failover-clustering` and `hyper-v` skills.
- DPAPI-NG / gMSA / dMSA / LAPS secret algorithms: not re-checked in this pass (see `pqc-security.md`).

## Transport encryption

- **Schannel TLS**: Windows Server 2022/2025 list TLS 1.0, 1.1, 1.2 and 1.3 as enabled by default for client and server (TLS 1.3 from Server 2022; never enable it on older builds). Microsoft announced TLS 1.0/1.1 off by default only for Insider builds, not in-market releases, so disable them yourself. Default key-exchange groups: `curve25519`, `nistP256`, `nistP384`.
- **SMB 3.1.1**: AES-128-GCM by default, AES-256-GCM/CCM from Server 2022 (negotiated when both sides support it; mandate by GPO). Encryption is opt-in per share (`Set-SmbShare -EncryptData $true`) or server-wide (`Set-SmbServerConfiguration -EncryptData $true`). `RejectUnencryptedAccess` defaults to `$true`. Disable SMB1, or a downgrade defeats the encryption requirement. Clients can force it with UNC Hardening or `New-SmbMapping -RequirePrivacy $true`. SMB over QUIC uses TLS 1.3 over UDP 443.
- **WinRM / PowerShell remoting**: HTTP 5985, HTTPS 5986. WinRM always encrypts remoting traffic after authentication: Kerberos (AES-256 etype on modern systems) or TLS on HTTPS. NTLM message encryption is RC4-128 and Basic provides none, so workgroup/IP-address connections need HTTPS.
- **RDP, LDAPS, IIS/http.sys, ADFS, WAC**: Schannel, so they follow the system protocol and group order above.
- **Hyper-V live migration** is unencrypted per Learn (see `hyper-v`). Cluster traffic: see `failover-clustering`.

## Post-quantum status

- CNG ML-KEM/ML-DSA GA on Windows Server 2025 with KB5068861 (2025-11-11, build 26100.7171).
- Schannel hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` (and pure `mlkem512/768/1024`) are TLS 1.3-only and **disabled by default**. Server 2025 did not ship with them; Microsoft's FAQ ties Server 2025 support to the July 2026 update (KB5099536), while the Learn page still lists Insider minimums (Server build 29550). Confirm with `Get-TlsEccCurve` on your build.
- No PQC for SMB signing/encryption keys, Kerberos, BitLocker or IPsec is documented. Detail and KB matrix: `references/pqc-security.md`.

## Actions

1. Disable TLS 1.0/1.1 and SMB1 on every server; Microsoft has not turned them off on in-market releases.
2. Require SMB encryption on shares with sensitive data and set AES-256 by GPO; enforce client-side with UNC Hardening.
3. Use HTTPS listeners (5986) for any WinRM remoting that can fall back to NTLM or crosses untrusted networks.
4. Enable BitLocker with `XtsAes256` + TPM(+PIN) on physical servers and escrow recovery passwords to AD DS before encrypting.
5. On patched Server 2025 TLS terminators, pilot `x25519_mlkem768` at position 0 with classical groups kept after it; use one method (GPO or cmdlet), not both.

## Verification gaps

- Learn's groups page gives Insider build minimums, not the GA KB; KB5099536 comes from Microsoft's techcommunity FAQ only (not re-fetched 2026-12-05).
- The SMB security page does not state the SMB signing-required default on Server 2025.
- No Microsoft page fetched states the RDP security-layer default or `AllowUnencrypted` default for WinRM.

## Sources

- https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/ (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/protocols-in-tls-ssl--schannel-ssp- (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/winrm-security?view=powershell-7.6 (fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (fetched 2026-12-05 by the hyper-v batch)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04, not re-fetched)
