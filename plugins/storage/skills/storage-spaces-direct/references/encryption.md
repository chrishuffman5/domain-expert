# Storage Spaces Direct (S2D) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Windows-wide TLS/SChannel and CNG detail lives in the `os` plugin's `windows-server` skill; this file covers the S2D-specific surface.

## Storage encryption

- **Off by default on Windows Server.** Azure Local enables BitLocker by default on data volumes created at deployment (manage with `Get-/Enable-ASBitLocker`). On Windows Server, use **BitLocker on Cluster Shared Volumes** (CSV BitLocker support dates to Windows Server 2012); choose `XtsAes256` explicitly, since BitLocker defaults to XTS-AES-128.
- Key protectors: for CSVs, add an AD account protector for the cluster name object so any owner node can unlock, plus a recovery password escrowed to AD (Learn BitLocker-on-CSV page, located via search, not fetched) [UNVERIFIED]. Flag any certificate-based (RSA) protector as a quantum-vulnerable key wrap.
- SMB Encryption protects transit only; BitLocker is the at-rest control (Microsoft SMB security page).

## Transport encryption

- **SMB 3.1.1 (east-west, CSV redirected I/O, live migration over SMB, file shares):** ciphers AES-128-GCM/CCM and AES-256-GCM/CCM (AES-256 from WS2022/Win11). **Default negotiated cipher is AES-128-GCM.** Mandate AES-256 by Group Policy or `Set-SmbServerConfiguration -EncryptionCiphers`.
- Require encryption: `Set-SmbServerConfiguration -EncryptData $true` (server) or `Set-SmbShare -EncryptData $true` (share); `RejectUnencryptedAccess` defaults to `$true`. SMB Direct (RDMA) supports encryption from WS2022 with encryption before data placement.
- Signing: AES-128-GMAC negotiated on SMB 3.1.1 (WS2022+), AES-128-CMAC on 3.0. Pre-authentication integrity hashes negotiate/session setup into key derivation (does not stop SMB1 downgrade: remove SMB1).
- **Cluster intra-node storage traffic:** WS2022+ gives granular encrypt/sign control for CSV and storage bus layer (SBL) traffic on S2D. The PowerShell property name is not on the Learn pages read (see `pqc-security.md`).
- **SMB over QUIC** (WS2022 Azure Edition, WS2025): TLS 1.3 via SChannel. TLS 1.3 is enabled by default on WS2022+. WAC and WinRM HTTPS also use SChannel.

## Post-quantum status

- SMB encryption, signing and cluster traffic are symmetric with Kerberos-derived keys: not Shor-exposed. SChannel hybrid ML-KEM groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are off by default and affect SMB over QUIC, WAC and WinRM HTTPS. CNG ML-KEM/ML-DSA GA via KB5068861 (2025-11-11). Details: `pqc-security.md`.

## Actions

1. Enable BitLocker `XtsAes256` on every CSV with an AD protector plus escrowed recovery password.
2. Set SMB `EncryptionCiphers` to AES-256-GCM/CCM on servers and clients; require encryption on sensitive shares.
3. Enable cluster CSV/SBL encryption on WS2022+ where the storage network is not physically isolated.
4. Restrict Kerberos to AES-256 and remove RC4/NTLM and SMB1.
5. Test and enable SChannel hybrid groups for SMB over QUIC and WAC.

## Verification gaps

- Cluster storage-traffic property name and values, and BitLocker-on-CSV protector algorithms, are not on the Learn pages read (2026-12-05).

## Sources

- Microsoft Learn, SMB security enhancements: https://learn.microsoft.com/en-us/windows-server/storage/file-server/smb-security (fetched 2026-12-05)
- Microsoft Learn, What's new in Windows Server 2022 (AES-256 SMB, SMB Direct encryption, CSV/SBL encrypt/sign, TLS 1.3 default): https://learn.microsoft.com/en-us/windows-server/get-started/whats-new-in-windows-server-2022 (fetched 2026-12-05)
- Microsoft Learn, Protecting CSVs and SANs with BitLocker: https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-R2-and-2012/dn383585(v=ws.11) (located via search 2026-12-05, not fetched)
- Microsoft Learn, TLS supported groups in Windows 11 24H2 and later: https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified repo-wide 2026-12-05, not refetched)
- Microsoft Learn, Manage BitLocker encryption on Azure Local: https://learn.microsoft.com/en-us/azure/azure-local/manage/manage-bitlocker (read from the docs source 2026-12-25)
- Microsoft Support, KB5068861: https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified repo-wide, not refetched)
