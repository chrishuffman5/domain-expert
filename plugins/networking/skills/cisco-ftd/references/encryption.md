# Cisco Secure Firewall Threat Defense (FTD) and FMC Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

FTD and FMC store policy, secrets, PKI keys, events and backups. Encryption at rest is described only in fragments:

- **PKI private keys:** the FMC config export writes them **decrypted, in clear text**. On import the system re-encrypts them with a randomly generated key. Treat every export file as a secret.
- **Backups:** the FMC hardening guide (v10) discourages remote backup storage because that connection "cannot be secured". It does not mention backup encryption. Keep backups on the appliance or move them over an encrypted channel you control.
- **Reports** can be downloaded unencrypted. **eStreamer** client certificate files are password-protected.
- **Secure erase** permanently erases the hard drive on listed models. Use it at decommission.
- The FTD data-plane (LINA) config inherits ASA-style secret handling. The FMC hardening guide does not describe a disk-encryption or master-key feature [UNVERIFIED for FTD].

## Transport encryption

- **FMC web UI / REST API:** HTTPS on 443, reachable from any address by default, with a default **self-signed certificate**. Replace the certificate (Administration > Configuration > HTTPS Certificate) and restrict the access list (Administration > Configuration > Access List). The guide does not state the TLS versions or ciphers.
- **FMC to FTD (sftunnel):** a TLS tunnel with device certificates. The hardening guide gives no version or cipher [UNVERIFIED details].
- **Audit log streaming:** syslog/HTTP over TLS with mutual certificate authentication. Plain syslog alert responses "cannot be secured".
- **Directory and AAA:** use STARTTLS or LDAPS for realms, never None. The RADIUS Message Authenticator is on by default for new servers. The SNMP, LDAP, AD and RADIUS authentication modules are not FIPS-compliant.
- **Email alerts** offer TLS or SSLv3. Always choose TLS.
- **gNMI telemetry** requires TLS. **SNMPv3** supports AES-128/192/256.
- **Certificates:** enrollment rejects RSA < 2048 and SHA-1 unless "Enable Weak-Crypto" is on, and it is off by default. Leave it off.
- **CC/UCAPL mode** applies hardening that **cannot be disabled** once on.
- **VPN and decryption:** site-to-site IKEv2, remote-access TLS/DTLS for Secure Client, and TLS decryption policy. FTD terminates both legs of decrypted flows.

## Post-quantum status

- No PQC in 7.x or 10.0.
- Cisco's Secure Firewall roadmap (blog dated 2026-04-13, re-fetched 2026-12-05) puts PPK, RFC 9370 ML-KEM IKEv2, SKIP and **PQC TLS decryption in FTD 10.5**, GA targeted late 2026.
- **PQC metadata logging** and PQC QUIC decryption are in **11.0**, as are ML-DSA/SLH-DSA and PQ remote-access TLS/DTLS (2H CY2027).
- The FMC hardening guide v10 has no PQC statement.
- See `references/pqc-security.md`.

## Actions

1. Replace the FMC self-signed HTTPS certificate and remove the any-address access rule.
2. Handle config exports as secret material: they contain clear-text private keys. Never use unsecured remote backup targets.
3. Stream audit logs over mutual TLS. Use LDAPS/STARTTLS for realms and TLS for email alerts.
4. Baseline IKEv2 site-to-site on AES-GCM-256, SHA-384 and group 20/21 with PFS, so ML-KEM in 10.5 is an additive change.
5. Review Do-Not-Decrypt rules for traffic whose long-term confidentiality matters until 10.5 decryption ships.

## Verification gaps

- sftunnel and web UI TLS versions and ciphers are not stated in the FMC hardening guide v10 (2026-12-05).
- No disk or at-rest encryption statement for FTD/FMC appliances in the fetched guide.
- Whether FMC management TLS gets PQC: not in the roadmap blog or the hardening guide.

## Sources

- https://www.cisco.com/c/en/us/td/docs/security/secure-firewall/hardening/management_center/cisco-secure-firewall-management-center-hardening-guide-v10.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/security/secure-firewall/hardening/threat_defense/cisco-secure-firewall-threat-defense-hardening-guide-v10.pdf (FTD hardening guide v10; located via search 2026-12-05, not fetched)
- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-05; post dated 2026-04-13)
- https://www.cisco.com/go/firewall-release-notes (release notes index; not fetched)
