# Hyper-V Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: VHDX/host volume encryption, vTPM and shielded VMs, live migration and Replica traffic encryption, and inherited Schannel PQC.

## Storage encryption

- Hyper-V does not encrypt VHD/VHDX files itself. Options: BitLocker on host volumes/CSVs (protects files at rest on the host) and BitLocker inside the guest keyed to a vTPM (protects the disk wherever it is copied).
- vTPM state and shielded VMs: shielded VMs use vTPM + guest BitLocker with keys released by the Host Guardian Service (HGS); the key protector wraps VM transport keys with guardian certificates (RSA) [UNVERIFIED for exact algorithms].
- Checkpoints (AVHDX), saved-state/memory files (`.vmrs`) and Replica copies hold guest memory and disk data in the clear unless the underlying volume is BitLocker-encrypted.
- Host key protectors follow Windows BitLocker (TPM, recovery password); see the `windows-server` skill.

## Transport encryption

- **Live migration (TCP 6600)**: Microsoft: "To provide the best performance, live migration traffic isn't encrypted." Use a dedicated network/VLAN, or SMB transport with SMB encryption, or IPsec.
- **SMB traffic** (SMB live migration, VMs on SMB 3 shares): "By default, SMB traffic isn't encrypted ... SMB encryption is the preferred method."
- **Hyper-V Replica**: "If you use certificate-based authentication, Hyper-V Replica encrypts the traffic. If you use Kerberos-based authentication, traffic isn't encrypted." Certificate mode uses HTTPS via Schannel.
- **Cluster communication** (Hyper-V clusters): signed by default, encrypted only with `(Get-Cluster).SecurityLevel = 2` (see the `failover-clustering` skill).
- **Management** (WinRM/WAC/HGS HTTPS): Schannel on the host; Microsoft recommends firewall/IPsec isolation of the management network.

## Post-quantum status

- No Hyper-V PQC setting. Schannel hybrid ML-KEM groups are TLS 1.3-only and disabled by default; Windows Server 2025 did not ship with them enabled. Enabling them affects certificate-mode Replica, HGS HTTPS and WinRM HTTPS once both ends are patched (servicing KB and build in the `windows-server` skill).
- CNG ML-KEM/ML-DSA APIs arrived on Windows Server 2025 with KB5068861 (November 11, 2025). No PQC for HGS guardians, key protectors or vTPM is documented.
- Unencrypted live migration and Kerberos-mode Replica are plaintext today: isolation matters more than PQC there. Detail: `references/pqc-security.md`.

## Actions

1. Never let live migration or Kerberos-mode Replica cross untrusted networks; use dedicated VLANs, SMB encryption (AES-256) or IPsec.
2. Use certificate-based Replica for anything leaving the datacenter, and enable the hybrid Schannel group on both partners once patched.
3. BitLocker host volumes/CSVs and use vTPM + guest BitLocker for sensitive VMs; protect checkpoint and saved-state files the same way.
4. Keep Replica and HGS certificates short-lived in CNG KSPs/HSMs so they can be re-keyed when PQC certificates are supported.

## Verification gaps

- Algorithms used by HGS key protectors and vTPM state encryption were not confirmed in a fetched Microsoft page as of 2026-12-05.
- No Microsoft roadmap for PQC in shielded VMs or HGS attestation.

## Sources

- https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/failover-cluster-network-recommendations (live migration, SMB, Replica and cluster encryption defaults; fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (Schannel ML-KEM groups disabled by default; fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (CNG/.NET ML-KEM and ML-DSA on Windows Server 2025; fetched 2026-12-05)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (Windows Server 2025 Schannel servicing; fetched 2026-12-04, not re-fetched)
