# CrowdStrike Falcon Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: most Falcon docs sit behind the customer portal; verify there.

## Storage encryption

- SaaS: telemetry, detections and RTR artifacts live in the Falcon cloud. CrowdStrike's public Interconnection Security Agreement says Customer Data is protected by the safeguards in its System Security Plans but states no at-rest algorithm or key management. No customer-managed key option found in public docs as of 2026-12-05.
- Sensor local state (config, cached events): encryption not stated in public CrowdStrike pages.

## Transport encryption

- Interconnection Security Agreement: customers exchange data with CrowdStrike "on TCP port 443 using the TLS v1.2 protocol"; CrowdStrike servers "receive data using FIPS 140-2 validated cryptography"; port 80 is redirected to 443. Customers must use FIPS 140-2 validated OS crypto (for regulated/GovCloud use).
- Sensor to cloud: TLS on 443 to cloud endpoints (`references/architecture.md`). Whether the sensor tolerates SSL inspection or pins certificates is not stated publicly; check the portal's network requirements.
- API: OAuth2 client credentials over HTTPS (see `scripts/01-detection-summary.sh`). TLS 1.3 support is not stated publicly.

## Post-quantum status

- No PQC statement for Falcon's own sensor-cloud TLS, update signing or API found in public CrowdStrike pages as of 2026-12-05 (including the 2026-12-03 "Preparing for Post-Quantum Cryptography" blog). Assume classical.
- New: Falcon for IT's Certificate Inventory and PQC Readiness content pack builds a CBOM from the existing sensor and flags quantum-vulnerable crypto (blog, 2026-12-03).

## Actions

1. Use Falcon for IT PQC Readiness to build the endpoint CBOM and rank OpenSSL < 3.5, OpenSSH < 10.0 and old JDKs.
2. Ask CrowdStrike for sensor-cloud TLS versions/groups, the sensor/content signing algorithm, at-rest encryption and key custody.
3. Run API clients from an ML-KEM-capable runtime with TLS 1.2 minimum, preferring 1.3 when the endpoint negotiates it.
4. Follow the portal's sensor network requirements for proxies/SSL inspection before deploying decryption in front of endpoints.

## Verification gaps

- At-rest algorithm and key hierarchy, customer-managed keys, TLS 1.3 support, sensor certificate pinning details: not in public CrowdStrike pages read (2026-12-05).

## Sources

- https://www.crowdstrike.com/interconnection-security-agreement/ (fetched 2026-12-05)
- https://www.crowdstrike.com/en-us/blog/preparing-for-post-quantum-cryptography/ (fetched 2026-12-05)
