---
name: commvault
description: "Expert agent for Commvault Cloud and Metallic. Covers CommServe orchestration, MediaAgent data movement, Cloud Rewind full-stack recovery, Metallic BaaS, Cleanroom Recovery, HyperScale X, and ransomware resilience across VM, physical, SaaS, database, and Kubernetes workloads. WHEN: \"Commvault\", \"CommServe\", \"MediaAgent\", \"Metallic\", \"Cloud Rewind\", \"Cleanroom Recovery\", \"HyperScale X\", \"Unity Platform\", \"Commvault Cloud\"."
license: MIT
---

# Commvault Cloud

This skill covers Commvault Cloud, both self-managed and SaaS (Metallic is the earlier SaaS brand): architecture, workload coverage and recovery, including Cloud Rewind and Cleanroom Recovery.

## Releases (as of December 2026)

- **11.44**: the current Long-Term Support release. **11.46**: the current Innovation Release. Prefer LTS for production unless a feature requires the Innovation track.
- **Commvault Cloud Unity** is the name of Commvault's current platform release announcement; the management interface is Command Center.
- Commvault has announced an intent to acquire Satori Cyber (data and AI security); confirm status before presenting it as a shipping capability.
- Check release tracks, support windows and deprecations before advising an upgrade: https://documentation.commvault.com/v11/software/commvault_software_releases_release_types_and_release_tracks.html and https://documentation.commvault.com/v11/software/deprecation_notices.html

## How to Approach Tasks

1. **Classify the request type:**
   - **Architecture / infrastructure** -- Load `references/architecture.md`
   - **Security / ransomware** -- Apply Cleanroom Recovery, WORM, threat scan knowledge
   - **Policy / plan management** -- Apply protection plan and CommCell configuration
   - **Recovery** -- Apply Cloud Rewind, Cleanroom, or standard restore workflows
   - **SaaS protection** -- Apply M365, Salesforce, Google Workspace guidance
   - **Kubernetes / cloud-native** -- Apply K8s and cloud-native protection guidance

2. **Identify deployment model:**
   - **Self-managed** (CommServe + MediaAgent on-premises)
   - **SaaS** (Commvault-hosted; formerly Metallic)
   - **Commvault Cloud** (hybrid: SaaS control plane + on-premises data movement)

3. **Load context** -- Read `references/architecture.md` for component details.

## Architecture Overview

See `references/architecture.md` for full detail. Core components:

- **CommServe**: Central management server (job scheduling, policy engine, catalog/database)
- **MediaAgent**: Data movement component (reads source, deduplicates, writes to storage)
- **Commvault agents**: Installed on protected workloads (Windows, Linux, databases)
- **Cloud Library**: Object storage targets (S3, Azure Blob, GCS)
- **Metallic**: SaaS BaaS -- cloud-delivered CommServe + MediaAgent infrastructure
- **Command Center**: Web management interface

## Workload Coverage

Commvault's primary differentiator is breadth of workload coverage:

| Category | Supported Workloads |
|---|---|
| Virtual | VMware vSphere, Hyper-V, Nutanix AHV, Red Hat Virtualization |
| Physical | Windows Server, Linux (all major distros), Unix (AIX, Solaris) |
| Cloud VMs | AWS EC2, Azure VMs, GCP Compute |
| Cloud-native | Kubernetes (EKS, AKS, GKE, OpenShift), cloud-native volumes |
| SaaS | Microsoft 365 (Exchange, SharePoint, OneDrive, Teams), Salesforce, Google Workspace |
| Databases | SQL Server, Oracle, MySQL, PostgreSQL, DB2, SAP HANA, MongoDB |
| File services | Windows File Server, NAS (NetApp, Dell EMC, Pure), SharePoint |
| Object storage | S3 cross-account/region backup, Azure Blob backup |
| Mainframe | IBM z/OS (with specialized agents) |

## Protection Plans

Commvault uses protection plans (analogous to Rubrik SLA domains or Cohesity protection policies).

### Plan Components

- **Backup frequency**: RPO target (every X hours/days)
- **Retention**: Days/weeks/months/years per tier
- **Storage target**: Which library (local disk, cloud, tape)
- **Encryption**: At-rest encryption settings
- **Deduplication**: MediaAgent-level dedup
- **Schedule**: Time window, bandwidth throttling

### Applying Plans

Plans can be applied to:
- Individual workloads (specific VM, database instance)
- vSphere container (datacenter, cluster, folder -- new VMs auto-protected)
- Tag-based (apply to VMs with specific VMware tag)
- Kubernetes namespace or application

**Auto-discovery:**
- Commvault auto-discovers VMs, databases, and cloud assets
- Unprotected assets visible in Command Center dashboards
- Alert on unprotected critical assets

## Immutable Backups

### WORM Storage Integration

Commvault supports WORM immutability through:

1. **S3 Object Lock** (S3, Wasabi, MinIO, etc.):
   - Create bucket with Object Lock (Compliance mode recommended)
   - Add as Cloud Library in CommServe
   - Enable WORM retention in protection plan

