# Venafi (CyberArk) Machine Identity Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Branding note: the self-hosted docs (docs.venafi.com, version 26.2) now call the platform "Trust Protection Foundation" (formerly Trust Protection Platform, TPP) and carry a Palo Alto Networks copyright (2026); the 26.2 Administration Guide PDF is also published on docs.cyberark.com. The ownership change beyond CyberArk is not stated in the pages read [UNVERIFIED].

## Storage encryption

- **Self-hosted (TPP / Trust Protection Foundation):** sensitive objects (certificate and credential objects, private keys) are encrypted before being written to the Secret Store in the SQL Server database, using an encryption driver.
- **Default driver: Software.** "It is an AES-256 key that is stored in the Windows registry." It is the platform's default encryption key. A Null driver also ships and "provides no encryption key at all": never use it outside labs.
- **HSM drivers:** SafeNet Luna SA and Entrust nShield. With hardware encryption on you can opt out of a separate software key (software is then used only for key generation). Code signing keys (CodeSign Protect) can live on the HSM.
- **Backup:** the platform does not back up HSM-protected keys, and the service shuts down at startup if a key is missing or invalid. Back up the software key (registry) and HSM keys separately from database backups.
- **SQL Server:** add TDE or volume encryption for the database itself [UNVERIFIED: not stated in the page read].
- **SaaS (TLS Protect Cloud / CyberArk Certificate Manager SaaS):** at-rest encryption and customer-managed key options not confirmed in this pass [UNVERIFIED].

## Transport encryption

- Web console, WebSDK REST API (`/vedsdk`), drivers to CAs and provisioning to endpoints run over TLS (HTTPS/SSH). TPP runs on Windows/IIS, so its inbound TLS inherits **SChannel** [UNVERIFIED: not stated in the page read]; SChannel hybrid groups are off by default (see the `windows-server` skill and Microsoft's supported-groups page).
- Provisioning sessions carry private keys to endpoints (load balancers, servers): treat them as the highest-value channel.
- Supported TLS versions and how to disable TLS 1.2 on the platform are not stated in the pages read.

## Post-quantum status

- TLS Protect and CodeSign Protect support ML-DSA and SLH-DSA (announced 2024-10-02); actual PQC certificates depend on the issuing CA, and endpoint key exchange is set per endpoint.
- Chrome intends to distrust CAs with ECDSA P-256 keys from 2027-03-15 (Google, 2026-12-03): restrict issuing CAs in policy zones accordingly; private-root coverage is [UNVERIFIED].
- Details and policy patterns: `pqc-security.md`.

## Actions

1. Confirm no production instance uses the Null encryption driver; move the Secret Store key to an HSM driver.
2. Back up the software/HSM encryption keys separately from SQL backups and test restore.
3. Report certificates by key algorithm and chain, flag P-256 CA keys, and set policy issuing CAs to P-384/RSA.
4. Enable hybrid groups on the Windows host's SChannel once supported, and test the console with `openssl s_client -groups X25519MLKEM768`.

## Verification gaps

- Platform TLS versions, SaaS at-rest encryption and BYOK, and PQC support per CA connector were not stated in pages read on 2026-12-05.

## Sources

- https://docs.venafi.com/Docs/current/TopNav/Content/EncryptionKeys/c-encryptionKeys-SystemKeys-Overview.php (Overview of encryption drivers, v26.2; fetched 2026-12-05)
- https://docs.cyberark.com/mis-self-hosted/Docs/26.2PDF/Administration_Guide.pdf (located via search 2026-12-05, not fetched)
- https://www.cyberark.com/press/venafi-unveils-new-product-capabilities-to-help-organizations-prepare-for-a-multi-cloud-and-post-quantum-future/ (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel groups)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome P-256 CA distrust; fetched 2026-12-05 by another batch)
