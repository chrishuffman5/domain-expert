# Synapse Pipelines Encryption and Post-Quantum Status

> Baseline from Microsoft Learn documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running workspace.

Read this for: workspace at-rest encryption and double encryption with CMK, integration runtime credential protection, data-movement TLS, Schannel hybrid ML-KEM on Self-hosted IR hosts.

## Storage encryption

- **Default**: Azure Storage and disks under the workspace are encrypted at rest with platform-managed keys (first layer).
- **Double encryption with a customer-managed key**: a second layer with a Key Vault key covering SQL pools (dedicated and serverless), Data Explorer pools, Spark pools, and **integration runtimes, pipelines and datasets**.
  - Must be chosen **at workspace creation**; the double-encryption setting cannot be changed later (the key itself can be rotated/changed).
  - Key Vault in the same region with purge protection; keys RSA 2048/3072 or RSA-HSM (EC, EC-HSM, oct-HSM not supported).
  - Workspace stays "Pending" until its managed identity is granted key access and activation succeeds (unless a user-assigned identity is used).
- **Credentials**: cloud-side linked-service credentials are encrypted with Microsoft-managed certificates rotated every two years; on a Self-hosted IR they are encrypted with Windows DPAPI and stored locally. Prefer Azure Key Vault references so credentials are fetched at activity runtime.

## Transport encryption

- Data movement to cloud stores uses HTTPS/TLS when the store supports it; the Learn page states the TLS version used is **1.2**.
- Self-hosted IR to the service: HTTPS/TLS over TCP. IR to on-prem stores: depends on the connector (for example Oracle `EncryptionMethod=1`); Azure SQL/Synapse SQL connections always require TLS.
- The Self-hosted IR is Windows, so its TLS is **Schannel**; hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are off by default on Windows 11 24H2 / Server 2025 and later.
- Use managed VNet + managed private endpoints to keep Azure-side legs off the public internet.

## Post-quantum status

- Neither the workspace-encryption nor the data-movement security page mentions PQC (checked 2026-12-05). Azure IR is Microsoft-operated; no Synapse statement on hybrid TLS for it.
- Key Vault CMK for Synapse is RSA only (no PQC key types); symmetric at-rest layers are not a quantum priority.
- SHIR legs carrying bulk on-prem data are the harvest-now-decrypt-later exposure. See the PQC section in `SKILL.md`.

## Actions

1. Decide on double encryption (CMK) before creating the workspace; it cannot be added later.
2. Store linked-service secrets in Key Vault; avoid inline credentials.
3. On SHIR hosts (Server 2025 / Win11 24H2+), patch and enable `x25519_mlkem768` first in the Schannel group order, classical groups after.
4. Require TLS on every source/target connector, and use managed private endpoints for Azure legs.

## Verification gaps

- Algorithm of platform-managed at-rest encryption and TLS version for SHIR-to-service: not stated on these pages as of 2026-12-05.

## Sources

- https://learn.microsoft.com/azure/synapse-analytics/security/workspaces-encryption (fetched 2026-12-05)
- https://learn.microsoft.com/azure/data-factory/data-movement-security-considerations (applies to Synapse; fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified working 2026-12-05 by an earlier round)
- https://learn.microsoft.com/azure/synapse-analytics/guidance/security-white-paper-data-protection (located via search 2026-12-05, not fetched)
