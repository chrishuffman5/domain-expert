# Rubrik Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your CDM release and RSC tenant. docs.rubrik.com encryption topics are login-gated; the public data sheet is the main fetched source.

## Storage encryption

- **CDM software encryption (e.g. r300 series):** the Atlas filesystem is protected with AES-256; key management is internal, and the nodes ship with a TPM.
- **Hardware encryption (r528 appliance):** self-encrypting drives, keys protected by a TPM and retrieved at boot; marketed as "FIPS 140-2 Level 2 certified". No FIPS 140-3 claim or certificate number on the data sheet.
- **External KMS:** this skill's SKILL.md states customer-managed keys via an external KMS (KMIP). Rubrik publishes a KMIP integration white paper (Entrust KeyControl; located via search, not fetched). Supported KMS list and rotation behavior: [UNVERIFIED], docs login-gated.
- **Rubrik Security Cloud (SaaS):** has "Data-at-rest encryption" and "Key management for data-at-rest encryption" topics, but their content is behind login; algorithm and BYOK options not read [UNVERIFIED].
- **Archives** (S3, Azure Blob, GCS, NFS): the data sheet claims encryption "in-flight and at-rest" for data sent to private or public cloud; whether archive encryption is client-side and which key it uses is not stated [UNVERIFIED]. Enable provider-side encryption as a second layer.

## Transport encryption

- **Inter-node:** mTLS inside the cluster (per this skill's architecture reference).
- **Replication, archive upload, RBS agents, RSC control plane, UI/API:** the data sheet says only "military-standard encryption in-flight"; TLS versions and ciphers not stated [UNVERIFIED].
- **KMIP:** the KMS link uses TLS with client certificates per KMIP; Rubrik-side cert algorithm not stated.

## Post-quantum status

- No Rubrik PQC statement, ML-KEM key exchange or ML-DSA certificates found as of 2026-12-05; support-portal release notes were not checked.
- AES-256 at rest is not the exposure; key transport (KMIP, replication, archive TLS) is. Archives and replicas with multi-year retention are the HNDL priority.
- Full inventory, verification commands and interim hardening: `references/pqc-security.md`.

## Actions

1. Confirm encryption at rest is enabled on every cluster (software AES-256 or SED model); the public data sheet does not state a default.
2. Move key custody to an external KMIP KMS in production and keep keys off the cluster that holds the data.
3. Carry replication and archive traffic over private links or IPsec on a PQC-capable gateway.
4. Test RSC and cluster endpoints with `openssl s_client -groups X25519MLKEM768`; record results per endpoint.
5. Ask Rubrik for current TLS versions, FIPS 140-3 status and a PQC roadmap in writing.

## Verification gaps

- TLS versions for every channel, FIPS 140-3 status, RSC BYOK options and supported KMIP servers: not in public pages as of 2026-12-05 (docs.rubrik.com encryption pages require login).
- Whether software encryption is default-on for new clusters: not stated on the data sheet.

## Sources

- https://www.rubrik.com/content/dam/rubrik/en/resources/data-sheet/Data-Sheet-Data-Encryption.pdf (fetched 2026-12-05)
- https://docs.rubrik.com/en-us/saas/saas/rsc_data_at_rest_encryption.html (fetched 2026-12-05; body login-gated)
- https://docs.rubrik.com/en-us/8.0/ug/security/encryption/encryption.html (fetch failed 2026-12-05)
- https://www.rubrik.com/content/dam/rubrik/en/resources/white-paper/rwp-using-entrust-keycontrol-as-an-external-kmip-in-rubrik-cluster.pdf (located via search 2026-12-05, not fetched)
- https://www.rubrik.com/trust (located via search 2026-12-05, not fetched)