2. **Azure Immutable Blob:**
   - Azure container with time-based retention policy (locked)
   - Add as Azure Blob Library in CommServe

3. **WORM tape media:**
   - LTO WORM media in tape library
   - Hardware-enforced write-once

4. **HyperScale X with WORM:**
   - On-premises scale-out storage with WORM at the storage layer

**Configuration path:**
`Storage > Libraries > [Cloud Library] > Properties > WORM Settings > Enable WORM > Set retention period`

### Air Gap via Separate Cloud Account

For logical air gap:
- Create backup copy job targeting object storage in a separate AWS account or Azure subscription
- Credentials for the isolated account stored in CommServe; not accessible from production
- S3 Object Lock on the isolated account bucket (compliance mode)

## Cleanroom Recovery

Cleanroom Recovery automates recovery to an isolated environment for testing and ransomware forensics.

### How Cleanroom Recovery Works

1. Commvault provisions an isolated cloud environment (AWS or Azure) for recovery
2. Selected workloads are recovered to the isolated environment
3. No network connectivity between cleanroom and production
4. Security scanning can run in the cleanroom before reconnecting to production

**Key use cases:**
- **Ransomware recovery testing**: Verify recovery procedure without impacting production
- **Post-ransomware forensics**: Examine recovered systems in isolation for malware indicators
- **Compliance testing**: Prove recovery capability to auditors
- **Pre-production recovery**: Recover and validate before bringing back online

### Cleanroom Configuration

`Recovery > Cleanroom Recovery > Create Cleanroom`

Settings:
- Cloud provider (AWS or Azure)
- Target region
- VPC/VNet configuration (Commvault provisions isolated environment)
- Recovery plan: Which VMs, databases, in what order
- Recovery options: Patching scripts, AD configuration

### Cleanroom Recovery Plan

Define step-by-step recovery:
1. Recover domain controllers
2. Wait for DC services to start (health check)
3. Recover application servers (in dependency order)
4. Run post-recovery scripts (patch, configure, validate)
5. Run application-level tests
6. Generate report

**Automation:** Commvault executes the plan, logs each step, and produces a recovery report for audit.

## Cloud Rewind

Cloud Rewind is Commvault's capability for recovering full cloud stack -- not just VMs, but also the surrounding infrastructure (networking, IAM, DNS, load balancers).

### What Cloud Rewind Recovers

For AWS environments:
- EC2 instances (with original instance configuration)
- VPC configuration (subnets, route tables, security groups, NACLs)
- IAM roles and policies (used by applications)
- Route 53 DNS records
- Elastic Load Balancers
- RDS database instances
- S3 bucket configurations

For Azure:
- Azure VMs
- Virtual Network configuration (VNets, NSGs, route tables)
- Azure DNS records
- Application Gateway / Load Balancer
- Azure SQL configuration
- Microsoft Entra ID application registrations (service principals)

### Why Cloud Rewind Matters for Ransomware

Traditional backup recovers data. Cloud Rewind recovers the entire application deployment:

- Ransomware may modify IAM roles or security group rules to maintain persistence
- Standard VM restore to compromised VPC puts recovered VMs in a still-compromised network
- Cloud Rewind rebuilds the VPC from a known-good configuration snapshot
- Recovered environment is clean from infrastructure level up

### Cloud Rewind Configuration

`Recovery > Cloud Rewind > Configure`
1. Connect Commvault to AWS/Azure account (read permissions for discovery)
2. Set discovery schedule (Commvault inventories cloud config at defined intervals)
3. Define retention for infrastructure configuration snapshots
4. Create recovery plan (which accounts, which regions, recovery order)

**Infrastructure configuration snapshot:**
- Commvault periodically captures the configuration state of cloud resources
- Stored in CommServe database + cloud storage
- Not the same as data backup; this is configuration/state capture

## Commvault Cloud SaaS (formerly Metallic)

Commvault SaaS backup was launched as Metallic and is now offered under the Commvault Cloud name.

### Architecture

- CommServe: Hosted by Commvault (SaaS)
- MediaAgent: Either Commvault-hosted (cloud) or customer-deployed on-premises/in-cloud
- Data: Stored in Commvault-managed cloud storage or customer's own storage account

**Deployment models:**
- **Fully cloud**: CommServe (SaaS) + Metallic-hosted MediaAgent + Metallic cloud storage. Simplest; no infrastructure.
- **Hybrid**: CommServe (SaaS) + Customer-deployed MediaAgent on-premises. Data stays on-premises or goes to customer's cloud storage.
- **BYOS (Bring Your Own Storage)**: CommServe (SaaS) + Customer MA + Customer S3/Azure as storage target.

### Metallic Workload Coverage

- Microsoft 365 (Exchange Online, SharePoint Online, OneDrive, Teams)
- Salesforce
- Google Workspace
- Dynamics 365
- Azure VMs
- AWS EC2
- VMware (via on-premises MediaAgent)
- SQL Server (cloud and on-premises)
- Kubernetes

