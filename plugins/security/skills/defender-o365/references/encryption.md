# Microsoft Defender for Office 365 Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04 and 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant. MDO filters mail inside Exchange Online (EXO), so mail storage and SMTP transport are EXO's; MDO adds its own metadata stores.

## Storage encryption

- **Mailbox content (EXO):** Microsoft-managed encryption at rest with BitLocker volume encryption in Microsoft data centers and the Distributed Key Manager (DKM). Microsoft 365 also offers customer-controlled **Customer Key** (Purview service encryption) built on Azure.
- **Microsoft Purview Information Protection / Message Encryption:** AES256-CBC has been the default for Microsoft 365 Apps documents and emails since October 2023. Key wrapping uses the Azure Rights Management service (see `purview-dlp`).
- **MDO-held data** (quarantine, submissions, alerts, Explorer, AIR, campaigns): retained 30 days by default; quarantine max 30 days; alert metadata and aggregated reports 90 days; Action Center 180 days; AIR investigation metadata 60 days; attack simulation training 18 months.
- At-rest algorithm and CMK coverage for MDO's own stores (quarantine, detonation artifacts, Explorer): not stated in the retention page.

## Transport encryption

- **Between EXO servers** in Microsoft data centers: always TLS 1.2.
- **To/from other organizations:** opportunistic TLS by default. EXO tries the most secure TLS version first, then falls back; if the partner has no TLS, mail is sent **unencrypted** by default.
- **Between Microsoft 365 customers:** TLS with forward secrecy.
- **TLS 1.0 and 1.1** are deprecated in Office 365 and Office 365 GCC.
- **Forced TLS:** configure connectors that require TLS (separate connectors for inbound and outbound), optionally with partner certificate authentication.
- **EXO certificate:** `mail.protection.outlook.com`, DigiCert-issued, 2048-bit key; it changes from time to time, so partners should not pin it.
- **Safe Links / portal / Graph:** HTTPS to Microsoft endpoints; TLS details not stated in pages read.

## Post-quantum status

- EXO TLS documentation mentions neither PQC nor TLS 1.3 as of 2026-12-05. Key-exchange groups for SMTP cannot be configured by the tenant.
- Microsoft's company-wide goal for PQC across its products and services is 2029.
- Message Encryption key wrapping and DKIM signatures are classical RSA, so they are harvest-now-decrypt-later or forgery-later exposed. See SKILL.md for MX probing commands.

## Actions

1. Create TLS-required connectors for every partner that exchanges sensitive mail; default opportunistic TLS falls back to plaintext.
2. Publish MTA-STS (and DANE where supported) for your domains so TLS cannot be stripped; see `email-security`.
3. Evaluate Customer Key for mailboxes holding regulated data, with keys in Key Vault Premium or Managed HSM.
4. Probe what your inbound MX negotiates: `openssl s_client -starttls smtp -connect <tenant>.mail.protection.outlook.com:25 -groups X25519MLKEM768`.
5. Keep DKIM keys at 2048-bit and rotate selectors.

## Verification gaps

- TLS 1.3 support and cipher suite list for EXO SMTP: not stated on the TLS page (Microsoft points to "Technical reference details about encryption", not read).
- At-rest algorithm and Customer Key coverage for MDO-specific stores: not stated in pages read as of 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/purview/exchange-online-uses-tls-to-secure-email-connections (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/purview/encryption (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/defender-office-365/mdo-data-retention (fetched 2026-12-05)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04)
