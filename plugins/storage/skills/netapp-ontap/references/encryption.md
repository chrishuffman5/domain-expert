# NetApp ONTAP Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Three FIPS 140-2 validated at-rest options: **NSE** (self-encrypting drives), **NVE** (software, unique key per volume, any drive type) and **NAE** (software, unique key per aggregate; volumes keep aggregate deduplication, NVE volumes are excluded from it). NSE plus NVE/NAE together is the layered CSfC pattern.
- NVE, NAE and the Onboard Key Manager use the **ONTAP CryptoMod** (CMVP FIPS 140-2 cert #4144).
- **Default:** from ONTAP 9.7, NAE/NVE are on by default when a VE license is installed, a key manager is configured, and NSE is not in use (override: `encryption.data_at_rest_encryption.disable_by_default`). Without a key manager nothing is encrypted.
- Key managers: **Onboard Key Manager (OKM)** (`security key-manager onboard enable`; self-contained in the cluster) or **external KMIP** (`security key-manager external enable`; SVM-scoped from 9.6, clustered key servers from 9.11.1). Cc-mode (9.4+) requires the passphrase after reboot; `secure-purge` (9.4+, advanced privilege) scrubs deleted data on NVE volumes.
- The volume-key wrapping algorithm and KEK hierarchy are not stated in the hardening guide read [UNVERIFIED]; the PQC file records AES-256 (XTS) for NVE/NAE/NSE. Confirm no RSA key wrap is used toward the KMIP server (RSA wraps are quantum-vulnerable).

## Transport encryption

- **Management (System Manager, REST, CLI over SSH):** `security config modify -interface SSL -supported-protocols TLSv1.3,TLSv1.2`; SSL FIPS mode (`-is-fips-enabled`) is **off by default**. SSH KEX/ciphers per SVM with `security ssh modify`.
- **Cluster peering (SnapMirror/SnapVault):** `tls-psk` encryption from a peering passphrase; check `cluster peer show -instance`.
- **KMIP:** mTLS from ONTAP to each external key server.
- **Back-end cluster network and HA traffic:** optional TLS/mTLS encryption from 9.18.1.
- **Data protocols:** SMB 3.x encryption (`vserver cifs security modify -is-smb-encryption-required true`), NFS Kerberos `krb5p`, IPsec on data LIFs (9.8+, hardware offload 9.16.1), S3 over HTTPS.

## Post-quantum status

- ONTAP 9.18.1 adds ML-KEM, ML-DSA and SLH-DSA ("OpenSSL PQC algorithms") for TLS; negotiated in all TLS-based features only when SSL FIPS mode is disabled and the peer supports them. Group names are not documented. 9.17.1 and earlier are classical. Enabling FIPS mode removes PQC. Details: `pqc-security.md`.

## Actions

1. Configure a key manager (external KMIP, clustered, on an isolated network; or OKM with Cc-mode) so NVE/NAE default-on actually applies.
2. Require `tls-psk` on every cluster peer with a long random passphrase.
3. Decide FIPS vs PQC explicitly on 9.18.1; record it and re-check `security config show`.
4. Enable back-end cluster/HA network encryption on 9.18.1 where the back-end is reachable.
5. Require SMB encryption / `krb5p` for sensitive shares; restrict SSL to TLS 1.2/1.3.

## Verification gaps

- KEK hierarchy and wrap algorithm, OKM key storage location, and the TLS mode of `tls-psk` were not stated in the pages read (2026-12-05).

## Sources

- NetApp, ONTAP security hardening, Storage encryption: https://docs.netapp.com/us-en/ontap-technical-reports/ontap-security-hardening/storage-encryption.html (fetched 2026-12-05)
- NetApp, Configure network security using FIPS (PQC in 9.18.1): https://docs.netapp.com/us-en/ontap/networking/configure_network_security_using_federal_information_processing_standards_fips.html (fetched 2026-12-05 by the PQC pass)
- NetApp, What's new in ONTAP 9.18.1: https://docs.netapp.com/us-en/ontap/release-notes/whats-new-9181.html (fetched 2026-12-05 by the PQC pass)
- NetApp KB, PQC-capable ONTAP features: https://kb.netapp.com/on-prem/ontap/Ontap_OS/OS-KBs/Which_ONTAP_feature_may_support_to_apply_PQC_algorithms (fetched 2026-12-05 by the PQC pass)
- NetApp, Learn about NetApp volume and aggregate encryption: https://docs.netapp.com/us-en/ontap/encryption-at-rest/configure-netapp-volume-encryption-concept.html (located via search 2026-12-05, not fetched)
- NetApp, Learn about external key management: https://docs.netapp.com/us-en/ontap/encryption-at-rest/configure-external-key-management-concept.html (located via search 2026-12-05, not fetched)