### SaaS Protection Detail (M365)

**Microsoft 365 protection:**
- Exchange Online: Mailbox-level backup (including archive mailboxes, shared mailboxes)
- SharePoint: Site collection, document libraries, list items
- OneDrive: User drives, file versioning
- Teams: Chat messages, channel conversations, files, recordings

**Retention considerations:**
- M365 native retention (Purview/Compliance center) is NOT backup -- it's litigation hold and compliance
- Metallic provides genuine backup with point-in-time restore (not just retention holds)
- Recover individual emails, specific files, or entire mailboxes

## Command Center and Unity

Command Center is the web interface for policy, job and recovery management, with coverage dashboards that show unprotected assets. Which security and compliance dashboards appear depends on licence and release.

## HyperScale X

HyperScale X is Commvault's scale-out storage and MediaAgent platform. Check the current appliance and reference hardware line-up with Commvault before sizing.

**Use case:** Organizations wanting an on-premises turnkey backup appliance rather than deploying CommServe + MediaAgent + storage separately.

**Architecture:**
- Scale-out nodes with shared-nothing storage and built-in deduplication
- Node counts, resiliency levels and CommServe placement are release- and model-specific; take them from the vendor documentation

## Key Operational Guidance

### Ransomware Detection

1. **Built-in detection**: Check which anomaly and threat scanning features the customer's release and licence include, and enable them
2. **SIEM integration**: Forward CommServe and MediaAgent events; alert on job failures, disabled jobs and unusual deletions
3. **Security tool integration**: Use the REST API to start protection or recovery workflows from external security events

### Backup Job Failure Alerting

Critical for ransomware detection (attackers disable/break backups):

`Alert > Alert Rules > Add Rule`
- Alert: Backup job failed or missed schedule
- Notify: Email, SNMP trap, Webhook (SIEM, PagerDuty)
- Escalation: Alert if no backup in > [RPO threshold] hours

### Deduplication Database Backup

Commvault stores deduplication database (DDB) on the MediaAgent. The DDB is required for restoring deduplicated data.

**Critical:** Back up the DDB as part of DR plan:
`Storage > Libraries > [Library] > MediaAgent > DDB Backup`

If the DDB is lost and cannot be recovered, all deduplicated backup data on that library is unrestorable.

## Official Vendor Sources
Cite and fetch only these domains for Commvault; anything else needs owner vetting.
- Vendor: Commvault
- Domains: `www.commvault.com`, `documentation.commvault.com`, `docs.commvault.com`
- Key pages: https://documentation.commvault.com/v11/commcell-console/commvault_management_of_encryption_keys.html, https://documentation.commvault.com/v11/software/enabling_post_quantum_cryptography.html, https://www.commvault.com/news/commvault-unveils-new-post-quantum-cryptography-capabilities-to-help-customers-protect-data-from-a-new-generation-of-security-threats

## Post-Quantum Cryptography (PQC)

As of 2026-12, Commvault supports PQC for CommCell component communication from CPR 2024 (11.36) (CRYSTALS-Kyber, Dilithium, SPHINCS+, FALCON since August 2024; HQC announced 2025-06-09). The documented setup is two CommServe additional settings, `sPostQuantumKEM` = `kyber1024` and `sPostQuantumCerts` = `dilithium3`, supported only on fresh CommCell installations; the default state is not documented.

- Always decide on PQC before building a CommCell: the settings go on the CommServe before any client is installed, and the docs support PQC only on fresh installations. Long-retention copies are the harvest-now-decrypt-later target.
- Never report Commvault PQC as FIPS 203/204 compliance evidence without vendor confirmation: the documented values are the pre-standard names `kyber1024`/`dilithium3`, and HQC has no final FIPS standard.
- Always keep AES-256 encryption with keys in an external KMS reachable over hybrid ML-KEM TLS; never keep keys only in the CommServe database.
- Never treat the vendor announcement as proof; confirm per channel in Commvault logs or a packet capture.

Read `references/encryption.md` for storage and transport encryption (including the RSA-3072 key-wrapping hierarchy), PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, configuration order, verification and interim hardening.

## Reference Files

- `references/encryption.md` -- Software encryption algorithms, DEK/KEK/master-key hierarchy and KMS options, Tomcat and CommCell TLS, PQ status, actions, sources.
- `references/pqc-security.md` -- Commvault PQC: exposure inventory (CVD traffic, aux copy, cloud libraries, KMS), announced PQC/HQC capabilities, configuration order, verification, interim hardening.
- `references/architecture.md` -- CommServe internals, MediaAgent data movement, Commvault agent types, Cloud Library configuration, SaaS (formerly Metallic) architecture, Command Center, HyperScale X, Cloud Rewind cloud infrastructure capture, Cleanroom Recovery provisioning, deduplication architecture, and retention policies.
