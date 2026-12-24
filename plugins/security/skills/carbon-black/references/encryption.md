# Carbon Black Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Carbon Black EDR (on-prem/self-hosted server):** Broadcom states the Solr event data is **not encrypted at rest** (EDR Server and Sensor, all versions). Use full-disk or volume encryption on the server's data partitions and on backups.
- **Carbon Black Cloud (SaaS):** no at-rest statement or customer-managed key option found in the pages read.
- **Data Forwarder (Carbon Black Cloud to your S3 bucket):** Broadcom documents configuring KMS encryption on the destination bucket (located via search, not fetched). Once exported, data falls under your S3/KMS controls.
- Sensor local caches and queues on endpoints: encryption not stated. Rely on endpoint disk encryption.

## Transport encryption

- **Sensor and console to Carbon Black Cloud:** servers no longer accept TLS 1.0 or 1.1. Since January 2025, specific cipher suites are required:
  - Regional console/sensor URLs: TLS 1.3 (AES-128-GCM, AES-256-GCM, ChaCha20-Poly1305) and TLS 1.2 ECDHE-RSA GCM/ChaCha20 suites.
  - Broadcom also lists CBC, RSA-key-exchange and 3DES suites, which it marks WEAK. `updates2.cdc.carbonblack.io` still includes RSA-key-exchange suites.
  - Key exchange is ECDHE.
- **TLS inspection proxies** in the sensor path must allow the required suites. Broadcom publishes proxy guidance separately.
- **EDR server:** you run the server, so the console and sensor-listener TLS follow your server configuration and the OS crypto policy. For RHEL policy behaviour, see the `rhel` skill in the os plugin.

## Post-quantum status

- No PQC statement in Broadcom's Carbon Black Cloud Cryptographic Protocol Requirements as of 2026-12-05. Its published key exchange is ECDHE only, so sensor-to-cloud traffic is classical.
- Sensor code signing and Live Response channels: no PQC statement found.
- EDR servers can reach hybrid ML-KEM only through a PQ-capable OS TLS stack or a reverse proxy you operate [UNVERIFIED].

## Actions

1. Encrypt EDR server data volumes and backups; Solr data is plaintext on disk.
2. Allow only the STRONG TLS 1.3/1.2 suites on egress proxies and firewalls that inspect sensor traffic; block WEAK (3DES, RSA key exchange, CBC) where the sensor version permits.
3. Encrypt Data Forwarder S3 buckets with SSE-KMS and restrict the bucket policy to the Carbon Black principal.
4. Treat sensor telemetry as harvest-now-decrypt-later exposed until Broadcom publishes PQ key exchange, and ask Broadcom support for its roadmap.

## Verification gaps

- Carbon Black Cloud at-rest encryption, key ownership and BYOK: not stated in the pages read as of 2026-12-05.
- Sensor TLS library per OS and certificate pinning: not stated on the Cryptographic Protocol Requirements page as of 2026-12-05.

## Sources

- https://techdocs.broadcom.com/us/en/carbon-black/cloud/carbon-black-cloud-sensors/index/cbc-sensor-installation-guide-tile/GUID-8DD05446-4094-4019-AA0C-D2ED1CB15FC0-en/GUID-E304D9FC-8B74-4139-BA11-1825B07F4CC2-en.html (Cryptographic Protocol Requirements; fetched 2026-12-05)
- https://knowledge.broadcom.com/external/article/288254/edr-is-the-solr-data-at-rest-encrypted.html (fetched 2026-12-05)
- https://techdocs.broadcom.com/us/en/carbon-black/cloud/carbon-black-cloud/index/cbc-user-guide-tile/GUID-9620FAB7-FE70-45DE-9CAB-590FA358721F-en/GUID-E8D33F72-BABB-4157-A908-D8BBDB5AF349-en/GUID-A5209BAD-879F-4711-9392-010F478FFA52-en/GUID-2DF5DB0F-5DF9-4015-B4CA-7AD9AFF3A4F1-en.html (Configure KMS Encryption for Your S3 Bucket; located via search 2026-12-05, not fetched)
- https://knowledge.broadcom.com/external/article/292516/which-ssltls-and-cipher-suites-does-the.html (located via search 2026-12-05, not fetched)
