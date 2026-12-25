# Exchange Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Exchange Online**: mailbox data is always encrypted at rest with BitLocker and Distributed Key Manager (DKM), Microsoft-managed.
- **Customer Key** (Microsoft Purview) adds an application-layer key you control via data encryption policies (DEPs): mailbox DEPs (user, shared, group, public folder mailboxes; up to 50 active per tenant, one per mailbox) and a multi-workload DEP. Revoking your keys deletes the Microsoft-held availability key, cryptographically deleting the data. Licensing is per mailbox (see the setup prerequisites).
- Customer Key covers cloud data only, never on-premises mailboxes.
- **Exchange Server (on-premises)**: the pages read do not describe database (EDB) or log encryption by Exchange; plan volume encryption (BitLocker) for databases, logs and backups.
- **Message-level**: TLS encrypts the connection, not the message. For content that must stay encrypted at rest and across hops, use Purview Message Encryption or S/MIME (RSA key transport today).

## Transport encryption

- **On-premises TLS comes from Windows SChannel.** TLS 1.2 since 2013 CU19 / 2016 CU8, default on 2019. TLS 1.0/1.1 disabled by default on 2019 (not on 2016/2013).
- **TLS 1.3**: Exchange 2019 CU15 and SE RTM on Windows Server 2022/2025, **except SMTP**. Exchange SE CU1 (2026-12-10) covers all protocols **including SMTP**, on by default on Windows Server 2022+; an upgrade does not change existing TLS settings. TLS 1.3 suites: `TLS_AES_256_GCM_SHA384`, `TLS_AES_128_GCM_SHA256`.
- .NET: set `SystemDefaultTlsVersions` and `SchUseStrongCrypto` = 1 (both registry paths); preconfigured only on new 2019 CU14+ installs. Affects outgoing connections only.
- Microsoft's TLS guide sets `NistP384`, then `NistP256` as ECC curve order and disables `curve25519` for FIPS mode; review this before enabling hybrid groups, which change the same system-wide list.
- **Exchange Online**: opportunistic TLS by default (falls back to plaintext if the peer has no TLS); EXO-to-EXO always TLS 1.2; TLS 1.0/1.1 deprecated. Forced TLS needs connectors in both directions. Hybrid on-prem servers authenticate with your certificate.
- **DANE**: EXO outbound DANE validation is on by default, no opt-out. Inbound DANE is opt-in: `Enable-DnssecForVerifiedDomain`, then `Enable-SmtpDaneInbound` (TLSA 3 1 1; not for onmicrosoft.com).
- **MTA-STS**: inbound needs your own published policy (testing, then enforce). EXO outbound MTA-STS validation is not documented on the DANE page.

## Post-quantum status

- No Exchange PQC setting. SChannel hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are off by default and TLS 1.3 only, so on-prem SMTP stays classical on 2019 CU15 and SE RTM (no TLS 1.3 there). SE CU1 adds TLS 1.3 for SMTP; hybrid negotiation on it is not documented [UNVERIFIED]. Windows-side setup: `windows-server` skill (os plugin).
- Exchange Online TLS docs do not mention PQC; Microsoft targets PQC across products by 2029.
- S/MIME and Purview Message Encryption use classical RSA key wrapping: long-retention encrypted mail is harvest-now-decrypt-later exposed.

## Actions

1. EXO: enable inbound DNSSEC + DANE and publish MTA-STS; use forced-TLS connectors for regulated partners.
2. On-prem: disable TLS 1.0/1.1, move to Exchange SE CU1 on Windows Server 2022/2025, keep the hybrid connector TLS-enforced.
3. Volume-encrypt EDB/log volumes and backups; consider Customer Key for EXO.
4. Pilot SChannel hybrid groups on a test server before production; on SMTP-facing roles expect a benefit only from SE CU1, and only after a test shows it.

## Verification gaps

- On-prem Exchange at-rest guidance not on the pages read as of 2026-12-05.
- EXO TLS 1.3 support and outbound MTA-STS enforcement not stated on the pages read.
- Customer Key key-vault/HSM details are on a separate setup page (not fetched).

## Sources

- https://techcommunity.microsoft.com/blog/exchange/released-exchange-subscription-edition-se-cumulative-update-1/4581076 (fetched 2026-12-25)
- https://learn.microsoft.com/en-us/exchange/plan-and-deploy/post-installation-tasks/security-best-practices/exchange-tls-configuration (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/purview/exchange-online-uses-tls-to-secure-email-connections (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/exchange/security-and-compliance/how-dane-secures-email (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/purview/customer-key-overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04 by an earlier agent)
- https://microsoft.com/en-us/security/blog/2026/06/30/microsoft-advances-quantum-safe-security-as-the-risk-timeline-shifts (fetched 2026-12-04 by an earlier agent)
