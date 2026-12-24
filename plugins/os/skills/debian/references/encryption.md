# Debian Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: LUKS/dm-crypt on Debian, system TLS and SSH defaults per release, hybrid ML-KEM on trixie, and what to fix before and after the bookworm-to-trixie upgrade.

## Storage encryption

- Off by default. Debian encrypts disks only if you choose encrypted partitioning at install time or set up LUKS yourself with `cryptsetup` (trixie ships cryptsetup 2.7, bookworm 2.6). The installer's guided "encrypted LVM" layout is the usual path [UNVERIFIED in this pass: not re-fetched].
- Key hierarchy: LUKS2 header keyslots wrap the volume key with passphrase- or keyfile-derived keys; `/etc/crypttab` maps volumes at boot. Optional TPM2 or FIDO2 unlock is via `systemd-cryptenroll` [UNVERIFIED for Debian-specific docs].
- Swap and hibernation: put swap inside the encrypted LVM/LUKS container (or use a random-key swap in `crypttab`), or hibernation images and swapped pages land on disk in plaintext.
- `/boot` is typically unencrypted on Debian layouts; Secure Boot (shim/MOK) protects its integrity, not confidentiality.
- Symmetric AES-256 (XTS) is not Shor-exposed; keep LUKS2 with AES-256 rather than re-keying for PQC.

## Transport encryption

- No system-wide crypto policy (unlike RHEL): each service inherits upstream library defaults plus any per-service overrides.
- TLS libraries: OpenSSL (most daemons, curl, APT HTTPS transport), GnuTLS for some packages. Versions: bookworm OpenSSL 3.0, trixie OpenSSL 3.5.
- SSH: bookworm OpenSSH 9.2p1, trixie OpenSSH 10.0p1. OpenSSH 10.0 uses `mlkem768x25519-sha256` key agreement by default; OpenSSH 10.1+ warns when a non-PQ KEX is negotiated (`WarnWeakCrypto`), which applies only if a newer OpenSSH arrives via backports.
- Require TLS per service (nginx `ssl_protocols`, Apache `SSLProtocol`, Postfix `smtpd_tls_security_level`); there is no global switch.

## Post-quantum status

- Debian 13 trixie: OpenSSL 3.5 default TLS 1.3 groups include hybrid `X25519MLKEM768`; OpenSSH 10.0 defaults to `mlkem768x25519-sha256`. Nothing to enable; the risk is old hardening snippets that pin groups/KEX and silently remove PQC.
- Debian 12 bookworm: OpenSSL 3.0, no ML-KEM in TLS; no backport.
- Debian publishes no PQC roadmap; no PQ APT archive signing announced [UNVERIFIED].
- Full matrix, config and verification: `references/pqc-security.md`.

## Actions

1. Upgrade to trixie for hybrid ML-KEM TLS and SSH; treat bookworm TLS services as classical and front them with a trixie proxy if they must stay.
2. Grep `/etc` for pinned `KexAlgorithms`, `ssl_ecdh_curve`, `Groups` and keep the hybrid first with a classical fallback.
3. Encrypt all volumes, including swap, with LUKS2 AES-256 at install time; retrofitting an unencrypted root is a reinstall-class change.
4. Use `ssh -Q kex`, `openssl list -kem-algorithms` and `openssl s_client -groups X25519MLKEM768` to verify per host.

## Verification gaps

- Debian's default `openssl.cnf` MinProtocol/SECLEVEL and the trixie GnuTLS hybrid-group support were not checked in a Debian source as of 2026-12-05.
- The trixie release notes list package versions but say nothing about post-quantum defaults; PQ behavior is upstream behavior.

## Sources

- https://www.debian.org/releases/stable/release-notes/whats-new.html (OpenSSL 3.0 to 3.5, OpenSSH 9.2p1 to 10.0p1, Cryptsetup 2.6 to 2.7; fetched 2026-12-05)
- https://www.openssh.org/releasenotes.html (OpenSSH 10.0 default `mlkem768x25519-sha256`; 10.1 `WarnWeakCrypto`; fetched 2026-12-05)
- https://openssl-library.org/ (OpenSSL 3.5 default group list includes X25519MLKEM768; repo-wide verified fact, not re-fetched 2026-12-05)
