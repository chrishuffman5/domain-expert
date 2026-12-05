# Orca Security Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: confirm with Orca's trust center documents and your contract. Orca is SaaS (CNAPP) that reads your cloud estate agentlessly.

## Storage encryption

- **Orca's own at-rest encryption of collected data:** not stated in the public pages read. The trust center lists "Disk Encryption", "Data Backups" and "Data Erasure" controls without public detail; request them under NDA.
- **What Orca keeps:** configuration metadata (sensitive values removed before encryption and transfer), findings, and masked sensitive-data samples. Keys and passwords found on disk "are never shared outside of the Orca scanner" (SideScanning brief, 2024-11).
- **Snapshots:** SideScanning snapshots stay in your account ("can only be accessed from your account") and are tagged for deletion when the scan completes. Encrypted volumes require Orca access to the KMS keys that protect them; how that grant works per cloud is not stated in the pages read.
- **Deployment model:** default SaaS mode, or in-account (Orca Pod) mode where scanning runs in your own account.

## Transport encryption

- Not stated in the pages read: TLS versions for the Orca console/API, scanner-to-Orca transfer, and integrations (Jira, Slack, SIEM).
- Cloud APIs Orca calls (AWS, Azure, GCP, OCI, Alibaba) use those providers' TLS endpoints; see the cloud skills for their PQ status.

## Post-quantum status

- Orca ships a PQC compliance framework (blog 2026-07-10) that inventories RSA/ECC use across your estate; see SKILL.md PQC section.
- No statement on PQ key exchange for Orca's own console, API or scanner channels as of 2026-12-05.

## Actions

1. Request Orca's trust-center documents on disk encryption, backups and data erasure before onboarding regulated accounts.
2. Use in-account (Orca Pod) mode where policy forbids scanning in a vendor account.
3. Review the KMS key grants Orca's role receives for encrypted volumes; scope them to the scanner role and audit them.
4. Turn on the PQC framework and track its findings alongside your TLS policy and KMS inventory.

## Verification gaps

- At-rest algorithm, key custody, CMK options, TLS versions and data residency for the Orca platform: not stated in public pages as of 2026-12-05.
- Encrypted-volume (KMS) handling per cloud: not stated in pages read.

## Sources

- https://orca.security/wp-content/uploads/2024/11/Orca-SideScanning-Technical-Brief-Digital.pdf (fetched 2026-12-05)
- https://trustcenter.orca.security/ (fetched 2026-12-05)
- https://orca.security/wp-content/uploads/2021/11/orca-security-platform-overview.pdf (fetched 2026-12-05; no encryption detail)
