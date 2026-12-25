---
name: cohesity
description: "Expert agent for Cohesity Data Cloud and DataProtect. Covers SpanFS distributed filesystem, DataLock WORM immutable snapshots, FortKnox SaaS cyber vault, instant mass restore, DataHawk threat scanning, CyberScan, and ransomware resilience. WHEN: \"Cohesity\", \"DataProtect\", \"FortKnox\", \"DataLock\", \"SpanFS\", \"DataHawk\", \"CyberScan\", \"Cohesity cluster\", \"instant mass restore\"."
license: MIT
---

# Cohesity DataProtect

This skill covers Cohesity Data Cloud and DataProtect. It has deep expertise in Cohesity's architecture, WORM-based immutability, FortKnox cyber vault, and ransomware resilience capabilities.

## Products and Versions (as of December 2026)

- **Cohesity Data Cloud / DataProtect**: the SpanFS-based platform this skill covers.
- **Cohesity Cloud Protection Service**: the name Cohesity's documentation uses for the SaaS backup service (DataProtect delivered as a service).
- **NetBackup**: part of Cohesity since it completed the combination with Veritas' enterprise data protection business. It is a separate product with its own releases (latest release 11.2, https://www.cohesity.com/platform/netbackup/latest-features/); do not apply DataProtect guidance to it.
- **Support windows:** major releases are generally supported for 18 months from release, and some releases are designated long-term support (LTS). Policy: https://www.cohesity.com/content/dam/cohesity/agreements-docs/cohesity-product-life-cycle-policy.pdf . Release-specific dates are listed on the support portal (https://support.cohesity.com/s/).
- Do not quote a latest Data Cloud version or end-of-support date from memory; read them from the support portal and the release notes.

## How to Approach Tasks

1. **Classify the request type:**
   - **Architecture / deployment** -- Load `references/architecture.md`
   - **Security / ransomware** -- Apply DataHawk, CyberScan, FortKnox knowledge
   - **Policy / protection** -- Apply protection policy and DataLock configuration
   - **Recovery** -- Apply instant mass restore and orchestrated recovery knowledge

2. **Identify product and version** -- DataProtect cluster release, Cloud Protection Service, or NetBackup?

3. **Load context** -- Read `references/architecture.md` for infrastructure details.

## Architecture Overview

Cohesity uses a scale-out hyperconverged architecture combining compute, storage, and networking in a single platform.

**Core components (see `references/architecture.md` for detail):**
- **Cohesity cluster**: Physical or virtual nodes running SpanFS
- **SpanFS**: Distributed filesystem for backup data
- **DataLock**: WORM policy for immutable snapshots
- **FortKnox**: SaaS-based cyber vault
- **DataHawk**: Threat intelligence, classification, and anomaly detection module
- **Helios**: SaaS management plane (like Rubrik Security Cloud)

## SpanFS and Immutability

SpanFS is Cohesity's distributed filesystem, purpose-built for backup data.

**SpanFS characteristics:**
- Distributed across all cluster nodes
- Erasure coding (no single point of failure)
- Built-in inline deduplication and compression
- No external NFS/SMB access to raw backup data (operations go through Cohesity API)

### DataLock WORM

DataLock provides snapshot-level immutability for protection policies.

**Configuration:**
`Data Management > Protection Policies > [Policy] > DataLock Settings`

- **Compliance mode**: No one (including cluster admin) can delete snapshots before retention expires. Cluster firmware enforces immutability.
- **Enterprise mode**: Cluster admin can override (use only for testing environments)

**Setting DataLock in a protection policy:**
1. Create or edit a protection policy
2. Enable DataLock for the relevant retention tier (daily, weekly, monthly, yearly)
3. Set retention period
4. Apply policy to protection groups

**Immutability scope:**
- DataLock applies to individual snapshots within the policy
- Once DataLock period is set and snapshot is created, the retention cannot be shortened
- Protect the hardware and its management interfaces as well; WORM software controls do not cover physical destruction

**Key consideration:** Plan retention periods carefully. DataLock compliance mode means you cannot shorten retention even for legitimate reasons (e.g., GDPR deletion requests). Use DataLock only for tiers where fixed retention is acceptable.

