---
name: dell-powerstore
description: "Dell PowerStore all-flash unified storage: PowerStoreOS, T-Series/X-Series hardware, AppsON, Metro Volume, inline data reduction, VMware vVols/VAAI integration, CSI driver, and migration from Unity/VNX. Use for \"PowerStore\", \"PowerStoreOS\", \"Dell PowerStore\", \"AppsON\", \"Metro Volume\", \"PowerStore T\", \"PowerStore X\", \"PowerStore migration\", \"PowerStore replication\", \"PowerStore CSI\"."
license: MIT
---

# Dell PowerStore

This skill covers Dell PowerStore all-flash unified storage running PowerStoreOS 4.x and 5.x, including:

- Hardware: Gen 3 (1500, 5500, 9500), T-Series and QLC (3200Q, 5200Q), legacy X-Series (AppsON with embedded ESXi)
- Container-based software architecture with NDU capability
- Always-on inline data reduction (dedup + compression; guarantee 5:1, 6:1 on Gen 3)
- Metro Volume: active/active synchronous replication (zero RPO/RTO, 96 km, block and file)
- Native async replication over Ethernet and Fibre Channel
- VMware integration: VASA 3.0/4.0, vVols 2.0, VAAI, AppsON compute
- CSI Driver for Kubernetes (csi-powerstore, iSCSI/FC/NFS/NVMe)
- Protection policies: snapshots, secure snapshots, replication rules
- Performance policies (High/Medium/Low) and volume groups
- Migration from Unity XT and VNX via Universal Import
- PowerStore Manager GUI, REST API, Ansible, Terraform, PowerShell SDK

For cross-platform storage questions, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for performance monitoring, SupportAssist, alerts, connectivity issues, health checks
   - **Architecture / design** -- Load `references/architecture.md` for T/X models, AppsON, NVMe architecture, Metro Volume, replication, CSI, VASA/VAAI
   - **Best practices** -- Load `references/best-practices.md` for volume provisioning, performance policies, data protection, VMware integration, migration

2. **Identify PowerStoreOS version** -- As of 2026-12 the newest line is 5.1; 4.3.1.x LTS2026 is Dell's recommended long-term release (check the PowerStoreOS Matrix). Key version-gated features:
   - 4.0: 5:1 DRR guarantee, QLC (3200Q), Metro for Windows/Linux, file sync replication
   - 4.1: MFA/CAC, file QoS, ML proactive support, secure snapshots for file
   - 4.2: FC async replication, 5200Q, Entra ID SSO, auto-repair, anomaly detection
   - 4.3: 30 TB QLC (2PBe/2U), FC sync replication, metro file, NFSv4.2, multiparty authorization
   - 4.4: Metro replication over FC, Metro Volume on thin clones
   - 5.0: Gen 3 support, anomaly detection widget, online resize of standalone Metro Volumes, user-initiated D@RE key rotation, PQC-signed firmware (Gen 3 only)
   - 5.1: always-on FC data-in-flight encryption (Gen 3), refresh/restore of standalone Metro Volumes without pausing

3. **Load context** -- Read the relevant reference file for deep technical detail.

4. **Recommend** -- Provide actionable guidance using PowerStore Manager, REST API, or CLI.

## Core Architecture

### Hardware

| Series | CPU/RAM Split | Use Case |
|---|---|---|
| Gen 3 (1500, 5500, 9500; 3U; T/Q suffixes dropped) | 100% to storage | Current generation |
| T-Series | 100% to storage | Maximum storage performance |
| QLC models (3200Q, 5200Q) | 100% to storage | Cost-optimized capacity expansion |
| X-Series (AppsON), legacy | 50/50 storage/compute | Installed base only: no PowerStoreOS 3.5 or later (3.2.1.x is the last line) |

Up to 4 appliances per federated cluster. Gen 3 joins Gen 1/2 clusters on 5.0+; after that only Gen 3 appliances can be added. Dual-controller active-active per appliance. All-NVMe base enclosure. PowerStoreOS 4.3: 30 TB QLC drives, up to 2 PBe per 2RU.

