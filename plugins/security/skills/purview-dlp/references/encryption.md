# Microsoft Purview DLP / Information Protection Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (plus sibling-skill pages fetched 2026-12-04/05). Documentation baseline, not a runtime audit: verify against your tenant. DLP itself only inspects and blocks; encryption comes from sensitivity labels / Azure Rights Management (Azure RMS) and from Microsoft 365 service encryption.

## Storage encryption

- **Label/RMS-protected content:** each document or email gets its own AES content key (AES-128 and AES-256 supported). The Purview Information Protection client uses AES-256 for generic (`.pfile`), PDF/`.ppdf` and native text/image protection; Microsoft 365 Apps default to AES256-CBC since October 2023 (see `defender-o365` encryption reference).
- **Key hierarchy:** the content key is encrypted with the tenant root key, an **RSA-2048** key; use licenses re-encrypt it to the user's RSA public key. Certificate signing uses SHA-256. RSA-1024 appears only for AD RMS migrations from Cryptographic Mode 1 and archived on-prem keys.
- **Tenant root key location:** Microsoft-managed (inside Microsoft online services) or **BYOK** in Azure Key Vault HSMs, non-exportable. Only BYOK tenants can change the tenant key. **Double Key Encryption (DKE)** adds a second customer-held key outside Microsoft; it is still RSA-based (see SKILL.md PQC section).
- **Client side:** licenses and certificates on Windows devices are encrypted with the device private key, protected by DPAPI.
- **DLP data in the service** (policy matches, Activity Explorer, endpoint evidence): stored in Microsoft 365 and assumed covered by Microsoft 365 service encryption [UNVERIFIED for these stores]; Customer Key options are in the `defender-o365` and `azure-key-vault` skills. Endpoint DLP evidence copied to your Azure Storage follows that account's encryption.
- Content stays encrypted when it leaves the tenant: protection travels with the file.

## Transport encryption

- RMS key exchange from mobile devices uses TLS (vendor page); versions and ciphers are not stated for Windows clients, the RMS connector, or email consumption.
- Microsoft 365 service endpoints follow Microsoft 365 TLS policy (TLS 1.0 and 1.1 deprecated in Office 365), documented in the `defender-o365` encryption reference.
- Endpoint DLP inspects in the OS/browser before TLS; Windows SChannel hybrid ML-KEM groups are off by default (see `windows-client`).
- Exchange mail carrying OME/RMS-protected messages uses EXO opportunistic TLS by default; the RMS payload remains encrypted even if SMTP TLS fails.

## Post-quantum status

- No PQC in Azure RMS / Purview Information Protection as of 2026-12-05: AES content keys are wrapped by RSA-2048, and Key Vault has no PQC key types.
- Microsoft's company-wide PQC goal for its products and services is 2029.
- Protected files that leave the tenant are harvest-now-decrypt-later exposed through the RSA wrap. See SKILL.md PQC section.

## Actions

1. Keep AES-256 for all labels and clients; find any AD RMS Cryptographic Mode 1 / RSA-1024 archived keys and plan re-protection.
2. Rank long-retention label-encrypted content as HNDL exposure; plan to re-protect it when Microsoft ships PQC wrapping.
3. Use BYOK (Key Vault HSM) or DKE only for custody and compliance needs; do not present them as quantum-resistant.
4. Enable Customer Key for regulated workloads if you need customer control of Microsoft 365 service encryption.
5. Test SChannel hybrid groups on pilot Windows devices before enabling them fleet-wide.

## Verification gaps

- TLS versions/ciphers for RMS client and connector traffic: not stated on the RMS page as of 2026-12-05.
- Whether Customer Key covers Activity Explorer and endpoint DLP evidence stores: not stated in pages read.
- Policy signature algorithm beyond SHA-256 certificate signing: not stated.

## Sources

- https://learn.microsoft.com/purview/rights-management-how-does-it-work (fetched 2026-12-05)
- https://learn.microsoft.com/purview/rights-management-byok (located via search 2026-12-04, not fetched)
- https://learn.microsoft.com/en-us/purview/encryption (fetched 2026-12-05 by the defender-o365 batch)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel hybrid groups; current replacement for the retired tls-supported-groups page)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04)
