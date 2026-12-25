# Cisco IOS XE Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

IOS XE holds configuration secrets, key pairs and trustpoints in NVRAM/flash. No user data is stored.

- **Type 6 (reversible AES-128):** set a master key with `key config-key password-encrypt <key>`, which is stored in **private NVRAM**. Then `password encryption aes` stores supported cleartext passwords as type 6. Covered: username passwords (16.10.1+), enable and line VTY passwords (17.10.1+), and TACACS+/RADIUS keys (16.5+).
- If the master key is removed, every type 6 secret becomes unusable. A type 6 string pasted from another device fails unless both devices share the master key.
- **Type 9 (scrypt) is the default for secrets.** An `enable secret` or `username secret` with no type given is converted to type 9 (16.10.1+). You can force it with `enable algorithm-type scrypt secret ...` or `username <u> algorithm-type scrypt secret ...`.
- **Type 8** is the other supported non-reversible type. **Type 4** is not supported.
- **Types 0, 7 and 5 are deprecated.** Type 7 is replaced by type 6. Type 5 secrets must move to type 8 or 9: 16.9 to 16.12 upgrades auto-convert them to a convoluted type 9 (`$14$`).
- `service password-encryption` only applies type 7 obfuscation. Never treat it as encryption.
- Downgrading with type 6 or convoluted type 9 secrets in the startup config can lock you out. Always re-check before a rollback.
- RSA/EC key pairs come from `crypto key generate`. Hardware trust (SUDI, Trust Anchor module) is vendor-owned.

## Transport encryption

- **SSH:** SSHv2 only. Algorithms are set with `ip ssh server algorithm kex|encryption|mac|hostkey ...`, and the client side with `ip ssh client algorithm ...`. `show ip ssh` lists what is enabled.
- **PQ SSH key exchange (IOS XE 26.1+, Cisco 8000 Series Secure Routers C8100 to C8500, autonomous mode):** `mlkem768x25519-sha256`, `mlkem768nistp256-sha256` and `mlkem1024nistp384-sha384`. They are **not enabled by default**; add them explicitly, e.g. `ip ssh server algorithm kex mlkem768x25519-sha256 curve25519-sha256`.
  - PQ SSH is **not supported in FIPS mode**. A PQC-only list rejects clients that lack PQ support. Unsupported platforms log `%SSH-3-KEX_PQC_NOT_SUPP`.
- **HTTPS / RESTCONF / gNMI / Catalyst Center / SD-WAN control:** TLS. TLS-version and cipher keywords were not read in this pass. Disable `ip http server` (cleartext) wherever it is not needed.
- **IPsec:** IKEv2 (FlexVPN, DMVPN, crypto maps, VTI). Use AES-GCM-256, PRF SHA-384 and group 19/20/21.
- **MACsec:** prefer `gcm-aes-xpn-256` with 256-bit CAKs.
- **RADIUS/TACACS+:** shared-secret obfuscation. Use RadSec or IPsec where the path is untrusted.

## Post-quantum status

- **IKEv2 hybrid ML-KEM** (`pqc mlkem768` in the IKEv2 proposal) and RFC 8784 PPK ship from 26.1. Cisco documents them as "Post-Quantum Cryptography on Cisco 8000 Series Secure Routers for IKEv2 Sessions". ESR6300 and Catalyst 9000 IPsec guides exist too.
- **ML-DSA certificates** are covered in Cisco's IPsec blog series, part 10.
- **SSH hybrid ML-KEM KEX** ships in 26.1+ on Cisco 8000 Secure Routers, opt-in and non-FIPS. IR1800 and ESR6300 guides document the same feature.
- MACsec PQC (ML-KEM in the TLS 1.3 handshake) ships in 26.2.1, per the Catalyst 9300 release notes: https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9300/software/release/26-2/release_notes/ol-26-2-x-9300.html. Broader TLS PQC remains a roadmap item. See `references/pqc-security.md`.

## Actions

1. Configure `key config-key password-encrypt` + `password encryption aes` and keep the master key in a vault. Migrate every type 0/5/7 entry to type 6 or type 9.
2. On 26.1+ Secure Routers, add `mlkem768x25519-sha256` ahead of classical KEX in `ip ssh server algorithm kex`. Keep a classical fallback, and avoid it on FIPS-mode devices.
3. Add `pqc mlkem768 optional` (then `required`) to IKEv2 proposals. Use `ppk manual` toward peers without ML-KEM.
4. Disable the cleartext HTTP server. Restrict HTTPS, RESTCONF and gNMI to the management VRF.
5. Use MACsec `gcm-aes-xpn-256` with high-entropy static CAKs on untrusted links.

## Verification gaps

- PQ SSH on Catalyst 9000 switches and other non-8000 IOS XE platforms: the configuration guide names only C8100 to C8500, plus the IR1800/ESR6300 guides (search titles). Not confirmed for Catalyst 9000.
- TLS hybrid groups for HTTPS/RESTCONF/gNMI: not documented as of 2026-12-05.
- The type 8 algorithm is not named on the 17.13 Catalyst 9400 page fetched.

## Sources

- https://www.cisco.com/c/en/us/td/docs/routers/ios-xe/security-vpn/security-vpn/pqc-for-ssh.html (fetched 2026-12-05; updated 2026-09-28)
- https://www.cisco.com/c/en/us/td/docs/switches/lan/catalyst9400/software/release/17-13/configuration_guide/sec/b_1713_sec_9400_cg/controlling_switch_access_with_passwords_and_privilege_levels.html (fetched 2026-12-05)
- https://www.cisco.com/c/en/us/td/docs/routers/ios-xe/security-vpn/security-vpn/m-pqc-ikev2.html (located via search 2026-12-05, not fetched)
- https://www.cisco.com/c/en/us/td/docs/IIOT/routers/embedded/6300/software/config/b_ESR6300_config/pqc-for-ssh.html (located via search 2026-12-05, not fetched)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (fetched 2026-12-04 by the `ipsec` pass)
- https://blogs.cisco.com/developer/ml-dsa-certificates-on-cisco-routers-ipsec-series-part-10 (located via search 2026-12-05, not fetched)
