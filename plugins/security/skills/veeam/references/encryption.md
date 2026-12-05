# Veeam Backup & Replication Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (v13 / v13.1). Note: the helpcenter.veeam.com article bodies did not render for fetching on 2026-12-05; only page titles, metadata and the pages listed as fetched below were readable.

## Storage encryption

- **Backup file encryption is opt-in** per job or per repository (storage-level), not on by default [UNVERIFIED: default state not readable 2026-12-05]. Veeam encrypts at two levels: job encryption and storage encryption, each using dedicated data encryption keys per backup file type.
- **Key source:** when you enable encryption you either enter a password (Veeam generates a secret key from it) or select a KMS server, in which case Veeam asks the KMS to generate an **asymmetric** KMS key (v13 guide metadata). The asymmetric KMS key algorithm is not stated [UNVERIFIED]; it is a decrypt-later exposure if classical.
- **Algorithm:** AES-256 for backup files (this skill's `best-practices.md`; Veeam 13.1 What's New keeps "FIPS-certified AES for data encryption"). Mode and key sizes per key layer are not confirmed [UNVERIFIED].
- **Password loss protection:** Enterprise Manager keys can recover encrypted backups; key algorithm not stated [UNVERIFIED].
- **Configuration backup (.bco):** contains encrypted credentials; always enable its password encryption and store it off the backup server.
- **Object storage / capacity tier:** add provider-side encryption (SSE-KMS, Azure key) in addition to Veeam encryption; immutability is not encryption.

## Transport encryption

- **Data movers (server, proxy, repository, gateway):** v13 user guide states TLS 1.3 with mTLS is the default on Linux-based backup servers (TLS 1.2 with mTLS also supported) and only partially supported by components on Windows Server 2022.
- **TLS library:** Windows components inherit SChannel; Linux components (hardened repository, Linux backup server/appliance) inherit the OS OpenSSL [UNVERIFIED for Veeam's Linux components].
- **Traffic encryption:** an "Enabling Traffic Encryption" setting exists in the v13 guide; which networks are encrypted by default is not readable [UNVERIFIED].
- **Admin:** console, REST API (default port 9419) and Enterprise Manager web UI use TLS server certificates; replace self-signed certificates with CA-issued ones.
- **Outbound:** KMIP to the KMS and HTTPS to object storage follow the gateway's OS TLS stack and the provider endpoint.

## Post-quantum status

- VBR 13.1: "Hybrid FIPS + PQC processing" uses FIPS 203/204/205-aligned algorithms for handshake and key exchange, AES for data; enabled after upgrade, **disabled when strict FIPS compliance mode is on**. Groups and covered channels are not named.
- Windows gateways inherit SChannel hybrid groups, off by default. Details: `pqc-security.md`.

## Actions

1. Turn on backup encryption for every job that leaves the site, with keys in an external KMS, not a password stored on the backup server.
2. Upgrade to 13.1 and decide FIPS mode vs PQC before upgrading; record the trade-off.
3. Prefer Linux-based backup servers/repositories where TLS 1.3 + mTLS is the default; check Windows Server 2022 components.
4. Encrypt the configuration backup and keep it off the VBR server.
5. Confirm the KMS's asymmetric key type with the KMS vendor; prefer one that can rotate to PQC.

## Verification gaps

- Default on/off for job encryption and traffic encryption, the AES mode, and the KMS/Enterprise Manager key algorithms: not readable in helpcenter pages on 2026-12-05.
- Which component channels 13.1 PQC covers.

## Sources

- https://helpcenter.veeam.com/docs/backup/vsphere/encryption_hiw.html (v13 "How Backup Data Encryption Works"; fetched 2026-12-05, metadata/navigation only)
- https://helpcenter.veeam.com/docs/vbr/userguide/encrypting_backup_jobs.html?ver=13 (fetched 2026-12-05, metadata only: password vs asymmetric KMS key)
- https://helpcenter.veeam.com/docs/vbr/userguide/cipher_suites_protocols.html?ver=13 (fetched 2026-12-05 by an earlier batch)
- https://helpcenter.veeam.com/docs/vbr/wn/security.html (13.1 What's New: Security; fetched 2026-12-05 by an earlier batch)
- https://www.veeam.com/blog/veeam-data-platform-v13-1-identity-cyber-ai.html (fetched 2026-12-05 by an earlier batch)
