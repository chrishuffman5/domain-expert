# ClearPass Policy Manager Encryption and Post-Quantum Status

> Baseline from HPE Aruba Networking documentation fetched 2026-12-05 (CPPM 6.11 hardening guide, 6.12.0 new-features release notes). Documentation baseline, not a runtime audit: verify against your 6.x build.

## Storage encryption

- **Disk**: "LUKS is enabled by default on all ClearPass hardware appliances for disk encryption." Virtual appliances prompt at initial setup ("Do you wish to encrypt all local data?"); answer yes, since it is a setup-time choice.
- Database, backup file and Onboard CA key-store encryption are not described in the pages read. Treat exported backups as sensitive (they carry the policy, endpoint and certificate database) and store them encrypted.
- FIPS mode: all cryptographic services provide at least 112-bit strength (FIPS 140-2 wording); EAP-MD5 and MD5 are not supported. Enabling FIPS **resets the database and reboots** the server, so decide before production.
- SNMPv3 AES-256 privacy is supported from 6.12 (not with MD5 auth).

## Transport encryption

- **TLS 1.0/1.1** (6.12): check with `crypto show-tls`; disable with `crypto disable-tls -v both -t All` (run on the publisher only; replicates to subscribers and restarts services; not available in FIPS mode). Types: All, None, Admin, Network.
- **TLS 1.3** (6.12, beta, not on by default for EAP): EAP-TLS and PEAP per RFC 9190, controlled by "Disable TLSv1.3 support" under Administration > Server Manager > Server Configuration > Cluster-Wide Parameters > General (options Network, Admin, All, None). EAP-TLS 1.3 needs the RADIUS service parameter "RSA-PSS signature suite in EAP-TLS". The release notes are inconsistent on the upgrade default; check your cluster.
- **HTTPS** (admin, Guest, Onboard, API): HSTS is off by default; set "Enable HTTP Strict Transport Security (HSTS)" (1-31536000 s) under Service Parameters > ClearPass system services > Web Server Configuration.
- **RadSec**: validate NAD certificates ("Validate with CN or SAN" on the device's RadSec Settings tab); never set source override 0.0.0.0/0 or ::/0 without certificate validation. OCSP request signing and nonce are RadSec service parameters.
- **AD over SSL**: supported suites include TLS 1.3 AES-GCM/ChaCha20 and ECDHE AES-GCM/CBC suites.
- RADIUS/UDP and TACACS+ rely on MD5 shared secrets; use RadSec or IPsec on untrusted links and enforce Message-Authenticator.
- Cluster (publisher ↔ subscriber) transport encryption is not described in the pages read.

## Post-quantum status

- No HPE Aruba statement on hybrid ML-KEM or ML-DSA for any ClearPass service as of 2026-12-05; only RSA, ECC and RSA-PSS appear in the 6.12 notes.
- EAP tunnels stay classical until both CPPM and the supplicant offer a hybrid group; Windows SChannel hybrid groups are off by default.
- Exposure inventory, EAP sizing and verification commands: `references/pqc-security.md`.

## Actions

1. Disable TLS 1.0/1.1 cluster-wide (`crypto disable-tls -v both -t All`) after checking legacy NADs and supplicants.
2. Move PEAP-MSCHAPv2/EAP-FAST users to EAP-TLS; enable EAP-TLS 1.3 in a pilot once RSA-PSS and supplicant support are tested.
3. Use RadSec with certificate validation (or IPsec) for RADIUS across untrusted links; enforce Message-Authenticator.
4. Enable HSTS and confirm VM appliances were built with local-data encryption; rebuild those that were not.
5. Encrypt and access-control exported backups and Onboard CA material.

## Verification gaps

- The 6.14 release notes were not reviewed for TLS or PQC changes; this baseline is 6.11/6.12.
- Database/backup encryption algorithm and Onboard CA key protection: not stated in the 6.11 hardening guide or 6.12.0 notes as of 2026-12-05.
- Cluster inter-node transport (TLS vs IPsec): not stated in the pages read.
- TLS library and version (OpenSSL build) and key-exchange groups: not stated.

## Sources

- https://arubanetworking.hpe.com/techdocs/ClearPass/6.11/PolicyManager/Content/Hardening/Locking%20Down%20Services.htm (fetched 2026-12-05)
- https://arubanetworking.hpe.com/techdocs/ClearPass/CP_ReleaseNotes_6.x.x/Content/ReleaseNotes/NewFeatures/NewFeatures-6.12.0.htm (fetched 2026-12-05)
- https://arubanetworking.hpe.com/techdocs/ClearPass/6.11/PolicyManager/Content/CPPM_UserGuide/Admin/ServerConfig_clusterwideparams.htm (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel hybrid groups off by default; fetched 2026-12-04 by a sibling agent)
