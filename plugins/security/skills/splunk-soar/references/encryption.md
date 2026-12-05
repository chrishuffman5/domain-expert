# Splunk SOAR Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (pages read: SOAR On-premises 6.4.1).

## Storage encryption

- SOAR stores containers, artifacts, playbooks and asset configurations in its PostgreSQL database and files (vault) on the local or shared filesystem.
- The 6.4.1 security information page does not describe at-rest encryption of the database, asset credentials, vault or backups; it says only that stored credentials are not displayed in the UI. Use volume/disk encryption and treat backups as secret-bearing.
- Local user passwords are hashed with Django's default PBKDF2.
- Clustered SOAR shares PostgreSQL, a filesystem and a Splunk Enterprise instance between nodes; encryption of those links and stores is not described.
- SOAR (Cloud): Splunk-operated; check the SOAR (Cloud) security information page. Customer-managed keys not found.

## Transport encryption

- Web UI and outbound connections: TLS 1.2 and TLS 1.3 only. Ciphers are restricted to FIPS 140-2 approved suites: TLS 1.3 `TLS_AES_256_GCM_SHA384`, `TLS_CHACHA20_POLY1305_SHA256`, `TLS_AES_128_GCM_SHA256`; TLS 1.2 ECDHE-ECDSA/ECDHE-RSA with AES-GCM or ChaCha20-Poly1305.
- The web tier uses a custom httpd configuration; Splunk warns to use caution when changing it.
- Outbound app connections validate against the SOAR certificate store (CA bundle from mkcert.org). Import internal/self-signed CAs and intermediates; the connection host name must match the certificate CN. LDAPS also validates via this store.
- Insecure pitfall: the embedded git client uses the OpenSSL store, and for an unrecognized CA the doc's workaround is disabling git certificate checks system-wide. Import the CA instead.
- SOAR to Splunk Enterprise/ES: provide a valid TLS certificate (Splunk App for SOAR "Configure TLS" page).

## Post-quantum status

- No PQC statement in SOAR documentation read as of 2026-12-05. The documented key exchanges are classical ECDHE; hybrid ML-KEM is not listed.
- PQ readiness therefore depends on a fronting proxy/load balancer and on the runtime OpenSSL used by apps' outbound HTTP clients. See SKILL.md PQC section.

## Actions

1. Replace the default web certificate with an internal-CA certificate and import internal CAs into the certificate store; never disable verification (`verify=False`, git checks).
2. Encrypt the PostgreSQL and vault volumes (and cluster shared storage) and protect backups as credential stores.
3. Front on-prem SOAR with a TLS 1.3 proxy offering hybrid `X25519MLKEM768` where it is reachable from untrusted networks.
4. Inventory asset credentials and the TLS endpoint each is used against; rotate on a schedule.

## Verification gaps

- At-rest encryption of the database, asset credentials and vault; cluster link encryption; FIPS mode default; bundled OpenSSL version: not stated in the 6.4.1 security page as of 2026-12-05.

## Sources

- Splunk SOAR (On-premises) 6.4.1 security information: https://help.splunk.com/en/splunk-soar/soar-on-premises/administer-soar-on-premises/6.4.1/introduction-to-splunk-soar-on-premises/splunk-soar-on-premises-security-information (fetched 2026-12-05)
- Add, remove, or replace certificates from the SOAR certificate store (6.3.1): https://help.splunk.com/en/splunk-soar/soar-on-premises/administer-soar-on-premises/6.3.1/manage-splunk-soar-on-premises-certificate-store/add-remove-or-replace-certificates-from-the-splunk-soar-on-premises-certificate-store (located via search 2026-12-05, not fetched)
- Splunk SOAR (Cloud) security information: https://docs.splunk.com/Documentation/SOAR/current/Admin/SecurityInformation (located via search 2026-12-05, not fetched)
- Splunk App for SOAR, Configure TLS: https://docs.splunk.com/Documentation/SOARApp/latest/Install/ConfigureTLS (located via search 2026-12-05, not fetched)