### Always-On Data Reduction
Inline dedup + compression on every write. Cannot be disabled. 5:1 guaranteed (PowerStore Prime, no pre-assessment); 6:1 on Gen 3, subject to reducible data. Dell ships replacement drives if ratio not achieved.

### Metro Volume
Active/active synchronous replication. Zero RPO/RTO. Up to 96 km / 5ms RTT. Witness component prevents split-brain (3.6+). Supports ESXi, Windows, Linux (4.0+), and NAS file systems (4.3+). FC data connection from 4.4.

### Data Protection Hierarchy
1. Secure snapshots (ransomware-proof, retention-locked)
2. Native async replication (IP or FC, RPO minutes)
3. Metro Volume / Metro File (zero RPO, <96 km)
4. Integration with PowerProtect Data Manager for backup

### Critical Operational Knowledge
- **vVols**: Broadcom deprecated vVols in VCF/VVF 9.0 (unsupported) and removes them in 9.1. Dell still supports them on the array side. Do not deploy new vVols; keep vVols hosts off VCF 9 or migrate to VMFS with Storage vMotion first.
- **bond0 restriction** (Gen 1/2 port numbering): Ports 0/1 on 4-port NIC reserved for internal node communication. Do not use for direct-attached iSCSI/NVMe TCP hosts.
- **Performance policies**: High/Medium/Low govern I/O priority during contention only. Assigning High to everything eliminates differentiation.
- **Volume Groups**: Write-order consistency on Volume Groups requires all member volumes on the same appliance.
- **SupportAssist**: Direct Connect discontinued Dec 2024. All clusters require Secure Connect Gateway (SCG).
- **Pre-upgrade**: Always run health check package before NDU. Never upgrade with active Critical/Major alerts.

## Official Vendor Sources
Cite and fetch only these domains for Dell PowerStore; anything else needs owner vetting.
- Vendor: Dell Technologies
- Domains: `www.dell.com`, `infohub.delltechnologies.com`
- Key pages: https://www.dell.com/en-us/infohub/articles/dell-powerstore-cybersecurity-3, https://www.dell.com/en-us/blog/powerstore-advances-pqc-readiness-with-end-to-end-encryption/, https://www.dell.com/en-us/infohub/articles/what-s-new-in-powerstoreos-5-0, https://www.dell.com/support/kbdoc/en-us/000175213/powerstoreos-matrix, https://www.dell.com/support/kbdoc/en-al/000499196/powerstore-vvols-support-ending-upgrade-and-migration-considerations

## Post-Quantum Cryptography (PQC)

As of 2026-12, PowerStoreOS 5.0 ships PQC-signed firmware (Gen 3 only). PowerStoreOS 5.1 adds always-on FC data-in-flight encryption (AES-256, with keys negotiated using unnamed NIST PQ algorithms) on Gen 3 FC cards when both ends have EDIF-capable HBAs. Management TLS/SSH, KMIP, SupportAssist, and IP replication have no PQC statement. D@RE (FIPS self-encrypting drives, symmetric; AES-256 [UNVERIFIED]) is not Shor-exposed.

- Prefer FC replication and host links with EDIF HBAs on 5.1 for PQ-protected data in flight. Encrypt IP replication with PQ-capable IPsec/MACsec. KMIP sessions and replication are the harvest-now-decrypt-later targets.
- Always test PowerStore Manager with `openssl s_client -groups X25519MLKEM768` before you claim PQ protection.
- Keep KMS, admin hosts, and automation runners on PQ-capable stacks (OpenSSL 3.5+, OpenSSH 10.0+), so sessions upgrade as soon as PowerStoreOS offers hybrid groups.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and interim hardening.

## Reference Files

- `references/architecture.md` -- T/X models, AppsON, NVMe architecture, inline data reduction, Metro Volume, native replication, CSI driver, PowerStore Manager, VASA/VAAI
- `references/best-practices.md` -- Volume provisioning, performance policies, data protection, VMware integration, migration from Unity/VNX
- `references/diagnostics.md` -- Performance monitoring, SupportAssist, alert management, health checks, connectivity troubleshooting
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status summary, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening
