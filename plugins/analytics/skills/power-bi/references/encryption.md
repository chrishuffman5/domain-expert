# Power BI Encryption and Post-Quantum Status

> Baseline from Microsoft Learn documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant, capacity type and gateway/Report Server versions.

## Storage encryption

- **Default:** all data persisted by Power BI is encrypted with Microsoft-managed keys: metadata in Azure SQL (TDE), artifacts in Azure Blob Storage (Azure Storage encryption). Data in memory during processing is not encrypted.
- **BYOK (Premium capacity):** RSA or RSA-HSM **4096-bit** keys in Azure Key Vault, assigned per Premium capacity; grant the Power BI service principal (`Microsoft.Azure.AnalysisServices`, GUID `00000009-0000-0000-c000-000000000000`) Wrap/Unwrap Key; enable soft delete.
  - Covers **imported semantic models only**. Not covered: Analysis Services live connections, push/streaming models, metrics, uploaded CSV/Excel files (use Customer Key for SharePoint/OneDrive Excel).
  - Cmdlets: `Add-PowerBIEncryptionKey`, `Set-PowerBICapacityEncryptionKey`, `Switch-PowerBIEncryptionKey` (rotation), `Get-PowerBIWorkspaceEncryptionStatus`.
  - **Irreversible:** BYOK cannot be disabled once enabled; `-Default` cannot be undone. Revoking Key Vault access makes data unreadable within 30 minutes.
  - Fabric F-SKU applicability is not stated on the BYOK page.
- **Cloud data-source credentials:** "standard product-wide credential storage" (no algorithm stated).
- **On-premises data gateway credentials:** the Recovery Key derives an AES key plus an RSA key pair, stored in a machine- and service-account-bound encrypted file. Credentials are RSA-encrypted in the browser, decrypted by the gateway and re-encrypted with AES; the service never sees them in clear. Key sizes not stated.
- **Dataflows:** always encrypted on the file system; a customer key double-encrypts SQL-stored data.

## Transport encryption

- **Service:** TLS 1.2 or above required for all incoming HTTP; TLS 1.1 and lower rejected. TLS 1.3 not mentioned in the white paper.
- **Data sources:** HTTPS for all data Power BI requests, except where the customer's source does not support it.
- **Gateway to service:** outbound only, AMQP 1.0 over TLS (443, 5671-5672, 9350-9354; preferred) or WebSockets over HTTPS on 443 (can be forced).
- **Gateway to on-prem sources and Report Server:** Windows hosts using SChannel; enforce encrypted connections to SQL Server/Oracle/etc. (see the `sql-server` and `windows-server` skills).

## Post-quantum status

- The Power BI security white paper does not mention PQC (fetched 2026-12-05).
- Gateway and Report Server hosts use SChannel, whose ML-KEM hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are off by default; Windows CNG ML-KEM/ML-DSA went GA with KB5068861 (2025-11-11).
- BYOK keys are RSA-4096 (quantum-vulnerable wrapping); no PQ key option documented.

## Actions

1. Decide on BYOK before enabling it (irreversible); use RSA-HSM 4096 keys with soft delete and monitor Key Vault access.
2. Keep the gateway Recovery Key in a vault; it protects all stored on-prem credentials.
3. Enforce encrypted connections on every gateway-to-source leg; this is the main harvest-now-decrypt-later exposure for on-prem data.
4. Test SChannel hybrid groups on gateway/Report Server hosts before enabling system-wide (see the `windows-server` skill).
5. Test service endpoints rather than assuming: `openssl s_client -connect app.powerbi.com:443 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- TLS 1.3 support on the service, Fabric F-SKU BYOK, gateway RSA/AES key sizes, Power BI Report Server TLS defaults: not stated on the pages read as of 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/power-bi/guidance/white-paper-powerbi-security (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/power-bi/enterprise/service-encryption-byok (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified repo-wide 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified repo-wide 2026-12-05)
- https://learn.microsoft.com/en-us/fabric/security/power-bi-security (located via search 2026-12-05, not fetched)
