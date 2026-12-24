# Symantec DLP (Broadcom) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (pages read: DLP 16.1, 25.1, 26.1).

## Storage encryption

- Incident data: the DLP application (not Oracle) encrypts the sensitive incident BLOBs: `MessageLob.networkOriginalMessage`, `MessageComponentLob.uncrackedcomponent` and `MessageComponentLob.crackedcomponent` (matches, original message, attachments). "Oracle encryption functionality is not used." With external storage, incident data is stored encrypted on disk outside Oracle. Algorithm not stated in the KB.
- Key hierarchy (25.1): a root (bootstrap) key encrypts the primary key and the Oracle database password; the primary key encrypts the keys in the `CryptographicKey` table. Root/primary key files are `CryptoMasterKey.properties` and `EncryptedPropertiesFilesEncryptionKey.key` in the Enforce `Protect/config` directory. Default: local files on the Enforce Server.
- HSM option (25.1): Thales Luna Network HSM holds the root key, managed with `HsmCli` (`-enable`, `-migrate`, `-rotate`, ...); `Hsm.properties` configures it.
- Whole database: Oracle TDE (tablespace-level, `_TABLESPACE_ENCRYPTION_DEFAULT_ALGORITHM = 'AES256'`, file keystore under `WALLET_ROOT`) is documented for 26.1 and configured entirely on the Oracle side. Its examples use the default password "protect": change it.

## Transport encryption

- Servers (Enforce, detection servers) use "FIPS-equivalent strong cryptography irrespective of the FIPS mode"; FIPS mode swaps in a FIPS 140-3 validated library instead of the standard Java crypto library, for all detection channels except Network Discover. All servers must use the same mode.
- DLP Agents use FIPS 140-2 validated libraries by default on all endpoint OSes; Endpoint Prevent installed in FIPS mode needs no extra agent configuration.
- Enforce-to-detection-server and Enforce web console certificates: defaults are generated/self-signed; replace them (see SKILL.md and the server security/SSL page).
- TLS versions per release and how to disable SSLv3/TLS 1.0/1.1 are covered by Broadcom KB 162212 (not readable on 2026-12-05) [UNVERIFIED].
- Network Prevent for Web/Email inherit the TLS of the ICAP proxy and MTAs around them.

## Post-quantum status

- No Broadcom PQC statement for DLP found (techdocs/knowledge searched 2026-12-05). Hybrid ML-KEM is not documented for any DLP channel; PQ posture comes from the surrounding proxy, MTA and Java/OS TLS stacks. See SKILL.md PQC section.

## Actions

1. Move the root key into a Thales Luna HSM (25.1+) or at minimum back up and lock down `CryptoMasterKey.properties`/`EncryptedPropertiesFilesEncryptionKey.key` separately from DB backups.
2. Enable Oracle TDE (AES256) with a non-default keystore password, and encrypt external incident storage volumes.
3. Replace default self-signed Enforce and detection-server certificates; disable TLS below 1.2 on every component.
4. Enable FIPS mode only where mandated (all servers together); otherwise keep default strong crypto.

## Verification gaps

- Incident encryption algorithm, TLS versions/TLS 1.3 per release, DB connection encryption (Oracle native or TLS), and the FIPS switch property name: not stated in pages read as of 2026-12-05.

## Sources

- Broadcom KB 159530, Which tables and columns in the DLP Database are encrypted: https://knowledge.broadcom.com/external/article/159530/which-tables-and-columns-in-the-symantec.html (fetched 2026-12-05)
- Broadcom TechDocs, Manage the DLP Shared Key with Thales HSM (25.1): https://techdocs.broadcom.com/us/en/symantec-security-software/information-security/data-loss-prevention/25-1/install-dlp/post-installation-tasks/manage-dlp-shared-key-with-thales-hsm.html (fetched 2026-12-05)
- Broadcom TechDocs, Enabling Oracle TDE (26.1): https://techdocs.broadcom.com/us/en/symantec-security-software/information-security/data-loss-prevention/26-1/implementing-the-database/enabling-oracle-transparent-data-encryption-tde.html (fetched 2026-12-05)
- Broadcom TechDocs, FIPS Compliance (16.1): https://techdocs.broadcom.com/us/en/symantec-security-software/information-security/data-loss-prevention/16-1/install-dlp/planning-the-installation/about-fips-encryption.html (fetched 2026-12-05)
- Broadcom TechDocs, About server security and SSL/TLS certificates (16.0.1): https://techdocs.broadcom.com/us/en/symantec-security-software/information-security/data-loss-prevention/16-0-1/Install-DLP/post-installation-tasks-v15632229-d279e10401/about-post-installation-security-configuration-v15632391-d279e10427/about-server-security-and-ssl-tls-certificates-v18377293-d279e10456.html (located via search 2026-12-05, not fetched: URL too long for fetcher)
- Broadcom KB 162212, Disable SSLv3, TLS 1.0 and TLS 1.1 on DLP components: https://knowledge.broadcom.com/external/article/162212/disable-sslv3-tlsv11-and-tlsv10-on-data.html (located via search 2026-12-05, fetch failed)
