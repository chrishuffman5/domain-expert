# Azure Cosmos DB Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Always on, AES-256, service-managed keys.
- Optional **customer-managed key** in Azure Key Vault as a second layer. The key is **RSA** (3072-bit minimum recommended).
- Choose customer-managed keys at account creation where possible. `az cosmosdb update --key-uri` (marked preview in the CLI) targets existing accounts; check eligibility in the how-to before relying on it.

## Transport encryption

- Minimum TLS 1.2; TLS 1.3 enabled since March 31, 2025.
- `minimalTlsVersion` accepts only `Tls12` (it is a floor, not a way to force 1.3).

```bash
az cosmosdb update -n <account> -g <rg> --minimal-tls-version Tls12
```

## Post-quantum status

- No vendor statement found.
- The customer-managed key is an RSA wrap in the storage path: an asymmetric dependency to inventory for PQC planning.

## Actions

1. Decide on customer-managed keys before creating the account.
2. Record CMK key size and rotation in the PQC inventory; use 3072-bit or larger.
3. Keep SDKs current so they negotiate TLS 1.3.

## Sources

- https://learn.microsoft.com/en-us/azure/cosmos-db/database-encryption-at-rest
- https://learn.microsoft.com/en-us/azure/cosmos-db/self-serve-minimum-tls-enforcement
- https://learn.microsoft.com/en-us/azure/cosmos-db/how-to-setup-cmk
