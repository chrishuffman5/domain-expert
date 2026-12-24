# Snowflake Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Always on. AES with a hierarchical key model: root key in a cloud HSM, then account, table and file keys. Key size not stated on the page read.
- Keys rotate every 30 days. **Annual rekeying requires Enterprise Edition** (`ALTER ACCOUNT SET PERIODIC_DATA_REKEYING = TRUE`).
- **Tri-Secret Secure** adds a customer key from AWS KMS, Azure Key Vault or Google Cloud KMS (Business Critical).

## Transport encryption

- TLS 1.2 (strong suites) and 1.3. Drivers support 1.2 to 1.3.

## Post-quantum status

- No vendor statement found (a dedicated vendor search was run).

## Actions

1. Enable periodic rekeying on Enterprise+.
2. Use Tri-Secret Secure where customer key control is required; record the KMS key type in the PQC inventory.
3. Keep drivers current to negotiate TLS 1.3.

## Sources

- https://docs.snowflake.com/en/user-guide/security-encryption-manage
- https://docs.snowflake.com/en/user-guide/security-encryption-end-to-end
- https://docs.snowflake.com/en/release-notes/bcr-bundles/un-bundled/bcr-1727
- https://docs.snowflake.com/en/developer-guide/drivers
