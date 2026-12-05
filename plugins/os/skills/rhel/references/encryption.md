# RHEL Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running minor release (`cat /etc/redhat-release`).

Read this for: LUKS2 disk encryption, system-wide crypto policies (TLS/SSH/IPsec defaults), FIPS mode, and where PQC sits. Deep PQC detail lives in `pqc-security.md`.

## Storage encryption

- **Off by default.** Block-device encryption is LUKS (dm-crypt), chosen at install or with `cryptsetup luksFormat`; RHEL does not encrypt disks unless you ask it to.
- Defaults (RHEL 9 storage guide): format **LUKS2**, cipher **`aes-xts-plain64`**, key size **512 bits** (AES-256 in XTS). LUKS1 has 8 key slots, LUKS2 up to 32, so add a backup passphrase or recovery key before retiring one.
- Key protectors: passphrase key slots; Clevis policy-based decryption (NBDE/Tang, TPM 2.0) binds additional slots for unattended boot. A LUKS1 device bound by Clevis cannot be converted to LUKS2 in place.
- LUKS protects data only while the system is off; it is not file-level encryption and does nothing for running hosts, backups copied off the host, or snapshots on remote storage.
- Red Hat lists AES-256 LUKS as PQ-Ready on all RHEL versions (symmetric; no Shor exposure).
- Secrets on disk outside LUKS (keytabs, TLS private keys in `/etc/pki`, IdM/Dogtag keys) rely on file permissions and SELinux, not encryption.

## Transport encryption

- **System-wide crypto policies** (`update-crypto-policies`) configure TLS, IPsec, SSH, DNSSEC and Kerberos for OpenSSL, GnuTLS, NSS (libgcrypt is the exception). Predefined levels: `DEFAULT`, `LEGACY`, `FUTURE`, `FIPS`; subpolicies include `NO-PQ`, `AD-SUPPORT`, `OSPP`.
- `DEFAULT`: TLS 1.2 and 1.3 only (TLS 1.1 and older are off in every predefined policy), RSA/DH >= 2048 bits, no RSA key exchange in TLS, no SHA-1 signatures. `FUTURE` raises RSA/DH to 3072 and drops 128-bit and CBC ciphers (interop risk). `LEGACY` re-allows SHA-1 outside TLS and CBC SSH ciphers.
- Opt-outs: OpenSSH, curl, wget and Libreswan can override the policy per application; Firefox can only be further restricted. Per-app overrides drift from the policy and silently lose PQC on 10.1+.
- Setting `FIPS` policy alone does not make a host FIPS-compliant; enable FIPS mode at install.
- Channels to remember: SSH (OpenSSH), dnf to the Red Hat CDN and Satellite, IdM/Kerberos, the Cockpit web console, libreswan IKEv2; all inherit the active policy unless the app opts out.

## Post-quantum status

- RHEL 10.1+: PQC is enabled by default in all predefined policy levels; hybrid ML-KEM is preferred for TLS 1.3 (OpenSSL 3.5, GnuTLS, NSS, Go) and SSH (`mlkem768x25519-sha256`). Opt out with `DEFAULT:NO-PQ` + reboot.
- RHEL 9.7: opt-in `DEFAULT:PQ` (OpenSSL/NSS; no SSH ML-KEM). RHEL 10.0: Technology Preview `DEFAULT:TEST-PQ`. RHEL 8: none.
- RHEL 10.2: more OpenSSH hybrids, ML-KEM in the initial IKEv2 exchange (no PQ re-key), PQ-capable Podman image signing.
- FIPS: PQC primitives are not yet FIPS-validated; strict-FIPS hosts choose between FIPS and full PQC (only `SecP256r1MLKEM768`/`SecP384r1MLKEM1024` work in FIPS mode).
- Full matrix, names and verification: `pqc-security.md`; host audit: `scripts/versions/10/11-pqc-crypto-audit.sh`.

## Actions

1. Encrypt data volumes with LUKS2 at install and bind Clevis (Tang/TPM 2.0) for servers that must boot unattended; escrow a recovery passphrase.
2. Keep `DEFAULT` (or `FUTURE` where peers allow); change behavior with a policy module, never per-service cipher/KEX lists.
3. Move HNDL-exposed hosts to 10.1+ (or 9.7 with `DEFAULT:PQ`); use `NO-PQ` only for a proven interop break.
4. Enable FIPS mode at install where mandated, and test with the NIST-curve hybrids.
5. Encrypt backups and replicas separately; LUKS does not follow data off the host.

## Verification gaps

- The RHEL 10 LUKS chapter page fetched 2026-12-05 returned only its table of contents; defaults above are from the RHEL 9 chapter. Confirm RHEL 10 defaults with `cryptsetup --help` (shows compiled-in defaults).
- PBKDF default (argon2id vs pbkdf2) and FIPS-mode LUKS behavior: not stated in the fetched pages.
- Java and Go policy coverage: not stated in the RHEL 10 Security hardening page (the PQC page states Go negotiates PQC TLS out of the box).

## Sources

- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/security_hardening/index (fetched 2026-12-05)
- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/managing_storage_devices/encrypting-block-devices-using-luks_managing-storage-devices (fetched 2026-12-05)
- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/managing_storage_devices/encrypting-block-devices-by-using-luks (fetched 2026-12-05; table of contents only)
- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-05)
- PQC sources: see `pqc-security.md`