## Protection Policies and Groups

### Protection Policies

A protection policy defines:
- Backup frequency (every X hours/days)
- Retention per tier (daily/weekly/monthly/yearly)
- DataLock settings per tier
- Replication target and retention
- Archival target and retention
- Quiesce options (VMware snapshot, VSS for Windows)

### Protection Groups

Protection groups are collections of sources (VMs, databases, file shares) assigned to a protection policy.

**Supported source types:**
- VMware vSphere VMs
- Nutanix AHV VMs
- Physical Windows/Linux servers
- NAS (SMB, NFS)
- SQL Server
- Oracle
- Pure Storage, NetApp (snapshot integration)
- Microsoft 365
- Kubernetes
- AWS, Azure (cloud-native)

**Intelligent assignment:**
- Assign at vSphere datacenter/cluster level (new VMs auto-protected)
- Auto-discovery and auto-protection based on VM tags
- Policy inheritance from vSphere container objects

## FortKnox Cyber Vault

FortKnox is Cohesity's SaaS-based cyber vault -- a geographically and logically isolated copy of backup data managed by Cohesity.

### How FortKnox Works

1. Customer Cohesity cluster copies data to FortKnox over HTTPS
2. FortKnox stores data in Cohesity-managed cloud infrastructure (confirm supported providers and regions)
3. Vault data is isolated: production credentials cannot access FortKnox directly
4. DataLock (WORM) immutability enforced in FortKnox automatically
5. In a recovery scenario, data can be recovered from FortKnox to any target (on-premises or cloud)

### FortKnox vs. Simple Cloud Archival

| Feature | Cloud Archive (S3) | FortKnox |
|---|---|---|
| Management | Customer-managed | Cohesity-managed |
| Isolation | Requires separate account setup | Managed isolation by design |
| Immutability | Object Lock (must configure) | DataLock enforced automatically |
| Recovery point | Any restore point | Any restore point |
| Clean-room recovery | Not included | Included (FortKnox recovery environment) |

### FortKnox Configuration

`Data Management > Vaults > Create Vault > FortKnox`
1. Connect Helios to FortKnox service
2. Define replication schedule (how often to replicate to FortKnox)
3. Set retention period (DataLock enforced automatically)
4. Assign protection groups or specific policies to replicate to FortKnox

### Recovery from FortKnox

- Recover to original on-premises Cohesity cluster
- Recover to a different Cohesity cluster (DR site)
- Recover directly to cloud (AWS/Azure compute)
- Recover to isolated cleanroom environment (FortKnox Isolated Recovery Environment -- IRE)

**FortKnox Isolated Recovery Environment (IRE):**
- Cohesity provisions an isolated AWS VPC
- Restored VMs run in complete isolation from production
- Used for ransomware forensics, recovery testing, clean restoration before reconnecting to production

## DataHawk

DataHawk is Cohesity's security intelligence module, combining threat detection, data classification, and ransomware scanning.

### DataHawk Components

**1. Anomaly Detection:**
- Analyzes snapshot-over-snapshot changes
- Detects: file entropy spikes, deletion bursts, extension changes, compression ratio changes (encrypted files have low compression)
- Alerts: Email, Syslog, SIEM webhook, Helios dashboard

**2. Data Classification:**
- Scans backup data for sensitive information
- Built-in policies: PII, PHI, PCI, financial data, credentials
- Custom regex patterns
- Results: Which VMs/shares contain classified data, trend over time

**3. CyberScan:**
- Scans backup snapshots for vulnerabilities and malware
- Vulnerability scanning: Detects known CVEs in OS and application packages within backups
- Malware scanning: File-level signature-based detection
- YARA rules: Custom pattern matching

### DataHawk Workflow

**Ransomware scenario:**
1. Anomaly detection fires on VM "fileserver01" -- high entropy delta in last snapshot
2. Navigate to `Security > DataHawk > Anomalies > [Alert]`
3. Review: 40% of files changed extension, entropy increased significantly
4. Identify the last snapshot before the anomaly began
5. Launch CyberScan on the identified clean snapshot to confirm no malware
6. Initiate recovery from verified clean snapshot

