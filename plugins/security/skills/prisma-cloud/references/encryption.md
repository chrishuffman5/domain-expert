# Prisma Cloud Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant (SaaS) or Compute Edition release. Prisma Cloud is converging into Cortex Cloud; check which console the tenant uses.

## Storage encryption

- **SaaS (Enterprise Edition):** Palo Alto hosts config, inventory, alerts and scan results. The at-rest algorithm, key hierarchy and any customer-managed key (BYOK) option were not stated in pages read as of 2026-12-05 [UNVERIFIED]. The Prisma Cloud Privacy Datasheet (dated 2024-09-04) is the vendor document to request; its landing page did not show these details.
- **Compute Edition (self-hosted Console):** the Console database and backups sit on your own volumes; encrypt them with your cloud provider's volume/KMS encryption. Palo Alto docs read do not state built-in at-rest encryption for the Console data store [UNVERIFIED].
- **Cloud credentials you onboard:** onboarding uses read-only IAM roles / service principals; prefer role assumption and workload identity over stored access keys so no long-lived secret sits in the tenant.

## Transport encryption

- **Console/API:** HTTPS to the tenant stack's app and API hosts; TLS versions not stated in pages read.
- **Defender to Console:** Defenders connect outbound to the Console over a TLS WebSocket (port 8084 on Compute Edition by default; 443 on SaaS) [UNVERIFIED: not re-read 2026-12-05]; the Console issues Defender client certificates, so the channel is mutually authenticated.
- **Cloud provider APIs:** CSPM ingestion calls AWS/Azure/GCP/OCI/Alibaba APIs over each provider's TLS endpoints; PQ key exchange on those links follows the provider (for example Amazon S3 endpoints negotiate ML-KEM since 2025-11; see the `aws` skill in the cloud-platforms plugin).
- **Outbound integrations** (Jira, Slack, SIEM webhooks, Splunk HEC): HTTPS to the target; enforce TLS 1.2+ on the receiving side.

## Post-quantum status

- No PQC feature for Prisma Cloud or Cortex Cloud found in vendor docs as of 2026-12-05.
- Palo Alto's Quantum-Safe Security CBOM uses NGFW and Prisma Access telemetry, not Prisma Cloud CSPM/Defender data.
- Use Prisma Cloud to find PQ exposure in your clouds (custom RQL on LB TLS policies, KMS key specs, certificate algorithms; image inventory for OpenSSL < 3.5 / Go < 1.24), not as a PQ-protected channel itself.

## Actions

1. Ask Palo Alto (support or trust portal) for the SaaS at-rest algorithm, key ownership and FIPS status for your stack; record it in the crypto inventory.
2. Compute Edition: put the Console data volume and backups on KMS-encrypted storage and front the Console with TLS 1.2+ only.
3. Onboard clouds with role assumption, not stored access keys; rotate any remaining keys.
4. Build custom RQL policies for non-PQ load balancer TLS policies, RSA/ECC KMS keys and certificate algorithms, mapped to a custom compliance framework.
5. Restrict Defender egress to the Console address only.

## Verification gaps

- SaaS at-rest encryption, BYOK, TLS versions and FIPS validation: not stated in pages read as of 2026-12-05.
- Defender port/mTLS details carried from the skill's existing knowledge, not re-fetched this round.

## Sources

- https://www.paloaltonetworks.com/resources/datasheets/prisma-cloud-privacy (fetched 2026-12-05; landing page only, datasheet body not retrieved)
- https://docs.paloaltonetworks.com/prisma/prisma-cloud/prisma-cloud-admin-compute/install/getting_started.html (located via search 2026-12-05, not fetched)
- https://docs.paloaltonetworks.com/content/techdocs/en_US/network-security/quantum-security/administration/quantum-security-concepts/support-for-quantum-features.html (fetched 2026-12-05 by the prisma-access batch)
