# Cloud VM (EC2, Azure VMs, Compute Engine) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify per account/subscription/project. Provider-wide KMS, endpoint and load balancer PQC detail lives in the `aws`, `azure`, `gcp` skills (cloud-platforms plugin); guest OS crypto in the `os` plugin.

## Storage encryption

- **Azure Managed Disks**: server-side encryption (SSE) is **always on** for OS and data disks; platform-managed keys by default, customer-managed keys via a Disk Encryption Set (Key Vault Premium or Managed HSM). SSE does **not** cover temp disks or disk caches.
  - **Encryption at host** encrypts temp disks and caches and the flow to storage; Microsoft recommends it for new VMs, or Confidential VM OS-disk encryption (keys bound to the VM's TPM) for confidential workloads.
  - **Azure Disk Encryption (BitLocker/DM-Crypt)** retires **2028-09-15**; after that, ADE disks fail to unlock on reboot. Microsoft states ADE has no planned PQC support. Migrate to encryption at host.
- **AWS EBS**: AES-256 volume encryption with KMS keys; per-Region "encryption by default" is an account setting. Default state not re-fetched this round [UNVERIFIED]; see the `aws` skill.
- **GCE Persistent Disk / Hyperdisk**: encrypted at rest by default with Google-managed keys; CMEK/CSEK optional. Not re-fetched this round [UNVERIFIED]; see the `gcp` skill.

## Transport encryption

- **Provider APIs** (`aws ec2`, `az vm`, `gcloud compute`): TLS to provider endpoints; PQ status per provider is in the `aws`/`azure`/`gcp` skills (S3 endpoints hybrid ML-KEM since 2025-11; GCP load balancers hybrid ML-KEM by default since 2026-10; Azure VM endpoints not documented).
- **Remote access**: SSM Session Manager, `az ssh`/Bastion, IAP TCP tunnelling wrap sessions in TLS; guest SSH/RDP then adds its own encryption. Guest SSH key exchange follows the image's OpenSSH (OpenSSH 10 defaults to `mlkem768x25519-sha256`).
- **Host-to-storage and inter-VM traffic** inside each provider: provider-level encryption claims were not re-fetched this round; see the provider skills.
- **Instance metadata** (169.254.169.254 / metadata.google.internal) is plain HTTP on the link-local path; never put secrets in user data.

## Post-quantum status

- Disk encryption is AES-256 (not Shor-exposed); exposure is RSA-wrapped CMKs and classical TLS on paths you control.
- Guest images decide SSH/TLS PQ: Debian 13, Ubuntu 26.04, RHEL 10.1+ negotiate ML-KEM by default; Amazon Linux status [UNVERIFIED].
- AWS Site-to-Site VPN offers opt-in hybrid ML-KEM IKEv2 (since 2026-11-19); GCP HA VPN is classical only.

## Actions

1. Azure: enable encryption at host on new VMs and plan ADE migration before 2028-09-15.
2. AWS: turn on EBS encryption by default in every Region you use; GCP: decide Google-managed vs CMEK per project.
3. Use symmetric KMS/Key Vault keys for CMK wrapping where offered; inventory RSA-wrapped keys.
4. Build images on PQ-default distributions and prefer SSM/Bastion/IAP over public SSH; never pin classical-only `KexAlgorithms`.

## Verification gaps

- EBS encryption-by-default state, GCE default encryption wording, provider host-to-storage transport encryption: not re-fetched as of 2026-12-05.
- Azure SSE algorithm (AES-256) not stated on the overview page read.

## Sources

- https://learn.microsoft.com/en-us/azure/virtual-machines/disk-encryption-overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/virtual-machines/disk-encryption (located via search 2026-12-05, not fetched)
- https://docs.aws.amazon.com/vpn/latest/s2svpn/data-protection.html (verified in an earlier round, not re-fetched)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified in an earlier round, not re-fetched)
