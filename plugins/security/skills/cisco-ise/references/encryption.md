# Cisco ISE Encryption and Post-Quantum Status

> Baseline from Cisco documentation fetched 2026-12-05 (ISE 3.3+ cipher guide, ISE 3.5 release notes, ISE 3.5 Maintain and Monitor). Documentation baseline, not a runtime audit: verify against your release and patch.

## Storage encryption

- ISE is an appliance (physical SNS or VM). Cisco documentation read does **not** state disk or database encryption at rest for the policy/identity database or logs; treat the node disk as plaintext and rely on hypervisor/datastore encryption for VMs.
- **Backups** (configuration and operational, on-demand or scheduled) are encrypted with an admin-supplied **Encryption Key** (8-15 chars, mixed case + digit) and written as `.tar.gpg`; the GPG cipher is not stated. Restore via CLI accepts `encryption-key hash|plain`.
- Backups do **not** include the Internal CA private keys; export them separately via the CLI and store the export encrypted.
- Passwords: ISE 3.5 stores ISE passwords as SHA-512 with a 128-bit salt. Posture policy exports (3.5 patch 4) are protected with AES-GCM-256.
- FIPS: ISE 3.5 supports FIPS 140-3 mode and uses embedded FIPS 140 validated modules.

## Transport encryption

- Settings: **Administration > System > Settings > Security Settings**. TLS 1.2 is always on and cannot be disabled; "Allow TLS 1.0, 1.1, and 1.2" (versions must be consecutive) covers EAP, ERS, pxGrid, portals, MDM, PassiveID, secure syslog, LDAPS/ODBC clients, CRL download and the Admin GUI. Other toggles: "Allow SHA-1 Ciphers" (off by default; restart all nodes), "Allow ECDHE-RSA and 3DES Ciphers", "Allow DSS ciphers for ISE as a client", "Allow Legacy Unsafe TLS Renegotiation for ISE as a Client", "Manually Configure Ciphers List". Changes can restart services.
- **TLS 1.3**: 3.3 added "Allow TLS 1.3" for the Admin GUI and APIs on 443 (OpenAPI, ERS, MnT); "AAA communications and all types of internode communications do not support TLS 1.3" (3.3 guide). 3.5 extends TLS 1.3 to guest/sponsor/hotspot portals, pxGrid, TACACS+ (including TACACS+ over TLS 1.3 to NADs), Catalyst Center, Meraki, Duo, PEAP workflows and posture feed. EAP-TLS, RADIUS DTLS and inter-node are not listed.
- TLS library: CiscoSSL (3.5 API Gateway uses "the latest version of CiscoSSL"; SHA-1 admin certificates no longer supported). pxGrid Cloud uses Go 1.24.x.
- RADIUS over UDP and TACACS+ (classic) rely on MD5 shared-secret obfuscation; use RADIUS DTLS/RadSec or TACACS+ over TLS, and enforce Message-Authenticator.
- Server certificate curves: secp256r1, secp384r1, secp521r1.
- Backup repositories: use SFTP (optionally RSA "Enable PKI authentication") or HTTPS; ISE initiates outbound SSH/SFTP with FIPS algorithms even outside FIPS mode.

## Post-quantum status

- No ISE statement on hybrid ML-KEM or ML-DSA certificates in the 3.3 cipher guide or 3.5 release notes (2026-12-05). No configurable key-exchange group list is documented.
- EAP tunnels are classical in practice: EAP-TLS 1.3 is not listed, and Windows SChannel hybrid groups are off by default.
- Full exposure inventory, EAP sizing and interim hardening: `references/pqc-security.md`.

## Actions

1. Leave TLS 1.0/1.1 and SHA-1 ciphers disabled; enable "Allow TLS 1.3" for admin/API and, on 3.5, confirm TLS 1.3 on portals and pxGrid.
2. Move PEAP-MSCHAPv2 users to EAP-TLS or TEAP(EAP-TLS); enforce Message-Authenticator; use DTLS/RadSec or IPsec for RADIUS and TACACS+ over TLS on untrusted links.
3. Set a strong backup Encryption Key held outside ISE, store backups on SFTP/HTTPS repositories, and export Internal CA keys separately to encrypted storage.
4. Encrypt the VM datastore or host disk, since ISE documents no node-level at-rest encryption.
5. Enable FIPS 140-3 mode where policy requires it, after testing legacy NADs and supplicants.

## Verification gaps

- Node disk/database encryption at rest: not stated in the ISE 3.5 admin guide sections read, as of 2026-12-05.
- Backup GPG cipher, CiscoSSL version and TLS group list: not stated in pages read.
- Default state of "Allow TLS 1.0, 1.1, and 1.2": not stated in the 3.3 cipher guide.

## Sources

- https://www.cisco.com/c/en/us/support/docs/security/identity-services-engine-33/221570-configure-ciphers-in-ise-3-3-and-later.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/security/ise/3-5/release_notes/cisco-ise-release-notes-35.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/security/ise/3-5/admin_guide/b_ise_admin_3_5/b_ISE_admin_maintain_monitor.html (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (SChannel hybrid groups off by default; fetched 2026-12-04 by a sibling agent)
