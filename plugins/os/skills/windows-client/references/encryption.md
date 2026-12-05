# Windows Client Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version and patch level.

Read this for: BitLocker / device encryption on Windows 10/11, SMB/WinRM/Schannel client defaults, and hybrid ML-KEM TLS groups.

## Storage encryption

- **Device encryption** (automatic BitLocker) starts after OOBE on qualifying hardware. Windows 11 24H2 dropped the Modern Standby/HSTI and DMA-port prerequisites, so far more devices now encrypt automatically. It covers the OS and fixed drives only, not USB.
- Until the recovery key is backed up (Entra ID, AD DS, or Microsoft account) and the TPM protector is created, the volume uses a **clear key**. Local-account-only devices stay effectively unprotected even though the data is encrypted.
- Opt-out: `HKLM\SYSTEM\CurrentControlSet\Control\BitLocker` `PreventDeviceEncryption` = 1 (REG_DWORD). Turning device encryption off stops it from re-enabling itself.
- Ciphers: AES XTS or CBC, 128/256-bit. The device-encryption default is `XTS-AES 128`. Set `XtsAes256` by policy (Intune/GPO) **before** encryption starts.
- Protectors: TPM (TPM 2.0 needs native UEFI, no CSM), TPM+PIN, startup key, recovery password. Password protectors are discouraged and disabled by default (no lockout). BitLocker To Go: password, smart card or recovery password.
- With a PIN or startup key set, resume from hibernation also requires it. The overview page does not mention the pagefile; it lives on the OS volume.

## Transport encryption

- **Schannel**: Windows 11 lists TLS 1.0-1.3 and DTLS 1.0/1.2 as enabled by default for client and server. TLS 1.0/1.1 default-off was announced only for Insider builds. Default groups: `curve25519`, `nistP256`, `nistP384`.
- **SMB client**: SMB 3.1.1 negotiates AES-128-GCM by default, or AES-256 when the server supports it (Windows 11+). Require encryption from the client with UNC Hardening (MS15-011 GPO) or `New-SmbMapping -RequirePrivacy $true` / `net use ... /REQUIREPRIVACY`.
- **WinRM** (if enabled): encrypted after authentication (Kerberos AES-256, TLS on 5986). NTLM is RC4-128 and Basic has no encryption.
- **Browsers** use their own TLS stacks, not Schannel policy. **OpenSSH client** (`ssh.exe`) has its own KEX list.

## Post-quantum status

- CNG ML-KEM/ML-DSA GA on Windows 11 24H2/25H2 with KB5068861 (2025-11-11, build 26100.7171).
- Schannel hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` (plus pure ML-KEM) are TLS 1.3-only and **disabled by default**. Learn lists minimum builds 26100.8514 (24H2/25H2) and 28000.2173 (26H2); the FAQ names KB5089573 (May 2026 preview).
- Windows 10 has no published PQC path. Detail: `references/pqc-security.md`.

## Actions

1. Enforce `XtsAes256` + TPM(+PIN) by policy before first encryption, and confirm recovery keys are escrowed (Entra ID/AD DS) so devices leave clear-key state.
2. Disable TLS 1.0/1.1 by policy; Windows 11 in-market builds still enable them.
3. Require SMB encryption for sensitive shares with UNC Hardening rather than relying on server settings.
4. Pilot `x25519_mlkem768` at position 0 (ECC Curve Order GPO/Intune or `Enable-TlsEccCurve`) in a ring; keep classical groups after it.
5. Retire Windows 10 (including ESU) for PQC-sensitive users.

## Verification gaps

- The Learn groups page gives build minimums, not KB numbers; KB5089573 comes from Microsoft's techcommunity FAQ (not re-fetched 2026-12-05).
- No fetched page states whether Windows 11 24H2 requires SMB signing by default.

## Sources

- https://learn.microsoft.com/en-us/windows/security/operating-system-security/data-protection/bitlocker/ (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/protocols-in-tls-ssl--schannel-ssp- (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/winrm-security?view=powershell-7.6 (fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (fetched 2026-12-05 by the hyper-v batch)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04, not re-fetched)
