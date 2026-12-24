# Cisco Secure Firewall ASA Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

The ASA stores no user data at rest. What it holds on flash is the configuration (with its secrets), keys and certificates, images and logs.

- **Master passphrase (type-8-style reversible secrets).** `key config-key password-encryption <8-128 chars>` sets the master passphrase. `password encryption aes` then stores configured secrets in AES-encrypted form. It covers OSPF/EIGRP keys, remote-access and site-to-site VPN secrets, the failover key, AAA server keys, logging and shared licensing. Enabling it is an explicit step: the 9.24 guide does not describe it as on by default. Always `write memory` afterwards.
- The passphrase **cannot be recovered**. Removing a lost passphrase takes `write erase` + `reload`, which also deletes every encrypted secret. `no key config-key password-encryption` converts secrets back to plain text.
- Failover: changing the passphrase needs a failover shared key. Active/Standby replicates it with `write standby`. On Active/Active you run `write standby` manually, and that can interrupt traffic.
- **Local passwords** (username/enable) are hashed with PBKDF2-SHA-512 since 9.7(1). Passwords set before that keep their MD5-based hash until they are re-entered, so always re-set legacy local passwords after an upgrade.
- Keys and certificates sit in the ASA key store (`crypto key generate rsa|ecdsa|eddsa`). Whole-flash or disk encryption is not stated in the guides read.

## Transport encryption

- **SSH (management):** since 9.16(1), `ssh key-exchange group {ecdh-sha2-nistp256 | curve25519-sha256}` and `ssh key-exchange hostkey rsa`, with EdDSA/ECDSA host keys from `crypto key generate`. The CiscoSSH stack (9.17(1)) is FIPS-compliant but does not allow RSA key pairs in FIPS mode. No PQ SSH key exchange is listed.
- **TLS (ASDM/HTTPS, clientless, Secure Client SSL VPN):** TLS 1.3 ciphers for remote-access VPN arrived in 9.19(1) and need Secure Client 5.0.01242+. 9.19(1) also added a configurable maximum SSL/TLS version for the ASA as client and server. Always set the minimum to TLS 1.2 and restrict ciphers to AES-GCM suites.
- **DTLS** (Secure Client data channel): 1.2 only. Cisco ties PQC DTLS to DTLS 1.3 support in OpenSSL, which has no timeline.
- **IPsec:** IKEv2 with AES-GCM-256, PRF SHA-384 and DH 20/21. DH groups 15/16 were added in 9.13. IKEv1 has no PQ path.
- **ASDM client FIPS mode** (7.24(1)): off by default. Turn it on with `fips_mode` in FIPS.conf (Windows) or `fipsMode` in FIPS.plist (macOS).
- Failover and state links: encrypt them with the failover key (IPsec) whenever the link leaves the rack.

## Post-quantum status

- Shipping: RFC 8784 PPK (9.18, per Cisco's Secure Firewall PQC blog) and IKEv2 multiple key exchanges. The ASA New Features page lists multiple key exchanges under **9.20(1)**; the blog says 9.19.
- ML-KEM in IKEv2 and SKIP: roadmap for **9.25**, GA targeted late 2026. Not on the New Features page as of 2026-12-05, where 9.24(x) is the newest release listed.
- ML-DSA/SLH-DSA, PQ remote-access TLS/DTLS and TLS-client features: 11.0 (2H CY2027). The management web server has no date.
- Details and configuration: `references/pqc-security.md`.

## Actions

1. Enable the master passphrase + `password encryption aes` on every unit, and store the passphrase in a vault. It is unrecoverable.
2. Re-enter local and enable passwords that predate 9.7(1) so they move to PBKDF2-SHA-512.
3. Add RFC 8784 PPK to IKEv2 tunnels that carry long-lived data. Move all peers to IKEv2 with AES-GCM-256 and group 20/21.
4. Set SSH key exchange to `curve25519-sha256` and use ECDSA/EdDSA host keys. Restrict SSH/ASDM to management networks.
5. Set the TLS minimum to 1.2 (1.3 for RA VPN where clients are 5.0.01242+) and use AES-GCM ciphers only.

## Verification gaps

- The master-passphrase cipher, mode and key derivation are not described in the 9.24 guide (2026-12-05).
- Flash/disk encryption at rest is not stated.
- The exact TLS-version and cipher CLI keywords were not read on the New Features page. Check the 9.24 command reference.
- The release for multiple key exchanges is 9.19 (blog) vs 9.20(1) (release notes). Trust the release notes.

## Sources

- https://www.cisco.com/c/en/us/td/docs/security/asa/asa924/configuration/general/asa-924-general-config/basic-hostname-pw.html (master passphrase, PBKDF2; fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/security/asa/roadmap/asa_new_features.html (SSH KEX, TLS 1.3, multiple key exchanges, FIPS; fetched 2026-12-05)
- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-05; post dated 2026-04-13)
- https://www.cisco.com/c/en/us/support/security/adaptive-security-appliance-asa-software/products-release-notes-list.html (release notes index; located via search 2026-12-05, not fetched)
