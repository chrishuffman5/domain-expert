# Microsoft 365 Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the tenant. Exchange Online mail-flow TLS, DANE and on-prem detail: the `exchange` skill, `references/encryption.md`.

## Storage encryption

- **Baseline, always on**: "Your Microsoft 365 data is always encrypted at rest using BitLocker and Distributed Key Manager (DKM)." Windows 365 Cloud PC disks use Azure Storage server-side encryption. Microsoft-managed keys; no tenant setting.
- **Customer Key** (Purview) adds application-layer root keys you control, through data encryption policies (DEPs):
  - Mailbox DEPs: Exchange user, shared, group and public folder mailboxes (max 50 active per tenant, one per mailbox).
  - SharePoint/OneDrive DEP: site content, including Teams files.
  - Multi-workload DEP: Teams chat/media and meeting recordings, other Exchange data, Microsoft 365 Copilot interactions, Windows 365 Enterprise Cloud PCs, EDM data and sensitivity-label configuration. Not covered: Teams Live Events, Viva Engage, Planner.
  - Revoking your keys deletes the Microsoft availability key: cryptographic deletion of the tenant data. Per-mailbox licensing applies.
  - Microsoft still uses the keys for eDiscovery, anti-malware, anti-spam and search indexing.
- **Content-level**: sensitivity labels with encryption and Purview Message Encryption (Azure RMS, RSA key wrapping) protect files and mail independently of storage.

## Transport encryption

- Exchange Online: opportunistic TLS by default (plaintext if the partner has no TLS); TLS 1.0/1.1 deprecated in Office 365; EXO server-to-server always TLS 1.2. Forced TLS needs connectors in both directions.
- Outbound SMTP DANE validation is on by default with no opt-out; inbound DANE (`Enable-DnssecForVerifiedDomain`, `Enable-SmtpDaneInbound`) is opt-in. Inbound MTA-STS needs your own published policy.
- Web, Graph and admin endpoints are HTTPS; client-leg TLS depends on the client OS/browser stack (Windows SChannel, Edge/Chrome).

## Post-quantum status

- No tenant PQC setting; PQ depends on Microsoft's service endpoints. The Exchange Online TLS page does not mention PQC; Microsoft targets PQC across products and services by 2029.
- Windows SChannel hybrid groups are off by default; Edge and Chrome offer hybrids by default.
- RMS/Purview Message Encryption and sensitivity-label encryption use RSA key wrapping: long-retention labelled content is harvest-now-decrypt-later exposed.

## Actions

1. Enable inbound DNSSEC + DANE and publish MTA-STS for every accepted domain.
2. Use forced-TLS connectors for regulated partners.
3. Decide on Customer Key (and its key-revocation runbook) for regulated data.
4. Test endpoints rather than assume PQ: `openssl s_client -starttls smtp -connect <tenant>.mail.protection.outlook.com:25 -groups X25519MLKEM768`.

## Verification gaps

- SharePoint/Teams/Graph TLS versions and any hybrid ML-KEM on Microsoft 365 HTTPS endpoints: not stated on the pages read as of 2026-12-05.
- Customer Key vault/HSM requirements are on the setup page (not fetched).

## Sources

- https://learn.microsoft.com/en-us/purview/customer-key-overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/purview/exchange-online-uses-tls-to-secure-email-connections (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/exchange/security-and-compliance/how-dane-secures-email (fetched 2026-12-05)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04 by an earlier agent)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04 by an earlier agent)
