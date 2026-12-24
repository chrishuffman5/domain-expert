# OneTrust Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: confirm against your contract and OneTrust's current whitepaper. OneTrust is SaaS hosted on Microsoft Azure.

## Storage encryption

- **On by default:** "All data, both in transit and at rest, is encrypted utilizing" AES-256 (Security, Privacy & Architecture Overview whitepaper v6.0, 2025).
- **Databases:** Azure SQL Transparent Data Encryption (TDE) on all data tables; documents and attachments in Azure Storage are also encrypted. Backups use TDE AES-256.
- **Key hierarchy:** a separate database encryption key (DEK) per instance, wrapped by a master key in Azure Key Vault (HSMs validated FIPS 140-2 Level 2).
- **Field-level encryption:** all PII fields in Privacy Rights Management (DSAR) and Consent and Preference Management.
- **Customer-managed keys:** shared (multitenant) cloud uses server-side managed keys only. **Dedicated cloud** supports Cross-Tenant Customer-Managed Keys (CMK) in the customer's Azure Key Vault. BYOK for shared cloud is not offered in the whitepaper.
- **Residency:** choose the shared-cloud region (US, UK, DE, FR, CH, AU, SG, CA, BR, JP, IN, UAE); each has a fixed DR location (e.g. US Iowa / Virginia; Brazil DR is in the USA).
- **Integration credentials** (Integrations module) are stored in OneTrust; scope them least-privilege and rotate them.

## Transport encryption

- **UI and API:** HTTPS only, "TLS v1.2 or above". Ciphers and HSTS not stated.
- **Integration workflows:** outbound to your systems over HTTPS; PGP is available for file payloads in integration workflows (located via search, not fetched).
- **Cookie consent scripts/CDN:** served over HTTPS to end users' browsers; edge provider not stated.

## Post-quantum status

- No OneTrust PQC statement or feature found (whitepaper v6.0 has none, as of 2026-12-05). PQ key exchange on OneTrust endpoints depends on OneTrust's Azure edge; treat it as a vendor attestation.
- OneTrust is useful as the inventory/assessment tool for PQC programs (see SKILL.md PQC section).

## Actions

1. For regulated data, choose dedicated cloud with Cross-Tenant CMK so you hold the key-encryption key.
2. Pick the shared-cloud region with the DR location in mind (Brazil DR is outside Brazil).
3. Request OneTrust's current whitepaper and a written TLS 1.3 / PQC roadmap statement through TPRM.
4. Scope and rotate integration credentials; use PGP for file-based integration payloads.

## Verification gaps

- TLS 1.3, cipher suites, HSTS and PQ key exchange on OneTrust endpoints: not stated in whitepaper v6.0.
- FIPS validation beyond Azure Key Vault HSMs: not claimed.

## Sources

- https://www.onetrust.com/content/dam/onetrust/brand/content/asset/certifications/ot-security-privacy-and-architecture-overview-whitepaper.pdf (whitepaper v6.0; fetched 2026-12-05)
- https://my.onetrust.com/s/article/UUID-d0a20390-cf02-bb28-7efa-ecddceb15112 (Cross-Tenant CMK; located via search 2026-12-05, not fetched)
- https://my.onetrust.com/s/article/UUID-dd499d1a-b295-2f9e-80fe-c4fd527c1aff (PGP in integration workflows; located via search 2026-12-05, not fetched)
