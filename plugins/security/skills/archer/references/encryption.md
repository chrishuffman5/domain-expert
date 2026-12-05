# Archer Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Archer SaaS:** Archer's SaaS security terms say data at rest is encrypted "using current industry standard encryption techniques, ciphers, and strengths", at no less than 256-bit (or equivalent) for Client Content. Algorithm, key custody, hosting provider and BYOK are not named.
- **Field encryption (on-premises and SaaS platform feature):** off until enabled per instance in Archer Control Panel, then per field with **Encrypt Field Data**. Covers Attachment, Date, IP Address, Image, Numeric and Text fields; encrypted files go to an `Encrypted` folder in the file repository.
  - Trade-offs: no global search, calculated fields cannot reference encrypted fields, advanced search only Equals/Does Not Equal, no offline sync.
  - Keys: a key must be present on every Web and Services server or encrypted data shows blank.
  - HSM option: Thales nShield only (OCS-protected keys), configured in Control Panel > Installation Settings > General > Hardware Security Module; keys are generated in Admin > Encryption > Field Encryption > Key Management, and Archer stores an X509Certificate2 in the database.
- **Database and files:** Archer documents no TDE of its own; encrypt SQL Server with TDE (see the `database:sql-server` skill) and the file repository volume with BitLocker or storage-level encryption.

## Transport encryption

- **Web tier (on-premises):** IIS on Windows, so TLS is SChannel. Archer's Host Hardening guide requires TLS 1.2 only: SSL 2.0/3.0, TLS 1.0/1.1, PCT 1.0 disabled; DES, 3DES, RC2, RC4, NULL and MD5 disabled; AES-128/256 enabled; `SchUseStrongCrypto` and `SystemDefaultTlsVersions` set to `1` for .NET. TLS 1.3 is not mentioned.
- The guide notes removing CBC suites adds security but drops some older clients.
- **SQL Server:** the guide only says SQL servers and clients should be on TLS 1.2-capable patch levels; it gives no Force Encryption or connection-string settings. Use the `database:sql-server` skill for that.
- **SaaS:** encrypted transfer is promised; protocol versions are not stated.

## Post-quantum status

- No Archer PQC statement found in the SaaS security terms or Help Center pages read (2026-12-05).
- On-premises, PQ key exchange is decided by Windows SChannel (hybrid groups are off by default; see the `os:windows-server` and `database:sql-server` skills) and SQL Server's TLS. Archer's own SChannel hardening is TLS 1.2-only, which excludes hybrid ML-KEM (a TLS 1.3 feature) until TLS 1.3 is allowed.
- Field encryption and SaaS storage use 256-bit-class symmetric crypto, which is not Shor-exposed.

## Actions

1. Apply the Host Hardening SChannel baseline on every Archer web and services server; plan TLS 1.3 enablement (prerequisite for any hybrid PQ key exchange) and test clients first.
2. Enable field encryption for regulated fields, and use the nShield HSM where keys must not sit on servers.
3. Enable SQL Server TDE and encrypted SQL connections for the Archer instance and configuration databases.
4. SaaS customers: get the at-rest algorithm, key custody, BYOK and TLS versions from Archer in writing.

## Verification gaps

- Field-encryption cipher not stated on the Help Center pages read (2026-12-05).
- SaaS hosting provider, key management system, BYOK and TLS versions: not stated in the SaaS security terms (2026-12-05).
- The SQL Server Communication help page requires login and was not read.
- The "SaaS Security and Trust" community article failed to load.

## Sources

- https://help.archerirm.cloud/platform_2025_04/en-us/content/platform/securityconfiguration/host_hardening.htm (fetched 2026-12-05)
- https://help.archerirm.cloud/platform_2024_09/en-us/content/platform/fields/fld_data_encrypting.htm (fetched 2026-12-05)
- https://help.archerirm.cloud/platform_2024_11/en-us/content/platform/installation/keystore_configuring.htm (fetched 2026-12-05)
- https://www.archerirm.com/wp-content/uploads/2026/07/4d99d5_150b30d5bb4046f696c990534aee2db9.pdf (Archer SaaS security terms; fetched 2026-12-05)
- https://community.archerirm.com/hc/en-us/articles/52609946232339-SaaS-Security-and-Trust (located via search 2026-12-05, fetch failed)
