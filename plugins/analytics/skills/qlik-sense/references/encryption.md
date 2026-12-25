# Qlik Sense Encryption and Post-Quantum Status

> Baseline from Qlik Help documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your deployment (Qlik Cloud, Enterprise on Windows release, or legacy Enterprise on Kubernetes).

## Storage encryption

- **Qlik Cloud:** all tenant data encrypted by default with **AES-256-GCM**; tenant keys are separate from service-to-service keys. Default provider: Qlik Internal KMS (keys managed by Qlik).
- **Qlik Cloud CMK:** a customer-managed key in your own **AWS KMS** account; you own the key lifecycle; required for tenants processing HIPAA PHI. Disabling or deleting the key affects tenant access. Region and rotation rules are on the "Configuring customer-managed keys" page (not fetched).
- **Enterprise on Windows (QSEoW): off by default.** Enable data encryption in the QMC and set the certificate thumbprint under Service cluster > Data encryption.
  - Encrypts QVF app data (tables, fields) and bookmarks, and QVD data. Not encrypted: sheets, stories, images, the QVD header. Existing files are encrypted only after reload.
  - A fresh AES-256 DEK per object (never reused), wrapped by an **RSA-only** KEK held in a certificate in the Windows certificate store, read via the Windows CNG key storage provider by the Engine service account.
  - Expired certificates still work. On key rotation, keep the old certificate until every QVF/QVD is re-saved. Back up the certificate: without it, encrypted apps cannot be opened.
- **QSEoW repository (PostgreSQL), stored connection credentials, shared persistence:** not covered by the data-encryption page; use volume/DB encryption.

## Transport encryption

- **Qlik Cloud:** TLS 1.2 (the only version named on the tenant-encryption page).
- **QSEoW:** web protocols use TLS. Services in a site form a certificate trust zone (each tunnel uses two certificates). The Qlik Proxy Service bridges clients and the trust zone with a client-facing certificate of a different signature. TLS versions, ciphers and the TLS stack are not stated (that QPS uses Windows SChannel is [UNVERIFIED]).
- **Data connections:** ODBC/REST connectors and Qlik Data Gateway are separate legs; enable TLS on each source.

## Post-quantum status

- No PQC mention on Qlik's tenant-encryption or QSEoW security/data-encryption pages (fetched 2026-12-05).
- Qlik Cloud browser-leg PQ is Qlik's to publish; test the tenant hostname.
- QSEoW KEKs are RSA-only (quantum-vulnerable wrapping); DEKs are AES-256.
- Enterprise on Kubernetes: the ingress controller decides PQ (OpenSSL 3.5+ offers X25519MLKEM768 by default).

## Actions

1. QSEoW: enable data encryption with a dedicated RSA certificate, back it up offline, and reload apps/QVDs so existing files get encrypted.
2. Qlik Cloud with regulated data: use CMK in AWS KMS and alert on key disable/delete events.
3. Replace self-signed QPS client certificates with CA-issued ones; enforce TLS on every data connection.
4. Test endpoints: `openssl s_client -connect <hub-host>:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- QSEoW TLS versions/ciphers and TLS stack, Qlik Cloud TLS 1.3, CMK region/rotation rules, repository DB encryption: not stated on the pages read as of 2026-12-05.

## Sources

- https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Introduction/tenant-encryption.htm (fetched 2026-12-05)
- https://help.qlik.com/en-US/sense-admin/May2026/Subsystems/DeployAdministerQSE/Content/Sense_DeployAdminister/QSEoW/Deploy_QSEoW/server-security-data-encryption.htm (fetched 2026-12-05)
- https://help.qlik.com/en-US/sense-admin/November2025/Subsystems/DeployAdministerQSE/Content/Sense_DeployAdminister/QSEoW/Deploy_QSEoW/Server-Security-Protect-Platform.htm (fetched 2026-12-05)
- https://help.qlik.com/en-US/cloud-services/Subsystems/Hub/Content/Sense_Hub/Admin/mc-configure-tenant-encryption.htm (located via search 2026-12-05, not fetched)
