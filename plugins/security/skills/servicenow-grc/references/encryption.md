# ServiceNow (GRC on the AI Platform) Encryption and Post-Quantum Status

> Baseline from the ServiceNow white paper "Data Encryption on the ServiceNow AI Platform" (dated 2026-06-09, Australia release), fetched 2026-12-05. Documentation baseline, not a runtime audit: confirm entitlements and settings on your instance. GRC (IRM) records, evidence and attachments live in the instance database, so platform encryption applies to them unchanged.

## Storage encryption

- **Standard ServiceNow cloud: data-at-rest encryption is NOT on by default.** It is sold in the Platform Encryption subscription (standalone or in ServiceNow Vault), and "it is the customer's responsibility to enable, configure, and maintain" it.
- **Hyperscaler-hosted instances: AES-256 at rest by default** with ServiceNow-managed keys.
- **Cloud Encryption** (database-volume, transparent): master key AES-256-XTS (512-bit) in LUKS on the instance; service key AES-256 wrapped by an external key held in a FIPS 140-2 validated KMS in the instance's ServiceNow sites; root of the hierarchy in a FIPS 140-2 Level 3 KMS. Keys ServiceNow-managed or customer-supplied (BYOK). Add-on "Withdraw and Resupply" lets you revoke the wrapping key, which shuts the instance down until resupplied.
- **Field Encryption Starter**: up to five fields, ServiceNow-managed keys, AES-128/256; rotation needs Support.
- **Field Encryption Enterprise** (column-level, KMF modules): unlimited fields, attachment encryption, BYOK or external key management. Key chain Root > Instance Root Key > Instance KEK > Customer DEK in FIPS 140-2 L3 HSM/KMS. Customer keys cannot sit in customer HSMs; customer-supplied keys are backed up in the instance DB, so back them up yourself before upload.
- **External key management**: AWS KMS integration; the customer KEK never leaves AWS (AES-256 wrapping).
- Field-encrypted data stays encrypted in backups; Cloud Encryption backup specifics are not stated.

## Transport encryption

- Browser/API to instance: TLS 1.2 minimum by default; **TLS 1.3 requires a ServiceNow Support request**.
- Outbound integrations (LDAP, SMTP, SFTP) can be configured for TLS 1.2; check each IntegrationHub spoke / REST message endpoint uses HTTPS with certificate validation.
- MID Server: listed as shared responsibility; no TLS version stated. Its TLS comes from the bundled Java runtime and host. Hybrid ML-KEM in Java is on by default in JDK 27+ and 25.0.5+ (JEP 527).

## Post-quantum status

- No ServiceNow statement on hybrid ML-KEM or PQ signatures for instance endpoints or MID Server (white paper, 2026-06).
- The paper states its AES-256 key-wrapping chain is one NIST and IETF "consider resistant to known quantum attacks" (vendor claim, symmetric only). Public-key exposure (TLS key exchange, certificates, BYOK upload path) remains classical.
- GRC's role in PQC is programmatic (authority documents, CMDB crypto inventory, HNDL risk records): see the SKILL.md PQC section.

## Actions

1. Confirm whether the instance is standard cloud or hyperscaler; on standard cloud, buy/enable Platform Encryption (Cloud Encryption at minimum) for GRC evidence and attachments.
2. Use Field Encryption Enterprise with BYOK or AWS KMS for audit findings, vendor-risk questionnaires and other sensitive fields/attachments; back up customer-supplied keys.
3. Request TLS 1.3 from Support and verify on the instance URL.
4. Keep MID Server Java current and record its TLS stack in the crypto inventory; track JEP 527.
5. Record ServiceNow's PQC roadmap answer as vendor-risk evidence.

## Verification gaps

- Edge Encryption, Cloud Encryption backup handling and MID Server TLS versions were not covered by the white paper; FIPS 140-3 not mentioned (only 140-2).

## Sources

- https://www.servicenow.com/content/dam/servicenow-assets/public/en-us/doc-type/resource-center/white-paper/wp-data-encryption-with-servicenow.pdf (fetched 2026-12-05)
- https://www.servicenow.com/content/dam/servicenow-assets/public/en-us/doc-type/resource-center/white-paper/instance-security-best-practice.pdf (located via search 2026-12-05, not fetched)
