# Wiz Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Wiz is SaaS; its own crypto is governed by Wiz, while the crypto it reports on belongs to your cloud estate.

## Storage encryption

- **Vendor statement:** "All data is encrypted in transit and at rest." Algorithm and key management are not stated [UNVERIFIED].
- **What is stored:** "The platform stores only metadata"; it "does not store customer content or copies of files, databases, or disks". Sensitive data "may be temporarily processed during SaaS-based scanning but is never retained".
- **Isolation and residency:** multi-layer tenant isolation; regional data centers, U.S. by default with EU, UK, Canada, Australia, India, UAE, Japan and Israel options. Pick the region at onboarding.
- **Customer-managed keys (BYOK/HYOK):** not mentioned in the pages read [UNVERIFIED].
- **Snapshots:** agentless scanning snapshots volumes; the snapshot lives in your account (or Wiz's, depending on configuration) for minutes and is deleted after the scan (`architecture.md`). Scanning encrypted volumes needs KMS access for the scanner role, and which key encrypts a copied snapshot is [UNVERIFIED].

## Transport encryption

- Console, API (GraphQL), connectors, Wiz CLI, Admission Controller and the Runtime Sensor talk to Wiz over HTTPS; TLS versions, cipher suites and mTLS for the sensor are not stated in the pages read [UNVERIFIED].
- Cloud connectors authenticate with cloud-native roles (AWS IAM role, Azure app registration, GCP service account); no long-lived keys needed for agentless onboarding.
- Outbound integrations (SIEM, ticketing, webhooks) use the destination's TLS.

## Post-quantum status

- Wiz for PQC Readiness (GA 2026-05-18) inventories TLS/SSH endpoints, certificates, crypto libraries and cloud configs and ranks findings in a three-phase framework.
- No statement on PQC for Wiz's own endpoints. Details: `pqc-security.md`.

## Actions

1. Choose the data-residency region deliberately at onboarding; it holds your cloud metadata.
2. Grant scanner KMS access only for keys of volumes in scope, and review snapshot cleanup.
3. Ask Wiz (contract/security package) for the at-rest algorithm, key custody and BYOK options if regulation requires it.
4. Run the PQC Readiness framework phases in order.

## Verification gaps

- At-rest algorithm, BYOK, platform TLS versions and sensor channel crypto were not stated in the page read on 2026-12-05.

## Sources

- https://www.wiz.io/academy/cloud-security/how-to-evaluate-wiz-faq (fetched 2026-12-05; vendor FAQ)
- https://wiz.io/blog/wiz-for-pqc-readiness (fetched 2026-12-04)
- https://legal.wiz.io/legal (Wiz Legal Center; located via search 2026-12-05, not fetched)