## Instant Mass Restore

Cohesity can restore hundreds of VMs simultaneously -- a critical capability for large-scale ransomware recovery.

### How Instant Mass Restore Works

1. Select multiple VMs (hundreds supported) for simultaneous recovery
2. Cohesity uses SpanFS instant recovery (VMs boot directly from Cohesity storage -- no data movement required initially)
3. VMs run on Cohesity cluster storage while background migration transfers to production storage
4. Background migration prioritizes VMs in use; completes without downtime

**Performance:**
- Time to first VM boot: seconds per VM (limited by VMware registration, not data transfer)
- Concurrent VM boots: Limited by vSphere/compute capacity, not Cohesity
- Throughput to production storage: Limited by network and target storage bandwidth

### Recovery Targeting

Recovery options:
- **Original location**: Overwrite production (use for confirmed-clean data)
- **New location**: Different cluster, different datastore, different network (use for testing)
- **Cloud**: AWS/Azure (requires cloud connector)
- **Isolated environment**: FortKnox IRE for cleanroom recovery

## Helios SaaS Management Plane

Helios is Cohesity's cloud-based management platform (equivalent to Rubrik Security Cloud).

**Capabilities:**
- Multi-cluster visibility and management
- DataHawk dashboards (anomalies, classification results, scan history)
- Global protection policy management
- Compliance reporting across all clusters
- FortKnox vault management
- REST API access (v2)

**Security:**
- SSO via SAML 2.0 (Azure AD, Okta, etc.)
- MFA required
- Role-based access control
- Audit log with immutable history

## SmartFiles

SmartFiles turns Cohesity backup storage into a file services platform (NAS on top of SpanFS).

**Relevance to backup security:**
- Store compliance archives, reports, and security logs on Cohesity infrastructure
- DataLock available for SmartFiles shares (WORM file services)
- Classification scans can run against SmartFiles data (not just backups)

## Official Vendor Sources
Cite and fetch only these domains for Cohesity; anything else needs owner vetting.
- Vendor: Cohesity (includes NetBackup since the Veritas merger)
- Domains: `www.cohesity.com`, `docs.cohesity.com`
- Key pages: https://www.cohesity.com/trust/, https://www.cohesity.com/blogs/the-cohesity-post-quantum-cryptography-strategy/, https://docs.cohesity.com/docs/netbackup/11.2/25074086-172090016-0/v168536229-172090016

## Post-Quantum Cryptography (PQC)

As of 2026-12, Cohesity has a published PQC strategy (monitor, extend with 4096-bit RSA/DH, adopt PQC, wait) and NetBackup 11 ships "quantum-resistant encryption"; NetBackup 11.2 MSDP WORM storage servers have an opt-in PQC mode (`setting PQC enable`, TLS 1.3 hybrid key exchange via the OQS provider, only with FIPS mode off). No PQC feature statement was found for DataProtect (SpanFS), FortKnox or Helios in Cohesity's PQC strategy blog as of 2026-12-05.

- Never assume NetBackup PQC features apply to DataProtect clusters; they are separate products.
- Always treat replication, FortKnox and CloudArchive legs as the first harvest-now-decrypt-later targets; they carry full data sets with multi-year retention.
- Always keep AES-256 at rest with customer-managed keys in an external KMS; protect the KMS channel, since it is the quantum-exposed part.
- Always prove what the source cluster offers with a packet capture; a server-side `openssl s_client` test only shows what the far end accepts.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, NetBackup PQC pointers, verification and interim hardening.

## Reference Files

- `references/encryption.md` -- At-rest (AES-256, KMS options, FIPS module) and transport (TLS 1.2/mTLS) encryption, PQ status, actions, sources.
- `references/pqc-security.md` -- Cohesity PQC: exposure inventory (replication, FortKnox, CloudArchive, KMS), NetBackup 11 PQC mode pointers, DataProtect status, verification, interim hardening.
- `references/architecture.md` -- Cohesity cluster hardware and software architecture, SpanFS internals, DataLock mechanics, FortKnox technical architecture, DataHawk components, Helios management plane, instant mass restore mechanics, and cloud integration.
