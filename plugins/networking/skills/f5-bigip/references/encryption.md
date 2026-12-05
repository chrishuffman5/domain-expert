# F5 BIG-IP Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: Secure Vault (master/unit keys), SSL profile transport defaults, management-plane TLS, hybrid ML-KEM on client/server SSL profiles.

## Storage encryption

- BIG-IP holds configuration (`bigip.conf`, UCS archives), SSL keys and certificates, logs and module databases; it is not a data store.
- **Secure Vault** encrypts passwords and passphrases of configuration objects (pool/monitor credentials, SSL key passphrases). Encrypted values carry a `$M$` prefix.
- Key hierarchy: a per-device **unit key** (AES-256) encrypts the **master key** (AES-128), which encrypts the configuration secrets. The master key is shared across a device-service-clustering group; the unit key is unique per device.
- Unit key location: EEPROM on hardware platforms; on VE or systems without EEPROM, the hidden file `/config/bigip/kstore/.unitkey`; on vCMP guests, in the host's mcpdb.
- Consequence: a UCS restored on another device needs the same master key, or encrypted passwords fail to decrypt. Record the master-key passphrase in a vault before you need it. [UNVERIFIED: restore procedure not re-read; the related F5 KB pages did not render on 2026-12-05]
- Private SSL keys can be passphrase-protected or held in a FIPS HSM / netHSM / cloud HSM; whole-disk encryption of BIG-IP volumes is not stated in pages read.

## Transport encryption

- TLS is terminated in TMM with F5's own stack, so capabilities follow the TMOS version, not an OS library.
- Data plane: Client SSL (client leg) and Server SSL (pool leg) profiles; cipher rules and cipher groups set ciphers, `dh-groups` and signature algorithms. The pool leg is plaintext unless a Server SSL profile is attached.
- Enable TLS 1.3 by removing `no-tlsv1.3` from the profile options; set TLS 1.2 as the minimum and disable SSLv3/TLS 1.0/1.1 (see `best-practices.md`).
- Server SSL profiles do not validate the backend certificate unless you configure a CA file and peer-cert mode: set them on every backend that crosses an untrusted network. [UNVERIFIED: default not re-read 2026-12-05]
- Management plane (TMUI/iControl REST via `sys httpd`, SSH via `sys sshd`), HA config sync / device trust, and BIG-IQ links use their own TLS/SSH settings and are not PQ-protected; keep them on a management network.
- IPsec (`net ipsec`) uses classical IKE; no PQ IKE is documented.

## Post-quantum status

- 17.5.0: `X25519KYBER768` (pre-standard). 17.5.1+: `X25519MLKEM768` on Client SSL profiles, TLS 1.3 only.
- 21.1+: adds `P256rMLKEM768` and `P384rMLKEM1024` (SecP256r1MLKEM768 / SecP384r1MLKEM1024) for client- and server-side SSL and SSL Forward Proxy.
- PQC is configured per cipher rule (`dh-groups X25519MLKEM768:DEFAULT`); the docs do not show it enabled on the default `clientssl` profile.
- No ML-DSA certificates. Details: `references/pqc-security.md`.

## Actions

1. Upgrade to 17.5.1+ (client side) or 21.1+ (both legs) and attach a PQC cipher group to every internet-facing Client SSL profile.
2. Attach Server SSL profiles (with CA validation) wherever the pool leg crosses untrusted networks; use the 21.1 PQ tokens there.
3. Back up the Secure Vault master key passphrase and test a UCS restore onto a spare device.
4. Move TMUI/iControl REST/SSH to a dedicated management network with port lockdown on self IPs.
5. Keep TLS 1.2 minimum, TLS 1.3 enabled, AES-GCM ciphers only.

## Verification gaps

- Whether Secure Vault is enabled by default and the exact `f5mku` workflow are not stated on the Secure Vault page read (16.0 docs).
- The 21.1 techdocs server-side SSL steps repeat client-ssl commands; exact server-ssl syntax unconfirmed.
- Hardware SSL offload handling of ML-KEM is not stated.

## Sources

- https://techdocs.f5.com/en-us/bigip-16-0-0/big-ip-secure-vault-administration/what-is-secure-vault.html (Secure Vault keys; fetched 2026-12-05)
- https://techdocs.f5.com/en-us/bigip-21-1-0/big-ip-system-ssl-administration/integrating-pqc-on-the-client-side.html (PQC groups, tmsh tokens; fetched 2026-12-05)
- https://techdocs.f5.com/en-us/bigip-17-5-1/big-ip-system-ssl-administration/integrating-pqc-on-the-client-side.html (17.5.1 PQC; fetched 2026-12-04)
- https://my.f5.com/manage/s/article/K73034260 (Secure Vault overview; located via search 2026-12-05, page did not render)
- https://techdocs.f5.com/en-us/bigip-21-1-0/big-ip-release-notes/big-ip-new-features.html (21.1 new features; located via search 2026-12-05, not fetched)
- https://www.f5.com/company/blog/f5-big-ip-v21-1-is-now-generally-available-bringing-pqc-and-ai-security-enhancements (fetched 2026-12-04)
