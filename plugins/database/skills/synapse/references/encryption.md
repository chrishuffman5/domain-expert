# Azure Synapse Analytics Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Dedicated SQL pool TDE: AES-256. Serverless SQL and Spark: Azure Storage AES-256.
- TDE key protected by a built-in server certificate, or a Key Vault key.
- Workspace customer-managed key: **RSA 2048 or 3072** (an asymmetric wrap in the storage path).
- **Double encryption must be chosen at workspace creation.**

## Transport encryption

- TDS over TLS, minimum TLS 1.2. TLS 1.3 not mentioned.

## Post-quantum status

- No vendor statement found. Workspace CMKs and TDE protectors are RSA: inventory them for PQC planning.

## Actions

1. Decide on double encryption and the CMK before creating the workspace; use RSA 3072.
2. Record TDE protectors and workspace CMKs in the asymmetric-key inventory.

## Sources

- https://learn.microsoft.com/en-us/azure/synapse-analytics/guidance/security-white-paper-data-protection
- https://learn.microsoft.com/en-us/azure/synapse-analytics/security/workspaces-encryption
