# Failover Clustering Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: encrypting cluster heartbeat/communication, CSV and S2D storage traffic, BitLocker on clustered disks, and what Schannel PQC means for clustered roles.

## Storage encryption

- The cluster service does not encrypt data. Clustered disks, CSVs and Storage Spaces Direct volumes are encrypted with BitLocker when you enable it; Microsoft documents BitLocker for CSV and SAN disks since Windows Server 2012 (cluster name object as an AD-based protector) [UNVERIFIED in this pass: page located, not fetched].
- BitLocker operations on a CSV push it into redirected I/O; schedule them in maintenance windows.
- The cluster database (CLUSDB, `HKLM\Cluster`) and witness files are not encrypted by the cluster; protect the system and witness volumes with BitLocker. Key protectors (TPM, recovery passwords) follow the Windows BitLocker model (see the `windows-server` skill).
- AES-XTS BitLocker is symmetric and not Shor-exposed; the RSA/ECC parts are AD/certificate-based protectors.

## Transport encryption

- **Cluster communication (UDP/TCP 3343)**: `(Get-Cluster).SecurityLevel` 0 = clear text, 1 = signed (default), 2 = encrypted. Microsoft: "By default, cluster communication isn't encrypted."
- **Storage traffic (CSV redirected I/O, S2D Storage Bus Layer)**: carried over SMB 3. Microsoft: "By default, SMB traffic isn't encrypted ... SMB encryption is the preferred method." A separate cluster property controls storage-traffic security; its exact name (`SecurityLevelForStorage` vs `SecurityLevelToStorage`) is [UNVERIFIED]; confirm with `Get-Cluster | fl *SecurityLevel*`.
- **Live migration between nodes**: "live migration traffic isn't encrypted"; isolate it or use SMB encryption/IPsec (see the `hyper-v` skill).
- **Clustered roles with TLS endpoints** (SQL Server FCI/AG listeners, file server, CAU, WAC): Schannel on each node. Hybrid ML-KEM groups exist but are disabled by default.
- Node-to-node authentication is Kerberos in domain-joined clusters; NTLM and workgroup-cluster auth details were not re-checked in this pass.

## Post-quantum status

- No PQC setting or roadmap for cluster communication. Heartbeat/CSV encryption keys are symmetric session keys derived from Kerberos/SMB, not directly Shor-exposed, but the session establishment is classical.
- Schannel: `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` (and pure ML-KEM groups) are TLS 1.3-only and disabled by default. Windows Server 2025 did not ship with them on at release; the Learn page lists a Windows Server 2025 Insider minimum build 29550, and Microsoft's FAQ lists GA servicing support (KB5099536, July 2026) as documented in the `windows-server` skill.
- CNG ML-KEM/ML-DSA APIs: added to Windows Server 2025 by KB5068861 (November 11, 2025).

## Actions

1. Set `(Get-Cluster).SecurityLevel = 2` and storage-traffic encryption for stretched or cross-site clusters; keep cluster/CSV networks non-routed everywhere.
2. Enable SMB encryption (AES-256) where CSV/S2D/live-migration traffic leaves an isolated segment.
3. BitLocker every CSV, S2D volume and witness disk; escrow recovery keys to AD.
4. Apply one identical Schannel group order on every node (`Get-TlsEccCurve`); add the hybrid group only on patched nodes and only when all clients of the role tolerate it.

## Verification gaps

- The storage-traffic security property name and its default value were not confirmed on a fetched Microsoft page as of 2026-12-05.
- No Microsoft statement found on PQC for cluster authentication or CNO/VCO Kerberos keys.

## Sources

- https://learn.microsoft.com/en-us/windows-server/virtualization/hyper-v/failover-cluster-network-recommendations (cluster SecurityLevel values, SMB and live-migration encryption defaults; fetched 2026-12-05)
- https://learn.microsoft.com/en-us/previous-versions/windows/desktop/mscs/clusters-securitylevel (SecurityLevel default Signing; fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (ML-KEM groups disabled by default; fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (ML-KEM/ML-DSA in CNG and .NET, Windows Server 2025; fetched 2026-12-05)
- https://learn.microsoft.com/en-us/previous-versions/windows/it-pro/windows-server-2012-R2-and-2012/dn383585(v=ws.11) (BitLocker on CSV/SAN; located via search 2026-12-05, not fetched)
- https://techcommunity.microsoft.com/blog/failoverclustering/security-settings-for-failover-clustering/2544690 (cluster security settings blog; fetch returned no body 2026-12-05)
