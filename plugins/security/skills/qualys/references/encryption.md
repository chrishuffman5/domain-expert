# Qualys Cloud Platform Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your platform (shared POD or private cloud) and scanner/agent version.

## Storage encryption

- **Scanner appliances (virtual and physical):** all sensitive data is encrypted on the file system. The file-system key is stored only in the Qualys data center, fetched at each boot after the appliance authenticates, and destroyed when the appliance is removed. Most scan data gets a second file-level layer: one key for input/temp data (including credentials) and a random key held only in appliance memory. Algorithm not stated.
- **Credentials and private keys** (authentication records, vaults): encrypted in the Qualys database without global or easily accessible keys; decrypted just in time on the scanner and double-encrypted inside TLS in transit. Private Cloud Platform (PCP) customers can upload credentials pre-encrypted.
- **Platform data at rest** (scan results, asset inventory, reports): the general at-rest algorithm and any customer-managed key option are not stated in pages read as of 2026-12-05 [UNVERIFIED]. Third-party vault integrations keep credentials out of the Qualys database.
- **Cloud Agent local state:** not stated in pages read.

## Transport encryption

- **Scanner appliance to platform:** all outbound connections use **TLS 1.2** with strict certificate validation against Qualys-trusted roots; endpoint URLs are preconfigured and cannot be changed by users. Mutual authentication and pinning are not described.
- **US shared platforms (US1-US3):** TLS 1.0/1.1 removed; since 2021 only ECDHE cipher suites (ECDHE-RSA with AES-GCM/CBC, SHA-256/384) are accepted for client connections, with HSM-equipped load balancers, to meet FIPS for FedRAMP. Cloud Agent (`qagpublic`) traffic on US1 moved to these load balancers after September 2021.
- **Cloud Agent and API/UI:** HTTPS on 443 to the platform hostnames (see SKILL.md); TLS 1.3 support on platform endpoints not stated [UNVERIFIED].
- **Scan traffic to your assets** uses whatever each target service offers; authenticated scans send credentials over SSH/SMB/WinRM etc. to the target.

## Post-quantum status

- CertView reports per-certificate/asset PQC Support from QID 38994 and a PQC Asset Readiness widget (detail in `pqc-security.md`).
- Qualys' own platform endpoints: PQ key exchange not confirmed [UNVERIFIED]; the documented cipher list (2021) is classical ECDHE.
- Scanner-to-platform TLS 1.2 is classical; credentials crossing it are double-encrypted but still classical.

## Actions

1. Use a third-party vault or PCP pre-encrypted credentials for privileged scan accounts so Qualys never holds reusable secrets.
2. Remove decommissioned scanner appliances from the subscription so their file-system keys are destroyed.
3. Allow scanner/agent egress only to your platform's published hostnames; do not TLS-intercept scanner traffic (strict validation will fail).
4. Add QID 38994 to certificate/TLS option profiles and track PQC readiness (see `pqc-security.md`).
5. Ask Qualys for platform at-rest encryption, CMK and PQ TLS roadmap for your POD; record it in the crypto inventory.

## Verification gaps

- Platform-wide at-rest algorithm, key hierarchy, CMK: not stated in pages read as of 2026-12-05.
- Scanner file-system cipher, Cloud Agent local-state encryption, and TLS 1.3 on platform endpoints: not stated.
- Cipher policy for non-US platforms: the 2021 notice covers US1-US3 only.

## Sources

- https://docs.qualys.com/en/scanner/faq/scanner_appliance_security/index.htm (fetched 2026-12-05)
- https://notifications.qualys.com/product/2021/05/25/deprecating-dhe-cipher-suites-on-qualys-us-platforms-for-fips-compliance (fetched 2026-12-05)
- https://docs.qualys.com/en/certview/latest/assets_certificates/pqc_details.htm (fetched 2026-12-04)
