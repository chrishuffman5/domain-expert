# Ubuntu Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running release and package versions.

Read this for: Ubuntu disk encryption (LUKS, TPM-backed FDE), system TLS/SSH defaults per LTS, and hybrid ML-KEM status.

## Storage encryption

- **Off unless chosen at install**: the installer offers passphrase full-disk encryption (dm-crypt/LUKS), but no fetched Canonical page states the default, the LUKS version or the cipher [UNVERIFIED]. Swap inside the encrypted volume is covered; a separate plain swap partition is not.
- **TPM-backed FDE**: experimental on 24.04 Desktop and **GA in 26.04 LTS** (installer option). The disk unlocks automatically when the TPM verifies the boot chain is untampered. Recovery-key handling during firmware updates is surfaced before the reboot. Canonical says "some limitations remain"; check them before fleet use.
- Key location: TPM-sealed key (TPM/FDE) or passphrase-derived key in the LUKS header. Escrow recovery keys yourself; Canonical's fetched pages describe no central escrow service.
- Server/cloud images: no default disk encryption; use the cloud provider's volume encryption or LUKS on data volumes.

## Transport encryption

- **TLS library**: OpenSSL. 26.04 ships OpenSSL 3.5.5 (USN-8414-1 lists `3.5.5-1ubuntu3.2`); 24.04 has 3.0.13 and 22.04 has 3.0.2. APT on 26.04 moved from GnuTLS/gcrypt to OpenSSL for TLS and hashing.
- Server defaults on 26.04: Apache disables TLS 1.0/1.1, and Nginx defaults to TLS 1.2/1.3 (Canonical 26.04 security post). The system-wide OpenSSL floor is not stated in the fetched pages.
- **SSH**: 26.04 ships OpenSSH 10.2p1 with hybrid `mlkem768x25519-sha256` available by default and DSA removed. 24.04 ships 9.6p1 (`sntrup761x25519-sha512` default).
- **OpenLDAP on 26.04**: `olcTLSCipherSuite` / `TLS_CIPHER_SUITE` now take OpenSSL cipher strings, and leftover GnuTLS strings stop slapd from starting.
- Snaps and Go/Rust binaries bring their own TLS stacks; they do not follow system OpenSSL.

## Post-quantum status

- 26.04: OpenSSL 3.5 (default groups include `X25519MLKEM768`) and OpenSSH 10.2 (`mlkem768x25519-sha256`). Hybrid PQ key exchange works with no migration toggle.
- 22.04/24.04: OpenSSL 3.0, no ML-KEM. 24.04 SSH uses the NTRU Prime hybrid.
- No PQ signatures for the APT archive, snaps or Secure Boot have been announced. Matrix and verification: `references/pqc-security.md`.

## Actions

1. Choose LUKS (or TPM-backed FDE on 26.04 Desktop) at install time; retrofitting encryption to a root disk means a reinstall or offline conversion.
2. Store LUKS/TPM-FDE recovery keys outside the machine before firmware or Secure Boot updates.
3. Treat 26.04 as the PQC migration for TLS and SSH, and never pin classical-only `KexAlgorithms` or `ssl_ecdh_curve` there.
4. Fix OpenLDAP cipher strings and audit hardening snippets before upgrading 24.04 to 26.04.
5. Configure TLS separately for snaps, Go and Java services; they ignore the OpenSSL defaults.

## Verification gaps

- The 26.04 release notes and Canonical security post do not name the OpenSSL version (taken from USN-8414-1) or state that hybrid ML-KEM is the TLS default (inferred from upstream OpenSSL 3.5 defaults).
- LUKS version and cipher defaults for the installer are not stated in the fetched pages.
- No Ubuntu FIPS module covering ML-KEM/ML-DSA was found.

## Sources

- https://documentation.ubuntu.com/release-notes/26.04/summary-for-lts-users/ (fetched 2026-12-05)
- https://canonical.com/blog/ubuntu-26-04-lts-security-updates (fetched 2026-12-05)
- https://ubuntu.com/security/notices/USN-8414-1 (fetched 2026-12-05; openssl package versions per release)
