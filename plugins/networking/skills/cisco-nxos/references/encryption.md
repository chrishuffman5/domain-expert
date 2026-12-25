# Cisco NX-OS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

NX-OS stores configuration secrets, SSH host keys, certificates and images. No user data is stored.

- Local user passwords are stored as one-way hashes. Reversible encryption of configured keys (AES password encryption with a master key) exists on NX-OS, but its commands and defaults were not read in this pass [UNVERIFIED]. Check the 10.6(x) Security Configuration Guide chapter on AES password encryption before relying on it.
- SSH host keys: `ssh keytypes` controls the accepted types. ecdsa-sha2-nistp256/384/521 and rsa-sha2-256 are supported; ssh-dss is denied by default.
- Image signing, Secure Boot and the Trust Anchor module are vendor-owned hardware roots.

## Transport encryption

- **SSH (Nexus 9000, 10.6(x) guide):** "strong algorithms by default" means only algorithms that meet the Cisco Product Security Baseline are on. The `all` keyword enables every supported algorithm. Never use `all` in production.
  - KEX via `ssh kexalgos`, configurable since 10.4(2)F: curve25519-sha256, curve25519-sha256@libssh.org, diffie-hellman-group14-sha1/sha256, diffie-hellman-group16-sha512, ecdh-sha2-nistp256 and ecdh-sha2-nistp521. `ecdh-sha2-nistp384` was deprecated in 10.4(2)F.
  - Ciphers via `ssh ciphers`: aes*-ctr, aes*-cbc, aes128/256-gcm@openssh.com and chacha20-poly1305@openssh.com. The `ssh ciphers aes256-gcm` keyword was removed in 10.6(1).
  - MACs via `ssh macs`: hmac-sha2-256/512, including the -etm variants, and hmac-sha1.
  - Check with `show ssh kexalgos`, `show ssh ciphers`, `show ssh mac` and `show ssh keytypes`.
- **FIPS mode** restricts KEX to the FIPS table: ecdh-sha2-nistp256/384/521, DH group14/16 and curve25519. The guide's own example output disagrees on curve25519 and group14-sha256. Verify on the box.
- **NX-API (HTTPS), gNMI/gRPC, Nexus Dashboard and NDFC links:** TLS. Versions and ciphers were not read in this pass.
- **MACsec:** `GCM-AES-XPN-256` with high-entropy static CAKs on fabric and DCI links. VXLAN/EVPN itself is unencrypted. CloudSec covers multi-site.

## Post-quantum status

- The 10.6(x) SSH guide lists **no ML-KEM or sntrup KEX** as of 2026-12-05. NX-OS 10.7(1)F adds post-quantum and hybrid SSH key exchange (https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/107x/release-notes/cisco-n9000-series-nxos-release-notes-1071F.html).
- Cisco's Quantum-Safe roadmap lists NX-OS SSH and MACsec PQC "by 2026 Dec", with the N9300 (P200) as the "Core" DC platform.
- No TLS (NX-API/gNMI) or IKEv2 PQC is documented. Put PQ IPsec on an IOS XE 26.1+ router or a firewall.
- See `references/pqc-security.md`.

## Actions

1. Leave SSH on the default strong set. Never configure `ssh kexalgos all` or `ssh ciphers all`. Re-check `show ssh kexalgos` after each upgrade for ML-KEM names.
2. Use ECDSA P-384/521 or RSA-3072 host keys and keep ssh-dss denied.
3. Encrypt every DCI and untrusted link with MACsec `GCM-AES-XPN-256` and rotated static CAKs.
4. Restrict NX-API and gNMI to the management VRF. Disable HTTP.
5. Reach switches through a PQ-capable jump host (OpenSSH 10.0+) on releases earlier than 10.7(1)F.

## Verification gaps

- NX-OS AES password encryption / master key commands and defaults were not fetched this pass.
- The 10.6(x) SSH page was read only to 100,000 of 120,000 characters, so a PQ KEX addition in the unread tail cannot be fully excluded.
- NX-API TLS version and cipher controls are not covered.

## Sources

- https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/106x/configuration/security/cisco-nexus-9000-series-nx-os-security-configuration-guide-release-106x/m-configuring-ssh-and-telnet.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/dcn/nx-os/nexus9000/106x/release-notes/cisco-nexus-9000-nxos-release-notes-1064M.html (latest 10.6 release notes; located via search 2026-12-05, not fetched)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; updated 2026-11-04)
