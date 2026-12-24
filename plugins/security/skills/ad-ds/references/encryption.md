# AD DS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify on each DC (`Get-TlsEccCurve`, `Get-BitLockerVolume`, event 4768/4769 etypes).

This file is the security plugin's reference for Windows SChannel on servers; `ad-cs` and `ad-fs` point here.

## Storage encryption

- **NTDS.dit, SYSVOL, logs, and system-state backups are not volume-encrypted by default.** Microsoft: DCs should have TPMs and "all volumes in the domain controller servers should be protected via BitLocker Drive Encryption", which "protects the directory against compromise even if disks are removed". BitLocker cannot be used on software RAID, SAS, SAN/NAS, or dynamic volumes, so use locally attached storage.
- Virtual DCs: separate hosts and storage from other VMs, or shielded VMs in Hyper-V (physical root of trust, remote attestation). Unencrypted VHDX copies are full NTDS.dit copies.
- Branch sites that cannot be physically secured: RODCs plus TPM + BitLocker.
- Secret attributes: AD protects password hashes inside NTDS.dit with internal keys; the exact algorithms are not in the docs read (see gaps). Windows LAPS encrypted passwords use DPAPI-NG (see `references/pqc-security.md`).
- **Backups** of system state contain NTDS.dit and the keys to decrypt its secrets: encrypt and store them as tier 0.

## Transport encryption

- **Kerberos**: symmetric; enforce AES-256 etypes, remove RC4/DES (msDS-SupportedEncryptionTypes, GPO "Configure encryption types allowed for Kerberos").
- **LDAP 389**: require LDAP signing and channel binding (`LdapEnforceChannelBinding = 2`; see `references/best-practices.md`). SASL (Kerberos) sealing protects content; simple binds over 389 are cleartext.
- **LDAPS 636 / GC 3269 and StartTLS**: SChannel with the DC's certificate (KDC/Domain Controller Authentication or a Server Authentication cert). TLS 1.3 on Windows Server 2022+; 2016/2019 top out at TLS 1.2.
- **Replication (DRSR over RPC)**: Kerberos-authenticated RPC with encryption; inherits Kerberos keys.
- **SYSVOL/NETLOGON (SMB)**: require SMB signing (baseline in `references/best-practices.md`).
- Admin channels on DCs (ADWS 9389, WinRM HTTPS, RDP) share the same SChannel configuration.
- **SChannel PQ groups** (Windows Server 2025, KB5099536 2026-07-14): `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`, pure `mlkem512/768/1024`; TLS 1.3 only, not in legacy FIPS mode, **disabled by default**. Defaults stay `curve25519`, `nistP256`, `nistP384`. Enable with the ECC Curve Order GPO or `Enable-TlsEccCurve`; GPO overrides the cmdlet.

## Post-quantum status

- Kerberos core is symmetric and fine with AES-256. Public-key exposure is LDAPS/admin TLS (HNDL), PKINIT (smart cards, WHfB certificate trust), and KDC certificates.
- SChannel hybrids exist on Server 2025 but are off; older DCs have none. No Microsoft PQC PKINIT statement as of 2026-12-05.
- Full detail: `references/pqc-security.md`.

## Actions

1. BitLocker (TPM) on every DC volume and encrypted, tier-0 system-state backups.
2. Require LDAP signing + channel binding, or LDAPS; never allow simple binds over 389.
3. AES-only Kerberos; remove RC4/DES from accounts, trusts, and GPO.
4. Move DCs to Windows Server 2025 and enable hybrid ML-KEM groups first in the ECC curve order, keeping classical groups after them.
5. Inventory NTAuth and logon-certificate CAs; do not publish an ML-DSA CA to NTAuth until Microsoft documents PQC PKINIT.

## Verification gaps

- NTDS.dit secret-attribute encryption algorithms (PEK) and default LDAP signing/channel-binding enforcement per OS version: not stated in the docs fetched 2026-12-05.
- The Learn supported-groups page (updated 2026-05-29) lists minimum build 29550 for Windows Server 2025 (Insider) and no KB; the Microsoft FAQ names KB5099536 / build 26100.33158. Trust `Get-TlsEccCurve` on the box.

## Sources

- https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/security-best-practices/securing-domain-controllers-against-attack (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows-server/security/tls/tls-registry-settings (located via search 2026-12-05, not fetched)
