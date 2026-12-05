# Sophos Firewall Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running SFOS version. Detailed PQC inventory: `pqc-security.md`.

## Storage encryption

- **Configuration backups are always encrypted**: the admin sets an encryption password when configuring backups and must supply it to restore. The algorithm is not stated in the backup docs.
- Backup destinations: local (on the firewall), FTP (local copy plus upload) or email (local copy plus mail). The docs do not say the FTP or email transfer is encrypted, so treat the encrypted file as the only protection in transit.
- Sophos Central firewall backups are a separate path (Central-managed); see Sophos Central Admin docs for retention.
- Sophos position on stored data: "Bulk data encrypted with AES-256 is not materially weakened by known quantum attacks"; data-at-rest key management is last in its PQC upgrade order.

## Transport encryption

- **Site-to-site and remote-access IPsec**: IKEv1/IKEv2 with AES-CBC/AES-GCM 128-256. In FIPS 140-3 mode DH groups 1, 2, 5 and 25-30 plus 3DES, Blowfish, Twofish, Serpent and MD5 are blocked; group 31 is selectable but not FIPS-compliant.
- **SSL VPN (Sophos Connect)**: FIPS mode blocks BF-CBC, 3DES, MD5 and 1024-bit keys; TLS 1.2 and TLS 1.3 are the versions listed for VPN in FIPS mode.
- **TLS inspection**: the firewall terminates both legs and re-encrypts with classical key exchange; v22 MR2 Web Protection stops sessions from negotiating PQC algorithms it cannot inspect.
- **Web admin console, SSH, API, Sophos Central link**: TLS/SSH; protocol and group settings for the admin console are not stated on the pages read.
- Enabling FIPS mode requires a factory reset ("replaces your current configuration with the factory default").

## Post-quantum status

- v22 MR2: IPS detects and controls pure and hybrid ML-KEM key exchange; Web Protection keeps inspected sessions on classical groups.
- Roadmap (Sophos PQC page): "quantum ready by 2029"; hybrid PQ TLS via OpenSSL 3.5+, ML-KEM for IPsec VPN and Sophos Connect client updates are "In progress" (no release named). VPN profiles may need updating.
- No PPK (RFC 8784) or RFC 9370 option today. Details and verification: `pqc-security.md`.

## Actions

1. Set a strong, vaulted backup encryption password; prefer local or Central backups over FTP/email transport.
2. Run IPsec as IKEv2, AES-256-GCM, DH group 20+ and short lifetimes; remove groups 1/2/5 and 3DES/MD5 even outside FIPS mode.
3. Decide per web category whether to decrypt (classical key exchange both legs) or bypass (browser keeps hybrid ML-KEM); record the accepted risk.
4. Restrict admin console/SSH/API to a management network; track each MR release note for the "In progress" PQ items.

## Verification gaps

- Backup encryption algorithm, admin console TLS versions/groups and on-box storage encryption of logs/reports are not stated in the pages read (2026-12-05).
- No release is named for ML-KEM IPsec or hybrid PQ TLS.

## Sources

- https://www.sophos.com/en-us/trust/post-quantum-cryptography-at-sophos (fetched 2026-12-05)
- https://docs.sophos.com/nsg/sophos-firewall/20.0/Help/en-us/webhelp/onlinehelp/AdministratorHelp/BackupAndFirmware/BackupAndRestore/BackupAndRestoreCreateRestore/index.html (fetched 2026-12-05)
- https://docs.sophos.com/nsg/sophos-firewall/20.0/Help/en-us/webhelp/onlinehelp/AdministratorHelp/Certifications/FIPS/index.html (fetched 2026-12-05)
- https://www.sophos.com/en-us/blog/sophos-firewall-v22-mr2 (fetched 2026-12-04)
