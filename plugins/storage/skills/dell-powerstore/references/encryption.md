# Dell PowerStore Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running PowerStoreOS release.

## Storage encryption

- **D@RE uses self-encrypting drives (SEDs)**: FIPS 140-2 validated SEDs for NVMe SSD, NVMe SCM and SAS SSD; FIPS 140-3 Level 2 SEDs on Gen 3 hardware. Encryption happens inside each drive. FIPS 140-2 compliance from PowerStoreOS 2.1 (PowerStore 500) and 3.0 (other new models).
- Dell's cybersecurity paper does not name the cipher (AES-256 is the skill's existing claim, [UNVERIFIED]) or state the default; `best-practices.md` says D@RE is on by default [UNVERIFIED in the paper fetched].
- **Key hierarchy:** SED authentication keys are encrypted and kept in an internal **lockbox**; a KEK protects the SED PINs. Download the keystore archive to a secure external location after changes.
- **External key manager: KMIP** from PowerStoreOS 3.0. If the KMS cannot supply the KEK, the appliance **cannot power on**: treat KMS availability as boot-critical.
- PowerStoreOS 5.0 adds manual rotation of internal security keys (PowerStore Manager or REST).
- KEK wrap algorithm and KMIP certificate key types are not documented in the paper fetched.

## Transport encryption

- **Management (PowerStore Manager, REST, PSTCLI):** TLS 1.2 default, TLS 1.1 disabled by default. **PowerStoreOS 4.2+ supports TLS 1.2 and 1.3, with 1.3 as the default.**
- **SSH:** optional per appliance; enabled on unconfigured appliances, disabled on new cluster create/join.
- **Replication:** certificate exchange and mutual TLS protect replication REST control requests. No in-flight encryption of replicated IP data is described; encrypt the inter-site path (IPsec/MACsec).
- **Fibre Channel (PowerStoreOS 5.1):** always-on data-in-flight encryption (AES-256, PQ-negotiated keys) on Gen 3 32/64 Gb FC cards with EDIF-capable HBAs at both ends; covers host and replication links.
- **iSCSI:** CHAP (authentication only, disabled by default). IPsec/TLS protect inter-appliance cluster traffic, not host or replication data.
- **NFS:** Kerberos with AES128/AES256; privacy (krb5p) is a mount option. NFSv3 to v4.1. SMB 3 encryption is not described in the paper.

## Post-quantum status

- PowerStoreOS 5.0: PQC-signed firmware (Gen 3 only). 5.1: PQ-keyed FC in-flight encryption (algorithm not named).
- No PQC statement for management TLS, SSH, KMIP, SupportAssist or IP replication. TLS 1.3 (4.2+) is the prerequisite for hybrid ML-KEM, but no hybrid group is documented.
- D@RE (SED, symmetric) is not Shor-exposed. Details: `pqc-security.md`.

## Actions

1. Run PowerStoreOS 4.2+ and keep TLS 1.3 as the management default.
2. Use FC with EDIF HBAs on 5.1 for host and replication links; tunnel IP replication through IPsec/MACsec.
3. Use external KMIP for keys, with a highly available KMS (boot depends on it); back up the keystore after each change.
4. Disable SSH after initial configuration; require NFS krb5p for sensitive exports.
5. Rotate internal security keys on 5.0+ on a schedule.

## Verification gaps

- D@RE cipher, default enablement and KEK wrap algorithm not stated in the Cybersecurity paper (2026-12-05).
- SMB 3 encryption and IP replication data encryption not described.

## Sources

- https://www.dell.com/en-us/infohub/articles/dell-powerstore-cybersecurity-3 (fetched 2026-12-05)
- https://www.dell.com/en-us/blog/powerstore-advances-pqc-readiness-with-end-to-end-encryption/ (fetched 2026-12-05 by the PQC pass)
- https://www.dell.com/en-us/infohub/articles/what-s-new-in-powerstoreos-5-0 (fetched 2026-12-05 by the PQC pass)
