# Cohesity Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running DataProtect / NetBackup version.

## Storage encryption

- Cohesity's trust page: data "is encrypted at rest using AES-256 encryption", with "All encryption keys ... stored in an external key management system (KMS)" for Cohesity-managed services (Helios and DataProtect delivered as a service).
- Managed-service customers choose Cohesity's managed KMS or their own keys in AWS KMS (trust page; DataProtect-as-a-service "Select Regions and Encryption Key Management System" page located via search, not fetched). Treat the choice as set at onboarding.
- Cryptographic module: FIPS 140-2 Level 1 validated (trust page links NIST CMVP certificate 4656).
- FortKnox: the source cluster compresses and encrypts before sending (`architecture.md`); FortKnox at-rest specifics are not on the trust page.
- On-prem DataProtect (SpanFS): AES-256 with Cohesity-managed keys or an external KMS (per `architecture.md` and `pqc-security.md`); the default state, cipher mode and KMIP details were not confirmed this round (security white paper failed to load).
- NetBackup (Cohesity since the Veritas merger) has its own KMS and MSDP encryption; see NetBackup docs, not this skill.

## Transport encryption

- "Cohesity utilizes the TLS 1.2 and mTLS protocols for transport layer security with only FIPS-approved cipher suites with Perfect Forward Secrecy (PFS) protection" (trust page). TLS 1.3 is not mentioned there.
- Channels: UI/REST API, cluster-to-Helios, replication, CloudArchive/CloudTier to object storage, agents, SmartFiles (SMB3, NFS/Kerberos, S3). See `pqc-security.md` section 1 for the inventory.
- NetBackup 11.2 MSDP WORM servers: optional TLS 1.3 hybrid PQC mode (FIPS mode must be off).

## Post-quantum status

- Cohesity's PQC strategy (Dec 2024 blog): monitor, extend (4096-bit RSA/DH), adopt PQC in FIPS 140-3 libraries, target full PQC by 2030. No DataProtect/FortKnox/Helios PQC feature found.
- NetBackup 11.2 MSDP has an opt-in PQC mode via the OQS provider (not FIPS). Details and verification: `references/pqc-security.md`.

## Actions

1. Hold keys in an external KMS (customer AWS KMS for SaaS; external KMS for on-prem) rather than the built-in key store.
2. Ask Cohesity whether your DataProtect release negotiates TLS 1.3 and which groups; the trust page documents only TLS 1.2.
3. Carry replication and FortKnox legs over private links or a PQ-capable IPsec tunnel until DataProtect offers ML-KEM.
4. For NetBackup estates, document the FIPS-versus-PQC-mode trade-off before enabling `setting PQC enable`.

## Verification gaps

- On-prem DataProtect: encryption default on/off, cipher mode, KMIP vendor list and key rotation; TLS 1.3 support; FortKnox at-rest key custody: not stated on the pages read (2026-12-05).

## Sources

- https://www.cohesity.com/trust/ (fetched 2026-12-05)
- https://docs.cohesity.com/baas/data-protect/select-region-kms-mode.htm (located via search 2026-12-05, not fetched)
- https://docs.cohesity.com/HomePage/PDFs/Cohesity-White-Paper-Security-DataPlatform.pdf (linked from the trust page; fetch failed 2026-12-05)
- https://www.cohesity.com/blogs/the-cohesity-post-quantum-cryptography-strategy/ (fetched 2026-12-05)
- https://docs.cohesity.com/docs/netbackup/11.2/25074086-172090016-0/v168536229-172090016 (fetched 2026-12-05)
