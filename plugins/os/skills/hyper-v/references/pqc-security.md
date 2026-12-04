# Hyper-V: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Hyper-V has no PQC settings of its own. Every protected channel it uses is provided by the host OS (Schannel, SMB, Kerberos, IPsec, CNG), so its PQC posture is the Windows Server posture. Read the `windows-server` skill's PQC reference for the Schannel group configuration and KB matrix.

## Quantum exposure inventory

| Surface | How it is protected | Exposure | Priority |
|---|---|---|---|
| Live migration over TCP (6600) | Kerberos/CredSSP authentication; the memory stream is not TLS-encrypted by the transport [UNVERIFIED] | Plaintext on the wire unless wrapped (SMB encryption, IPsec, isolated network) | High: isolate first |
| Live migration / storage migration over SMB (445) | SMB 3 signing/encryption, AES keys from Kerberos session | Symmetric (not Shor-exposed); depends on Kerberos auth path | Medium |
| Hyper-V Replica, certificate mode (HTTPS 443) | TLS via the host OS stack, RSA/ECDSA certs | Harvest-now-decrypt-later (HNDL) of replicated disks | Urgent for cross-site replica |
| Hyper-V Replica, Kerberos mode (HTTP 8080) | Kerberos auth; payload encryption not provided by Replica itself [UNVERIFIED] | Plaintext unless IPsec/VPN | High |
| Shielded VMs / Host Guardian Service | HGS attestation over HTTP(S); key protector wraps VM transport keys with guardian certificates (RSA) [UNVERIFIED for exact algorithms]; vTPM + BitLocker in guest | Key protector and HGS signing keys: forgery/decryption later; long-lived guardian keys | Plan now |
| Remote management (vmms 2179 / WinRM / WAC) | Kerberos, WinRM HTTPS via Schannel | HNDL for HTTPS paths | Medium |
| Guest OS TLS/SSH | Guest's own stack | Per guest | Per guest |

## Vendor PQC status

- No Hyper-V-specific PQC feature, setting or roadmap found in Microsoft documentation as of 2026-12-04.
- Inherited from the host: ML-KEM/ML-DSA in CNG (Windows Server 2025, Nov 2025 update) and opt-in hybrid ML-KEM TLS 1.3 groups in Schannel (Windows Server 2025, July 14, 2026 update KB5099536). Any Hyper-V component that uses Schannel TLS 1.3 (Replica certificate mode, HGS HTTPS, WinRM HTTPS) should pick these up once enabled on both endpoints [UNVERIFIED per component].
- No PQC support documented for HGS guardian/key-protector certificates or vTPM.

## Configuration

1. Patch hosts to the Windows Server 2025 TLS update, then on every host and replica partner:
   ```powershell
   Enable-TlsEccCurve -Name "X25519_MLKEM768" -Position 0
   Get-TlsEccCurve
   ```
   (or the ECC Curve Order GPO; never both).
2. Prefer SMB as the live migration transport with SMB encryption, or keep the migration network non-routed/isolated:
   ```powershell
   Set-VMHost -VirtualMachineMigrationPerformanceOption SMB
   Set-SmbServerConfiguration -EncryptionCiphers "AES_256_GCM,AES_256_CCM" -Confirm:$false
   ```
3. Use certificate-based Replica over HTTPS (TLS 1.3) for any replication leaving the datacenter, or carry Kerberos-mode Replica inside a PQC-capable VPN/IPsec tunnel.
4. Keep guest BitLocker on XTS-AES-256 for shielded VMs.

## Verification

- `Get-TlsEccCurve` on both ends of a Replica/HGS relationship.
- Capture Replica (443) or HGS traffic and filter `tls.handshake.extensions_key_share_group` in Wireshark; confirm a hybrid group is selected.
- `Get-VMHost | Select VirtualMachineMigrationPerformanceOption` and `Get-SmbConnection | Select Dialect,Encrypted` during a migration.

## Interim hardening

- Dedicated, non-routed VLANs for live migration and cluster traffic; never migrate across untrusted links without IPsec/SMB encryption.
- Inventory and shorten lifetimes of Replica server certificates and HGS signing/encryption certificates; store them in CNG KSPs/HSMs to stay crypto-agile.
- Front cross-site replication with a VPN or WAN appliance that supports hybrid ML-KEM IKEv2 if Schannel hybrids cannot be enabled.

## Gaps and roadmap

- No published plan for PQC key protectors, HGS attestation signing, or vTPM endorsement keys.
- Microsoft Quantum Safe Program targets products and services transitioning by 2029 (accelerated June 2026), with no Hyper-V-specific milestones.

## Sources

- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-04)
- https://techcommunity.microsoft.com/t5/microsoft-security-community/post-quantum-cryptography-apis-now-generally-available-on/ba-p/4469093 (fetched 2026-12-04)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04)
