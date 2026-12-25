# pfSense Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (pfSense Plus and CE ship different component versions).

## Storage encryption

- **`config.xml` holds everything**: rules, VPN pre-shared keys, certificate private keys, user hashes. Treat the file and every backup of it as a secret.
- **Configuration backups can be encrypted** on download/restore (Diagnostics > Backup & Restore). pfSense CE 2.9.0 fixed advisory pfSense-SA-26_19.webgui ("potential information disclosure during configuration encryption and decryption operations"), so patch before relying on encrypted backups. The backup cipher is not stated on the pages read.
- Disk encryption of the firewall's own storage is not covered on the pages read; assume the local disk is plaintext and protect the appliance physically.
- Certificate Manager stores CA and certificate private keys inside `config.xml`.

## Transport encryption

- **WebGUI**: HTTPS via nginx + OpenSSL. CE 2.9.0 moved to OpenSSL 3.5.7, which rejects weak keys: a GUI certificate under 2048 bits can fail with "key too small". 2.9.0 lowers the recommended server certificate lifetime to 200 days and auto-enables renewal for the GUI certificate where possible.
- **IPsec** (strongSwan; CE 2.9.0 ships 6.0.3): IKEv2 is the default. Netgate recommends DH group 14 or higher, says to avoid groups 1, 2, 22, 23 and 24, calls AES-GCM "the most desirable cipher", and advises against IKEv1 Aggressive mode.
- **OpenVPN**: TLS through OpenSSL; key exchange group follows OpenSSL defaults unless `tls-groups` is set in Custom Options.
- **WireGuard**: fixed X25519 + ChaCha20-Poly1305; optional per-peer pre-shared key.
- **SSH**: OpenSSH from the base system (CE 2.9.0: 10.3p1).
- **HA sync**: pfsync is cleartext (dedicated link only); XMLRPC config sync uses HTTPS to the peer's GUI.

## Post-quantum status

- The 26.10 release notes add ML-KEM key exchange methods for IPsec (26.10 listed as future as of 2026-12-25). Plus 26.07.x and CE 2.9.x documentation lists no ML-KEM option, so treat their IPsec as classical unless the GUI shows otherwise.
- CE 2.9.0: OpenSSL 3.5.7 gives OpenVPN and the WebGUI hybrid `X25519MLKEM768` by OpenSSL default; OpenSSH 10.3p1 defaults to `mlkem768x25519-sha256` (release notes: SSH changes "include post-quantum key exchange algorithms").
- WireGuard has no PQ option; set the PSK. Full inventory and commands: `pqc-security.md`.

## Actions

1. Upgrade to a release with OpenSSL 3.5+ / OpenSSH 10+ (CE 2.9.0 or the matching Plus release) and confirm with `openssl version` and `ssh -V`.
2. Replace any GUI certificate under 2048-bit RSA before upgrading to OpenSSL 3.5, and enable auto-renew.
3. IPsec: IKEv2, AES-GCM, DH group 20/21 (never 1, 2, 22-24); move PQ-required tunnels to a PQ-capable peer (see the `ipsec` skill).
4. Set a WireGuard PSK on every peer and `tls-crypt` on OpenVPN.
5. Encrypt every `config.xml` backup and store it off-box with restricted access.

## Verification gaps

- Backup encryption algorithm and key derivation: not stated on the pages read (2026-12-05).
- pfSense Plus component versions (strongSwan, OpenSSL, OpenSSH): not on the pages read.
- Whether the strongSwan `ml` plugin is compiled in: not stated.
- WebGUI TLS protocol/cipher defaults: not stated on the pages read.

## Sources

- https://docs.netgate.com/pfsense/en/latest/vpn/ipsec/configure-p1.html (fetched 2026-12-05)
- https://docs.netgate.com/pfsense/en/latest/releases/2-9-0.html (fetched 2026-12-05)
- https://docs.netgate.com/pfsense/en/latest/releases/26-10.html (checked 2026-12-25)
- https://docs.strongswan.org/docs/latest/config/proposals.html (strongSwan, embedded IKE daemon; fetched 2026-12-04)
