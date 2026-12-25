# Microsoft Fabric Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against your tenant.

## Storage encryption

> Source: https://learn.microsoft.com/en-us/fabric/security/security-fundamentals

- All Fabric data stores are encrypted at rest with Microsoft-managed keys. Data can be unencrypted in memory but is never persisted unencrypted.
- With Multi-Geo, data stays in the capacity's geography and tenant metadata stays in the home region.

> Source: https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security

- OneLake encryption is on by default with Microsoft-managed rotation. The vendor describes it as "FIPS 140-2 compliant".

### Workspace customer-managed keys

> Source: https://learn.microsoft.com/en-us/fabric/security/workspace-customer-managed-keys

- Envelope encryption: your key (KEK) in Azure Key Vault or Managed HSM wraps Microsoft's data key. The KEK never leaves your vault.
- F SKUs only, not trials. The tenant setting "Apply customer-managed keys" is off by default.

Setup:

1. Turn on the tenant setting.
2. Create a service principal for the "Fabric Platform CMK" app, ID `61d6811f-7544-4e75-a1e6-1c59c0383311`.
3. Enable soft delete and purge protection on the vault.
4. Give that principal the "Key Vault Crypto Service Encryption User" role.
5. Create an RSA or RSA-HSM key of 2048, 3072 or 4096 bits. Use 2048 or 3072 if the workspace holds a SQL database; 4096 is not supported there.
6. Set the **versionless** key identifier in Workspace settings > Encryption.

Operations:

- Fabric checks daily for a new key version. Keep the old version enabled for at least 24 hours.
- Revocation blocks reads and writes within 60 minutes.
- Audit `ApplyWorkspaceEncryption`, `DisableWorkspaceEncryption` and `GetWorkspaceEncryption`. The admin List Workspaces API shows status.
- A workspace with unsupported items cannot enable CMK. Once enabled, only supported items can be created. Mirrored Dataverse and Mirrored Azure Databricks Catalog are unsupported.

**Not covered by CMK:**

- Spark shuffle, spill and RDD cache, and attached libraries
- Pipeline and copy job metadata, including database, table and schema names
- ML model and experiment metadata
- Warehouse object-explorer queries and backend cache
- Policy set items

> Source: https://learn.microsoft.com/en-us/fabric/enterprise/powerbi/service-encryption-byok

- BYOK for semantic models is a separate, capacity-level feature.

### Per item

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/encryption

- **Warehouse:** CMK covers OneLake data and SQL metadata. A key change can take 20 minutes. Do not use `sys.dm_database_encryption_keys` to verify it. The backend cache uses Microsoft-managed keys only.

> Source: https://learn.microsoft.com/en-us/fabric/database/sql/encryption

- **SQL database:** workspace CMK turns on TDE for all databases, tempdb and backups, with the CMK as TDE protector. Keep old key versions as long as you need backups that used them.

```sql
SELECT DB_NAME(database_id) AS db, *
FROM sys.dm_database_encryption_keys
WHERE database_id <> 2;   -- expect ENCRYPTED and ASYMMETRIC_KEY
```

- If the key is lost, databases become inaccessible within about 10 minutes. Restored within 30 minutes, access heals within 1 hour. After that, use "Revalidate customer-managed key" and expect extra steps.

> Source: https://learn.microsoft.com/en-us/fabric/database/sql/limitations

- **Vendor pages disagree:** the SQL database limitations page (2026-08-24) says CMK and TDE are not supported. The encryption page (2026-03-18) and the newer workspace CMK page (2026-12-09) document both. Confirm with the query above in your own workspace before making a compliance claim.

> Source: https://learn.microsoft.com/en-us/fabric/real-time-intelligence/eventhouse-encryption

- **Eventhouse:** CMK sets a minimum of 16 vCores, which raises CU use. Queries are not CMK-encrypted. Revocation suspends the Eventhouse and purges its cache; it resumes automatically.

