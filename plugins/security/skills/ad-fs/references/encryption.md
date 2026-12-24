# AD FS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify on the farm (`Get-AdfsCertificate`, `Get-AdfsProperties`, `Get-TlsEccCurve`).

Windows SChannel detail (TLS versions, PQ groups, enabling them) lives in the `ad-ds` skill's `references/encryption.md`; this file covers what AD FS adds.

## Storage encryption

- **Configuration database**: Windows Internal Database (WID) or SQL Server. Neither is encrypted by AD FS; use BitLocker on farm volumes and, for SQL, TDE (see the `sql-server` skill).
- **Token-signing and token-encryption private keys** (AD FS-generated, auto-rollover): stored encrypted by AD FS; the symmetric keys that protect them live in the **Distributed Key Manager (DKM) container in Active Directory**. Anyone who can read DKM key material can decrypt those private keys and mint tokens for every relying party (RP).
- **CVE-2026-56155 / KB5121391**: loose DKM container ACLs. July 14, 2026 update detects them (opt-in fix); from the **October 13, 2026** update AD FS remediates automatically (inheritance disabled; only Domain Admins, Enterprise Admins, SYSTEM, and the AD FS service account keep access). Opt-out registry value `RemediateDkmAcl = 0` is not recommended. Events: 1133 secure, 1135 fixed (save old SDDL), 1136 failed (see 510), 1137 service account lacks ownership (common in farms that began on 2012/2012 R2).
- **SSL/service-communication certificate** and any manually managed signing certificates: machine certificate store private keys (CNG/CSP, or HSM via its provider).
- Backups (Rapid Restore tool output, WID/SQL backups) contain the encrypted keys and DKM-protected material: treat as tier 0.

## Transport encryption

- **Federation service (443) and WAP**: HTTP.sys over SChannel; TLS versions and groups are the OS's (TLS 1.3 on Windows Server 2022+; hybrid ML-KEM groups on Server 2025 with KB5099536, off by default; see `ad-ds`).
- **Certificate authentication** (49443, or TLS client auth on 443 with alternate hostname binding): mTLS on the same stack.
- **WAP to AD FS**: proxy trust certificate (mTLS).
- **Assertions**: SAML/JWT signed with RSA (rsa-sha256 recommended; remove SHA-1). Encrypted SAML assertions use RSA key transport to the RP's encryption certificate.
- **Back end**: AD DS over Kerberos/LDAP (see `ad-ds`); SQL Server connection encryption is configured in SQL Server, not AD FS.
- A load balancer that terminates TLS decides the client-leg protocol and groups.

## Post-quantum status

- Token signing and assertion encryption are RSA only; no ML-DSA token signing, ML-DSA SAML, or RFC 9964 JWT support documented as of 2026-12-05.
- Client TLS can use hybrid `x25519_mlkem768` only on Windows Server 2025 farms/WAP with groups enabled, or on a PQ-capable front-end load balancer.
- Full detail: `references/pqc-security.md`.

## Actions

1. Install the October 13, 2026 (or later) security update on every AD FS server and confirm events 1133/1135 for the DKM container; never leave DKM readable beyond the four principals above.
2. Encrypt farm volumes and backups; restrict who can read the configuration database.
3. Enforce rsa-sha256 on every RP trust and keep auto-rollover with metadata-based RP trust.
4. Enable hybrid groups on Server 2025 AD FS/WAP or on the terminating load balancer; require TLS 1.2+.
5. Plan migration of RPs to Entra ID (see the `entra-id` skill).

## Verification gaps

- DKM key algorithm and the encryption algorithm for private keys in the configuration database: not stated in KB5121391 as of 2026-12-05.
- No AD FS-specific statement that SChannel hybrid groups apply to AD FS endpoints (inferred from HTTP.sys/SChannel).

## Sources

- https://support.microsoft.com/help/5121391 (CVE-2026-56155 AD FS DKM container ACL hardening; fetched 2026-12-05)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/windows-tls-1-3-and-post-quantum-crypto-faq/4556389 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://learn.microsoft.com/en-IN/windows-server/identity/ad-fs/operations/ad-fs-rapid-restore-tool (located via search 2026-12-05, not fetched)
