# Azure Data Factory Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running factory and SHIR version.

## Storage encryption

- **Factory data at rest: on by default** with "a randomly generated Microsoft-managed key that is uniquely assigned to your data factory". The algorithm is not named on the CMK page.
- **Customer-managed key (CMK)**: Key Vault key, **RSA or RSA-HSM only**. Key Vault needs **Soft Delete** and **Purge Protection**, same Entra tenant and same region as the factory. The factory then uses both its system key and the CMK; losing either denies access.
  - Set it at creation (needs a user-assigned managed identity with Get/Wrap Key/Unwrap Key) or post-creation **only on an empty factory** (no linked services, pipelines or data flows); post-creation does not work with managed VNet factories.
  - **Cannot be removed once enabled.** Omit the key version in the key URI to follow the latest version on rotation (portal only).
- **Linked-service credentials**: encrypted with Microsoft-managed certificates rotated every two years, or kept in Azure Key Vault and fetched at activity run time (preferred).
- **Self-hosted IR (SHIR)**: credentials stored on the SHIR are encrypted with **Windows DPAPI**. Use `New-AzDataFactoryV2LinkedServiceEncryptedCredential` (port 8060, machine-local) so credentials do not flow through the Azure backend.
- ADF, Azure IR and SHIR store no temporary data, cache or logs other than cloud linked-service credentials. Staged-copy blobs live in your storage account and follow its encryption (SSE/CMK), not ADF's.

## Transport encryption

- SHIR command and data channels to Azure: HTTPS/TLS over TCP, outbound 443 to `{datafactory}.{region}.datafactory.azure.net` (older: `*.frontend.clouddatahub.net`) and `*.servicebus.windows.net` (interactive authoring). The doc states "TLS version used is 1.2"; TLS 1.3 is not mentioned.
- Cloud stores: HTTPS/TLS when the store supports it. Azure SQL / Synapse connections require encryption (`encryption` = true in JSON-authored connection strings); use `https` for Azure Storage.
- Oracle: either Oracle Advanced Security (3DES/AES native encryption) or `EncryptionMethod=1` for TLS; prefer TLS and disable conflicting native settings.
- SHIR TLS stack is Windows Schannel; the SHIR's Java-based connectors (Parquet/ORC) use the bundled JRE.
- Optional network layer: IPsec VPN or ExpressRoute between on-premises and Azure; managed VNet + private endpoints for Azure IR.

## Post-quantum status

- No ADF PQC statement on the pages read (2026-12-05).
- SHIR legs follow Schannel: hybrid groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` exist on Windows 11 24H2 / Server 2025 builds with recent updates but are **off by default**. CNG ML-KEM/ML-DSA GA came with KB5068861 (2025-11-11).
- SHIR Java connectors stay classical until a JDK ships hybrid TLS (JEP 527: Candidate, no target release).
- CMK wrapping is RSA only (classical); factory data itself is symmetric-encrypted.

## Actions

1. Move every linked-service secret to Key Vault references; for SHIR inline credentials use `New-AzDataFactoryV2LinkedServiceEncryptedCredential`.
2. Decide on CMK at factory creation (it is irreversible and needs an empty factory later); enable purge protection and track the RSA key in the PQC inventory.
3. Force encryption on every source connection (`encryption`, `https`, Oracle `EncryptionMethod=1`) and prefer private endpoints/ExpressRoute for bulk on-prem legs.
4. On SHIR hosts, patch Windows and enable a hybrid Schannel group at position 0 after testing (see the `windows-server` skill, os plugin).

## Verification gaps

- TLS 1.3 on SHIR/ADF channels and minimum-TLS enforcement: not stated in the data-movement security page as of 2026-12-05.
- At-rest algorithm and staged-copy encryption: not stated.

## Sources

- https://learn.microsoft.com/en-us/azure/data-factory/data-movement-security-considerations (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/data-factory/enable-customer-managed-key (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified in an earlier round, not re-fetched)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified in an earlier round, not re-fetched)
