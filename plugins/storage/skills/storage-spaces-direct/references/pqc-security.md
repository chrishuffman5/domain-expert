# Storage Spaces Direct (S2D): Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web budget ran out during this pass. Windows-wide PQC facts were verified by sibling passes on 2026-12-04 (see Sources). S2D-specific behaviour follows from SMB 3.1.1 and Windows design. Anything not confirmed is marked.

## Quantum exposure inventory

| Surface | Crypto used | Quantum risk | Priority |
|---|---|---|---|
| East-west storage traffic (SMB 3.1.1 / SMB Direct between nodes, CSV redirected I/O, Storage Bus) | SMB encryption/signing with AES-GCM/CCM. Keys are derived from Kerberos (or NTLM) session keys | **Symmetric.** No public-key key exchange, so Shor does not apply. Use AES-256 | Low |
| Hyper-V live migration over SMB | As above | Symmetric | Low |
| SMB over QUIC (file shares served from the cluster; WS2025, WS2022 Azure Edition) | TLS 1.3 via SChannel | Harvest-now-decrypt-later (HNDL) if classical ECDHE. Hybrid groups exist in SChannel but are off by default | High |
| Windows Admin Center, WinRM over HTTPS, Azure Arc / Azure Local cloud connectivity | TLS via SChannel | HNDL on admin credentials and config | Medium |
| Kerberos authentication | Symmetric (AES enctypes). PKINIT/smart-card logon and LDAPS to DCs are classical public-key | Kerberos core is not Shor-exposed. PKINIT/LDAPS are | Low to medium |
| Cluster communication (`SecurityLevel`) | Signed or encrypted with Kerberos-derived keys | Symmetric | Low |
| BitLocker on CSVs | XTS-AES (128 by default, 256 if configured) | Use XTS-AES-256 to meet CNSA 2.0 | Low |
| AD CS-issued certificates (QUIC, WAC, RDP) | RSA/ECDSA; ML-DSA CAs available from KB5087539 | Forgery later | Medium |

## Vendor PQC status

- **SChannel:** hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are **off by default** (Microsoft Learn, TLS supported groups in Windows 11 24H2 and later). They apply to SMB over QUIC, WAC, and WinRM HTTPS once enabled.
- **CNG:** ML-KEM and ML-DSA reached GA on Windows Server 2025 / Windows 11 24H2 with KB5068861 (2025-11-11). AD CS can issue from ML-DSA CAs from KB5087539 (2026-05). Whether SChannel accepts ML-DSA server certificates for SMB over QUIC is [UNVERIFIED].
- **SMB encryption itself** has no PQ dimension. It is already symmetric. Microsoft's Quantum Safe Program targets 2029.

## Configuration

```powershell
# Prefer AES-256 for SMB encryption (WS2022+)
Set-SmbServerConfiguration -EncryptionCiphers "AES_256_GCM, AES_256_CCM" -Confirm:$false
Set-SmbClientConfiguration -EncryptionCiphers "AES_256_GCM, AES_256_CCM" -Confirm:$false
# Encrypt cluster traffic (0 = clear, 1 = signed, 2 = encrypted) [UNVERIFIED values]
(Get-Cluster).SecurityLevel = 2
# Encrypt CSV and Storage Bus Layer (SBL) traffic (0 = clear, default; 1 = signed; 2 = encrypted) [UNVERIFIED values]
Get-Cluster | Format-List *SecurityLevel*          # confirm the property name on your build first
(Get-Cluster).SecurityLevelForStorage = 2          # see the name caveat below
# BitLocker CSVs with 256-bit XTS
Enable-BitLocker -MountPoint C:\ClusterStorage\Volume1 -EncryptionMethod XtsAes256 -RecoveryPasswordProtector
```

- **Kerberos:** restrict accounts to AES-256 (`msDS-SupportedEncryptionTypes`) and disable RC4/NTLM where possible. Then the SMB session keys come from AES-256 Kerberos.
- **SMB over QUIC, WAC, WinRM:** enable the SChannel hybrid groups with the 2026 update, following the Microsoft Learn page in Sources. Test client compatibility before you deploy cluster-wide.

## Verification

```powershell
Get-SmbServerConfiguration | Select EncryptionCiphers, EncryptData, RequireSecuritySignature
Get-SmbConnection | Select ServerName, Dialect, Encrypted, Signed
(Get-Cluster) | Select SecurityLevel, SecurityLevelForStorage
Get-BitLockerVolume | Select MountPoint, EncryptionMethod
```

For SMB over QUIC/WAC, capture the TLS handshake (Wireshark, `pktmon`) and look for ServerHello `key_share` group 0x11EC (X25519MLKEM768). From a Linux host with OpenSSL 3.5+: `openssl s_client -connect <wac-host>:443 -groups X25519MLKEM768 -brief`.

## Interim hardening

- Require SMB encryption with AES-256 on the cluster and on sensitive shares. This removes the only bulk-data transport concern.
- Keep the storage and management networks separate and non-routed. Place SMB over QUIC endpoints behind policy that limits who can reach them.
- Remove NTLM and RC4 where possible. Weak NTLM session keys are a classical problem that matters more than quantum risk.
- Plan AD CS migration (ML-DSA CA hierarchy) for long-lived internal roots.

## Gaps and roadmap

- SChannel hybrid groups are off by default. Defaults may change in a later Windows release [UNVERIFIED].
- Storage-traffic property name: it appears as both `SecurityLevelToStorage` and `SecurityLevelForStorage`, with values 0 = clear text (default), 1 = CSV and SBL signed, and 2 = CSV and SBL encrypted. Microsoft Learn (What's new in Windows Server 2022, fetched 2026-12-05) confirms that granular encrypt/sign control of CSV and SBL traffic arrived in Windows Server 2022, but gives no property name [UNVERIFIED: exact name and values]. Run `Get-Cluster | Format-List *SecurityLevel*` and use the name it shows.

## Sources

- Microsoft Learn, TLS supported groups in Windows 11 24H2 and later (hybrid ML-KEM in SChannel, off by default): https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (replaces the old .../tls-supported-groups URL, 404 on 2026-12-05; verified repo-wide, not refetched)
- Microsoft Support, KB5068861 (CNG ML-KEM/ML-DSA GA): https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified repo-wide, not refetched)
- Microsoft Learn, What's new in Windows Server 2022 (CSV/SBL encrypt/sign): https://learn.microsoft.com/en-us/windows-server/get-started/whats-new-in-windows-server-2022 (fetched 2026-12-05)
- AD CS ML-DSA CAs (KB5087539), Microsoft Quantum Safe Program 2029: sibling verification 2026-12-04, per the batch spec (not refetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standard; not fetched in this pass)
