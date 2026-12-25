# Arista EOS Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (EOS 4.37.0F User Manual). Documentation baseline, not a runtime audit: verify against the running EOS release (`show version`, `show running-config sanitized`).

## Storage encryption

On a switch, "storage" means the secrets in the configuration and on flash.
- The manual states that "running-config stores encrypted versions of these passwords and keys" (AAA, RADIUS/TACACS+, LDAP).
- **Local user secrets** are stored as hashes; the manual says "SHA-512-encrypted strings", but its type 5 examples are MD5, so the default hash is inconsistent in the doc [UNVERIFIED which is default per release]. Always use `secret sha512`.
- **Server/shared keys**: key type `7` is a "hidden key" (reversible obfuscation, not encryption: treat as plaintext); type `8a` is "an AES-256-GCM encrypted key". Prefer `8a` where the command accepts it.
- Where the `8a` key-encryption key lives (per-device, configurable common key) is not stated on the page read.
- Flash contents (startup-config, certificates and private keys under `management security`, core files) have no documented at-rest encryption [UNVERIFIED]. Use `show running-config sanitized` before sharing configs.

## Transport encryption

- **SSH** (CLI, SCP, NETCONF over SSH): configured under `management ssh`. The list commands are `cipher`, `key-exchange`, `mac` and `hostkey server`; check the values offered with `?` on the release.
- **SSL/TLS profiles**: `management security` > `ssl profile <name>` supports `tls versions`, `cipher v1.0` (TLS 1.0-1.2) and `cipher v1.3` suites (EOS 4.32.0F and later; `cipher-list` is the older form), `fips restrictions`, certificate, `trust certificate` and `crl` commands. The page read shows profiles applied to LDAP (a server failing TLS or x509 verification is not used for authentication); attaching the same profile to eAPI and gNMI is standard EOS practice [UNVERIFIED in pages read].
- **eAPI** (`management api http-commands`): HTTPS with an SSL profile; disable HTTP and unix-socket exposure beyond on-box use.
- **gNMI/gNOI** (`management api gnmi`) and TerminAttr to CloudVision: TLS, mutual TLS for collectors. Never run plaintext gRPC transport in production.
- **MACsec**: data-plane link encryption with static CAK or 802.1X-derived keys; set under a `mac security` profile (`cipher aes256-gcm-xpn` for the 256-bit XPN suite).

## Post-quantum status

- No Arista PQC statement located in the EOS User Manual sections read (2026-12-05). What EOS negotiates depends on the SSH/TLS libraries bundled in each release.
- Measure each upgrade with `ssh -vv` and `openssl s_client -groups X25519MLKEM768` against 443 and the gNMI port.
- Exposure inventory, verification and interim hardening: `pqc-security.md`.

## Actions

1. Replace type-7 keys with `8a` (AES-256-GCM) keys and use `secret sha512` for local users.
2. Create one hardened `ssl profile` (TLS 1.2+ / 1.3, AEAD `cipher v1.0` / `cipher v1.3` suites, `fips restrictions` where FIPS is required) and attach it to eAPI, gNMI and LDAP.
3. Disable eAPI HTTP and plaintext gRPC; keep management APIs in the management VRF behind a PQ-capable jump host.
4. Re-test the SSH KEX offer and the TLS group after every EOS upgrade; never pin classical-only algorithm lists.
5. Encrypt DCI and inter-site links with MACsec (256-bit cipher, high-entropy CAK) or PQ-capable IPsec on an edge device.

## Verification gaps

- Default `management ssh` KEX list and bundled OpenSSH/OpenSSL versions: not documented in the pages read.
- Location of the `8a` key-encryption key and any flash/at-rest encryption: not stated.

## Sources

- https://github.com/aristanetworks/avd (EOS CLI templates and schema, read December 2026)
- https://www.arista.com/en/um-eos/eos-user-security (fetched 2026-12-05; first 100k characters read)
- https://www.arista.com/en/um-eos/eos-session-management-commands (located via search 2026-12-05, not fetched)
- https://www.arista.com/en/um-eos/eos-control-plane-security (located via search 2026-12-05, not fetched)
