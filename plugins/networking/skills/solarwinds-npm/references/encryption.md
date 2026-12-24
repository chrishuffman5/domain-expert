# SolarWinds NPM (SolarWinds Platform) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. NPM runs on the SolarWinds Platform (formerly Orion), so platform-level settings apply.

## Storage encryption

- **Database**: NPM data, including stored polling credentials, lives in the SolarWinds Platform SQL Server database. The secure-configuration page does not cover at-rest encryption; SolarWinds publishes a support article on SQL Server Transparent Data Encryption (TDE) for the platform (located, not fetched). TDE is a SQL Server feature: keys and editions follow the `database:sql-server` skill.
- How the platform encrypts stored device credentials (SNMPv3 keys, WMI accounts) is not stated on the page read.
- Protect the main polling engine and APE hosts with BitLocker (see the `os` plugin `windows-server` skill) and secure database backups.

## Transport encryption

- **TLS stack**: Windows SChannel. SolarWinds lists "Server/Client Protocol: TLS 1.2" in its recommended crypto settings and recommends enabling TLS "machine-wide" (IIS Crypto or SChannel registry edits). TLS 1.3 is not addressed on the page read.
- **Web Console (IIS)**: "HTTPS is configured on fresh installations only when a suitable certificate is found on the system", so an install can end up on HTTP. Use a CA-issued certificate, not self-signed; 2048-bit RSA or 256-bit+ ECDSA keys, ECDSA preferred.
- **SQL Server connection**: SSL encryption is "Disabled by default"; enable it per the linked SolarWinds guide.
- **FIPS mode**: "Disabled by default"; FIPS Manager also sets RabbitMQ's two default cipher-suite settings.
- **Agents**: recommended for "secure, encrypted polling over a single port".
- **SWIS API (17778), additional polling engines, RabbitMQ message bus**: TLS settings not stated on the page read beyond the FIPS Manager note.
- **Polling**: SNMPv3 authPriv (AES) encrypts; SNMPv1/v2c is cleartext.

## Post-quantum status

- No SolarWinds PQC statement found. Key exchange follows SChannel; Windows hybrid ML-KEM groups are off by default, so expect classical ECDHE (details in the `os` plugin `windows-server` skill).
- SolarWinds documents no support for enabling the Windows hybrid groups on platform servers; test web console, APE, agents and browsers before turning them on.

## Actions

1. Confirm the Web Console is on HTTPS with a CA-issued ECDSA or 2048-bit+ RSA certificate.
2. Enable SSL on the SQL Server connection and consider TDE for the database.
3. Enforce TLS 1.2+ machine-wide on every platform server; disable TLS 1.0/1.1 with SChannel settings.
4. Use agents or SNMPv3 authPriv instead of cleartext SNMP.
5. Enable FIPS mode where policy requires it, using FIPS Manager.

## Verification gaps

- At-rest encryption of stored credentials (algorithm, key location): not stated on the secure-configuration page (2026-12-05).
- TLS 1.3 support and SWIS (17778) TLS configuration: not stated.
- The THWACK community is a forum and is not cited.

## Sources

- https://documentation.solarwinds.com/en/success_center/orionplatform/content/core-secure-configuration.htm (fetched 2026-12-05)
- https://documentation.solarwinds.com/en/success_center/orionplatform/content/core-encrypt-database-connections-with-ssl.htm (located via search 2026-12-05, not fetched)
- https://support.solarwinds.com/SuccessCenter/s/article/Transparent-Data-Encryption-TDE-for-NPM?language=en_US (located via search 2026-12-05, not fetched)
- https://documentation.solarwinds.com/en/success_center/orionplatform/content/core-solarwinds-port-requirements.htm (located via search 2026-12-05, not fetched)
