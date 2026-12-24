# Tenable Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Tenable Cloud Platform (Vulnerability Management, Tenable One):** "All data ... is encrypted with at least one level of AES-256 encryption"; some data classes get a second, per-file AES-256 layer. Backups, replicas and indexes are encrypted no weaker than their source.
- Keys are stored centrally, encrypted with a role-based key; data and disk-level keys differ per regional site; all encrypted data can be rotated to a new key.
- No customer-managed key (BYOK/HYOK) option is stated on the service description page.
- **Tenable Security Center / Nessus (self-hosted):** data lives on your hosts; protect it with volume encryption. Product-specific "Encryption Strength" pages exist for SC and Nessus 10.x (located via search, not fetched).

## Transport encryption

- Cloud platform: "TLS v1.2 with a 4096-bit key, including internal transports" (Tenable's wording; key type not stated).
- Sensors (Nessus scanners, agents) initiate outbound-only connections on 443, TLS 1.2. Each linked scanner gets a random 256-bit auth key; scan jobs get a random 128-bit key.
- Scan credentials sent to sensors are encrypted with a one-use random 128-bit key and then carried over TLS 1.2.
- TLS 1.3 is not mentioned on the page read; treat TLS 1.2 as the documented floor.

## Post-quantum status

- Tenable ships PQC inventory plugins (published 2025-12-08): 277653 "Remote Services Using Post-Quantum Ciphers" (Info, family General, Nessus remote check), plus 277650/277651/277652 for non-PQ services, PQ X.509 signatures and cipher inventory, and "Post-Quantum Cipher Analysis" dashboards for VM and SC.
- 277653 only reports that a service *offers* PQ ciphers; Tenable says it does not assess whether the service is hardened. The plugin page does not name the groups or protocols checked.
- No Tenable statement on PQ key exchange for its own cloud or sensor links; documented transport is TLS 1.2.

## Actions

1. Enable plugins 277650-277653 in a dedicated inventory policy; they are informational, so filter by plugin ID, not severity.
2. Use 277650 as the migration backlog and 277653 as the progress metric.
3. Ask Tenable for its TLS 1.3 / hybrid ML-KEM roadmap for sensor-to-cloud links; documented today is TLS 1.2.
4. Self-hosted SC/Nessus: encrypt the data volumes and review the product's Encryption Strength settings.

## Verification gaps

- Groups/protocols checked by 277653 not stated on its plugin page as of 2026-12-05.
- BYOK, FIPS mode for the cloud platform and TLS 1.3 not stated on the service description data page.

## Sources

- https://docs.tenable.com/other/service-description-guide/Content/cloudplatform/data.htm (fetched 2026-12-05)
- https://www.tenable.com/plugins/nessus/277653 (fetched 2026-12-05)
- https://www.tenable.com/plugins/nessus/277650 , https://www.tenable.com/plugins/nessus/277651 , https://www.tenable.com/plugins/nessus/277652 (located via search 2026-12-04, not fetched)
- https://www.tenable.com/vulnerability-management-dashboards/post-quantum-cipher-analysis , https://www.tenable.com/sc-dashboards/post-quantum-ciphers-analysis (located via search 2026-12-04, not fetched)
- https://docs.tenable.com/vulnerability-management/Content/Settings/Sensors/SensorSecurity.htm (located via search 2026-12-05, not fetched)
- https://docs.tenable.com/security-center/Content/EncryptionStrength.htm , https://docs.tenable.com/nessus/Content/EncryptionStrength.htm (located via search 2026-12-05, not fetched)
