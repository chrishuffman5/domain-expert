# Azure Blob Storage Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the storage account's actual configuration.

## Storage encryption

- **Always on, cannot be disabled:** Azure Storage encryption covers every account, transparently, at no cost. Uploaded objects use **AES-256-GCM**; the service is FIPS 140-2 compliant.
- **Microsoft-managed keys** are the default for new accounts and are rotated by Microsoft.
- **Customer-managed keys (CMK):** key in Azure Key Vault or Key Vault Managed HSM (soft delete and purge protection required). Key type **RSA or RSA-HSM, 2048/3072/4096 bits**. Azure Storage wraps the account encryption key with the CMK (`wrapkey`/`unwrapkey` permissions). The wrap algorithm is not named on the CMK page. This RSA wrap is the Shor-exposed link in the key hierarchy; Key Vault offers no PQC key type for it.
- CMK rotation: omit the key version for automatic updates (Storage polls once a day; wait 24 hours before disabling the old version). Rotate at least every two years. Rotation is not logged to Azure Monitor for Storage.
- **Encryption scopes:** per-container or per-blob keys (Microsoft- or customer-managed) for tenant isolation inside one account.
- **Customer-provided keys (CPK):** Blob only; the key rides on each request, protected only by TLS.
- **Infrastructure encryption:** optional second layer with a different algorithm and Microsoft-managed key (algorithm not named).
- **Client-side encryption:** use v2 (AES-GCM). v1 (AES-CBC) has a known vulnerability; migrate and re-encrypt. Table storage supports only v1.

## Transport encryption

- Azure Storage supports **TLS 1.2 and 1.3**. TLS 1.3 cannot be enforced as the minimum; recommended minimum is TLS 1.2.
- Microsoft announced that Blob Storage stops supporting TLS 1.0 and 1.1 on 2026-02-03, making TLS 1.2 the floor. Portal-created accounts set minimum TLS 1.2; PowerShell, CLI and ARM leave `MinimumTlsVersion` unset. The configuration article still says unset accepts TLS 1.0+, so set it explicitly.
- Require HTTPS ("secure transfer required"; existing skill guidance). NFS 3.0 and SFTP endpoints have their own transport rules (see `best-practices.md`).
- Client TLS stacks: .NET on Windows uses SChannel; AzCopy uses Go `crypto/tls`; Python/CLI use OpenSSL. Geo-replication transport is Microsoft-internal and undocumented here.

## Post-quantum status

- No Azure Storage PQC statement. Clients that offer hybrid ML-KEM may negotiate it only if the endpoint offers it; test before claiming.
- AzCopy (Go 1.25) offers hybrid ML-KEM; SChannel hybrid groups are off by default.
- CMK wrapping stays RSA (2048 to 4096). At-rest AES-256 is not quantum-vulnerable.
- Details and verification: `pqc-security.md`.

## Actions

1. Set `MinimumTlsVersion` to TLS1_2 explicitly on every account.
2. Disallow CPK for long-lived data; use CMK or encryption scopes.
3. Use CMK with automatic version updates and a rotation policy; prefer RSA 3072/4096 for new keys.
4. Migrate any client-side encryption v1 data to v2 (AES-GCM).
5. Enable infrastructure encryption for regulated data that requires double encryption.
6. Test the endpoint with a hybrid-capable client before relying on PQ protection.

## Verification gaps

- The CMK wrap algorithm (RSA-OAEP variant) and the infrastructure-encryption algorithm are not named on the pages fetched.

## Sources

- https://learn.microsoft.com/en-us/azure/storage/common/storage-service-encryption (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/storage/common/customer-managed-keys-overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-minimum-version (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-migrate-to-tls2 (MicrosoftDocs/azure-docs, read 2026-12-25)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (confirmed by the orchestrator 2026-12-05, not fetched here)
- https://github.com/Azure/azure-storage-azcopy/blob/main/go.mod (checked by the PQC pass 2026-12-05)
