# HPE Alletra Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Most support.hpe.com pages render client-side and could not be read; items marked [UNVERIFIED] need a check in HPE docs.

## Storage encryption

- **MP B10000 / 9000 / Primera 600:** data-at-rest (DAR) encryption uses **self-encrypting drives (SEDs) plus an encryption license**. Data written to SEDs is always encrypted by the drive's onboard module; enabling DAR changes the drive access key and turns on drive locking on power loss. It can be enabled non-disruptively after data is written, and **cannot be disabled** once on.
- Key managers: **Local Key Manager (LKM)** is used if none is specified at first enablement. **External Key Manager (EKM)** over KMIP on a TLS channel: the key is generated and stored on the EKM; up to four EKM servers can be clustered. HPE states the authentication key must be stored in a FIPS 140-2 certified external key manager for FIPS deployments. Keep per-array backup files.
- The drive cipher (the PQC file assumes AES-256) and the key-wrap algorithm between the access key and the drive are not given in the document read [UNVERIFIED]. Ask HPE whether any RSA wrap is used; RSA key wraps are quantum-vulnerable.
- **Alletra 5000/6000 (Nimble lineage):** software encryption with local or KMIP key managers (HPE page "Setting up key managers for HPE Alletra 6000 and HPE Nimble Storage Flash Arrays", located via search 2026-12-05, not readable). Algorithm and scope [UNVERIFIED].

## Transport encryption

- Management: all TLS communication requires **TLS 1.2 or TLS 1.3**. VASA can be restricted to TLS 1.3 and uses high-strength suites by default. Unencrypted management ports can be blocked; HPE advises doing so only when every connection must be encrypted.
- FIPS mode enforces NIST-validated modules for communication with external systems; CC mode enforces approved SSH suites and strict X.509 validation to the EKM.
- SNMPv3 uses AES-128 with HMAC-SHA-96. Avoid self-signed array certificates.
- **Remote Copy / replication encryption is not described** in the hardening document read; it says only to disable Remote Copy if unused [UNVERIFIED: native in-flight encryption]. Encrypt the inter-site link (IPsec/MACsec) until confirmed.
- GreenLake / DSCC and InfoSight: outbound HTTPS from the array; TLS details are HPE-controlled.

## Post-quantum status

- No HPE Alletra PQC statement found. At-rest SED AES is symmetric. Exposure is KMIP to the EKM, replication, management TLS/SSH, and the GreenLake control plane. CSI driver go.mod declares `go 1.26.0`, so current builds get Go's hybrid default. Details: `pqc-security.md`.

## Actions

1. Enable DAR with an external KMIP key manager (FIPS 140 validated), clustered, with array backup files stored offline.
2. Encrypt or isolate Remote Copy links; do not assume native encryption.
3. Block unencrypted management ports and restrict VASA to TLS 1.3 where clients allow.
4. Enable FIPS or CC mode where policy requires; replace self-signed certificates.
5. Ask HPE for the SED key-wrap algorithm and PQC roadmap for KMIP, Remote Copy and GreenLake.

## Verification gaps

- Drive cipher, key-wrap algorithm, Remote Copy encryption, and 5000/6000 algorithm not confirmed (pages not renderable as of 2026-12-05).

## Sources

- HPE, HPE Alletra Storage MP B10000 security document (DAR, LKM/EKM, TLS 1.2/1.3, FIPS/CC mode): https://www.hpe.com/services/hpe/pdf/a00146015enw (fetched 2026-12-05)
- HPE, Data-at-rest encryption for MP B10000, 9000 and Primera 600: https://support.hpe.com/hpesc/public/docDisplay?docId=sd00003463en_us&page=dom_encrypt_dscc.html&docLocale=en_US (fetched 2026-12-05; page did not render)
- HPE, Setting up key managers for Alletra 6000 and Nimble: https://support.hpe.com/hpesc/public/docDisplay?docId=sd00003463en_us&page=dom_nimble_key_manager_dscc.html&docLocale=en_US (fetched 2026-12-05; page did not render)
- HPE, MP B10000 DAR encryption white paper: https://www.hpe.com/psnow/doc/a00136828enw (fetched 2026-12-05; landing page only, PDF not read)
- HPE CSI driver go.mod: https://github.com/hpe-storage/csi-driver/blob/master/go.mod (checked 2026-12-05 by the PQC pass)