## Transport encryption

> Source: https://learn.microsoft.com/en-us/fabric/security/security-fundamentals

- Inbound connections require TLS 1.2 or later. Traffic between Microsoft services uses at least TLS 1.2 and negotiates 1.3 when possible.
- Outbound connections to customer infrastructure require TLS 1.2 or later, according to this page.

> Source: https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security

- **Vendor pages disagree:** this page says outbound connections might fall back to older protocols, including TLS 1.0. Enforce TLS 1.2 or later on your own endpoints, so that the answer does not matter.

> Source: https://learn.microsoft.com/en-us/fabric/database/sql/security-overview

- SQL database connections use TLS 1.2.

> Source: https://learn.microsoft.com/en-us/fabric/data-warehouse/connectivity

- Warehouse and SQL endpoint clients use TDS over TCP 1433 with Entra authentication only.

## Post-quantum status

> Source: https://learn.microsoft.com/en-us/security/saf/foundations/tls-1-3

- No post-quantum statement was found in the Fabric documentation reviewed. Microsoft's hybrid TLS 1.3 guidance does not mention Fabric.
- That guidance covers Windows 11 24H2 or later and Windows Server 2025 (hybrid groups off by default), Azure Front Door (on by default), and App Service and Functions (rolling out).
- Enabling `X25519MLKEM768` on a client does not show that Fabric negotiates it. Test the connection.

> Source: https://www.microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts/

- In June 2026 Microsoft set a goal of moving products and services to PQC by 2029, with TLS 1.3 as the baseline.

> Source: https://news.microsoft.com/microsoft-responds/2026/12/18/microsoft-responds-to-ai-advances-with-an-accelerated-post-quantum-cryptography-timeline/

- On 2026-12-18 it announced a target of hybrid PQC for critical products and services by the end of 2027. It gives no Fabric date.
- CMK supports RSA keys only. Our inference, not a vendor statement: RSA key wrapping is quantum-vulnerable, so include Fabric KEKs in your cryptographic inventory.

## Actions

1. Decide on CMK per workspace before creating items. Check the supported-item list and the exclusions above against your compliance scope.
2. Turn on soft delete and purge protection, and alert on key disable or delete events. Losing the key means losing the data.
3. Rotate by adding a version. Keep the old version for at least 24 hours, and longer for SQL database backups.
4. Require TLS 1.2 or later, preferably 1.3, on every gateway, storage account and database that Fabric connects to.
5. List long-lived sensitive data that crosses Fabric endpoints, and re-check Microsoft's PQC timeline at each review.
6. Check the MSRC Security Update Guide for the product "Microsoft Fabric", and keep `fab` at 1.7.0 or later.

## Verification gaps

- At-rest algorithm and key length for OneLake: not stated on the pages read.
- A customer setting for Fabric's minimum TLS version: none found.
- TLS groups negotiated by OneLake, TDS and REST endpoints: not documented.
- MSRC advisory details for Fabric could not be read, so none are given here.

## Sources

- https://learn.microsoft.com/en-us/fabric/security/security-fundamentals (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/onelake/security/get-started-security (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/security/workspace-customer-managed-keys (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/enterprise/powerbi/service-encryption-byok (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/data-warehouse/encryption (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/data-warehouse/connectivity (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/database/sql/encryption (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/database/sql/limitations (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/database/sql/security-overview (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/fabric/real-time-intelligence/eventhouse-encryption (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/security/saf/foundations/tls-1-3 (fetched 2026-12-24)
- https://www.microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts/ (fetched 2026-12-24)
- https://news.microsoft.com/microsoft-responds/2026/12/18/microsoft-responds-to-ai-advances-with-an-accelerated-post-quantum-cryptography-timeline/ (fetched 2026-12-24)
- https://github.com/microsoft/fabric-cli/blob/main/docs/release-notes.md (fetched 2026-12-24)

Fetched: 2026-12-24
