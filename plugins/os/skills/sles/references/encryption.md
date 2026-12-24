# SLES Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running service pack and maintenance updates.

Read this for: LUKS2/TPM disk encryption on SLES 15/16, crypto-policies, TLS/SSH defaults, and PQC per release.

## Storage encryption

- **Off by default**: encrypt at install (YaST Partitioner on 15, Agama on 16) or with `cryptsetup` afterwards.
- **SLES 15 SP6+**: YaST Partitioner supports LUKS2 with the Argon2 KDF; encrypted `/boot` needs GRUB2 2.06+ (see `references/versions/15-sp6.md`).
- **SLES 16 (x86-64)**: SUSE documents full disk encryption unlocked by the TPM via PCR policy (the comparison guide says "TPM v2.1 or later"). This is not available with Legacy BIOS, so boot in UEFI mode.
- Key location: TPM-sealed (SLES 16 FDE) or passphrase/keyfile in the LUKS header. Keep recovery passphrases off-host.
- Swap and hibernation images are only protected when swap sits inside the encrypted stack; the fetched SUSE pages do not describe swap handling.
- Btrfs snapshots inherit the encryption of the volume they sit on (see the `btrfs-snapper` skill).

## Transport encryption

- **System crypto-policies** (`update-crypto-policies`: DEFAULT, FUTURE, LEGACY, FIPS) set OpenSSL, GnuTLS, NSS and OpenSSH defaults. SLES 16 re-enabled the X25519 group in the DEFAULT policy so hybrid PQ SSH KEX works.
- **TLS**: OpenSSL 3 on SLES 16 (version not stated in the release notes; legacy algorithms such as MD2 need the legacy provider explicitly). OpenSSL 3.1.4 on 15 SP6/SP7. 15 SP5 deprecated TLS 1.0/1.1.
- **SSH**: SLES 16 disables password-based root login by default (keys still work). On 15 SP6, OpenSSH 9.6 enforces the RSA key policy.
- **NFS over TLS** is available from 15 SP6. SELinux, not AppArmor, is the enforcing default on SLES 16.
- **FIPS**: SLES 16.0 is "prepared for" FIPS 140-3; validation "is not available" yet. FIPS mode disables SHA-1 and other algorithms.

## Post-quantum status

- **Correction (2026-12-05)**: the SLES 16.0 release notes state that the system-wide crypto policies "now enable post-quantum cryptography (PQC) key exchange algorithms for SSH connections" (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`). That supersedes the end-2025 blog statement that ML-KEM SSH KEX was not shipped.
- TLS: SUSE lists ML-KEM/ML-DSA/SLH-DSA and hybrid `x25519mlkem768` in OpenSSL/GnuTLS/NSS on SLES 16.0 (end-2025 blog). Whether hybrid is the TLS default is not stated. 15 SP6/SP7 get PQC only via the oqs provider, Go 1.24+ and NSS.
- Detail and verification: `references/pqc-security.md`.

## Actions

1. Encrypt at install (LUKS2 + Argon2; TPM-backed FDE on SLES 16 UEFI hosts), and escrow recovery passphrases before go-live.
2. Keep the DEFAULT (or FUTURE) crypto policy rather than per-service cipher pins, so PQ SSH KEX and TLS 1.2+ stay enforced centrally.
3. Plan SLES 16 as the PQC path; on 15 SP7 front TLS services with a PQC-capable proxy.
4. Verify with `ssh -Q kex | grep mlkem` and `openssl s_client -groups X25519MLKEM768` on the actual host.

## Verification gaps

- The SLES 16.0 release notes (read to ~100k of 109k characters) name neither the OpenSSL/OpenSSH versions nor the LUKS2/TPM FDE details, and say nothing on TLS 1.0/1.1.
- No SUSE FIPS 140-3 certificate covering ML-KEM/ML-DSA was found.

## Sources

- https://documentation.suse.com/releasenotes/sles/html/releasenotes_sles_16.0/ (fetched 2026-12-05; sections 5.15, 5.43, 5.65, 7.3.3)
- https://documentation.suse.com/sles/16.0/html/SLE-comparison/index.html (fetched 2026-12-05)
- https://www.suse.com/c/suse-state-of-and-strategy-for-post-quantum-cryptography-at-the-end-of-2025 (fetched 2026-12-04, not re-fetched)
