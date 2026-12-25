# Rocky Linux / AlmaLinux Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running minor release (`cat /etc/rocky-release /etc/almalinux-release`).

Read this for: disk encryption and TLS/SSH defaults on the RHEL rebuilds and what differs from RHEL (signing keys, FIPS certificates, PQC timing). The crypto stack itself is RHEL's: use the `rhel` skill's `references/encryption.md` for LUKS2 and crypto-policy detail rather than duplicating it.

## Storage encryption

- Same as RHEL: LUKS2 via cryptsetup, off unless chosen at install; Red Hat's documented defaults are `aes-xts-plain64` with a 512-bit key, up to 32 LUKS2 key slots, Clevis (Tang/TPM 2.0) for unattended unlock. Rebuilds ship the same packages from RHEL sources.
- Rebuild-specific state at rest: repo trust is the distro's own GPG keys (`RPM-GPG-KEY-Rocky-*`, `RPM-GPG-KEY-AlmaLinux-*`), not Red Hat's. AlmaLinux 9.7 documents verifying media with `RPM-GPG-KEY-AlmaLinux-9`.
- AES-256 LUKS is symmetric and not Shor-exposed (Red Hat lists it PQ-Ready).

## Transport encryption

- Same system-wide crypto policies as RHEL (`update-crypto-policies`: `DEFAULT`, `LEGACY`, `FUTURE`, `FIPS`; subpolicies such as `NO-PQ`, `PQ`): DEFAULT allows only TLS 1.2/1.3, RSA/DH >= 2048, no SHA-1 signatures. OpenSSL, GnuTLS, NSS, OpenSSH and libreswan follow the policy unless an app overrides it.
- Channels: dnf to the distro mirrors (TLS; package integrity rests on GPG signatures, not on the mirror's TLS), SSH, Cockpit, IPsec.
- **FIPS:** AlmaLinux 9.7 removed `openssl-fips-provider` ("RHEL specific package with FIPS certified openssl binaries"), so rebuild FIPS mode does not carry Red Hat's certificate; check each project's own FIPS 140-3 status before claiming compliance.

## Post-quantum status

- Rocky Linux 10.1 "now prioritizes post-quantum over classical algorithms in OpenSSL" and enables PQ algorithms in more libraries and policies including GnuTLS; AlmaLinux 10.1 ships OpenSSL 3.5 with ML-KEM, ML-DSA, SLH-DSA and RPMv6 signatures.
- AlmaLinux 9.7: OpenSSL 3.5 with ML-KEM/ML-DSA/SLH-DSA and a `PQ` crypto-policy subpolicy (opt-in, as RHEL 9.7 `DEFAULT:PQ`).
- 10.0 is Technology Preview (`DEFAULT:TEST-PQ`); 8.x has none.
- Detail, rebuild signing keys, shims and gaps: `pqc-security.md`.

## Actions

1. Encrypt data volumes with LUKS2 and bind Clevis for unattended servers, as on RHEL.
2. Keep `DEFAULT` and move HNDL-exposed hosts to 10.1+ (or 9.7 with `DEFAULT:PQ`); never mix RHEL repos in to get newer crypto.
3. Verify FIPS status per distro and release; do not assume Red Hat's FIPS certificates apply.
4. Keep `gpgcheck=1` on every repo; TLS to mirrors is not the integrity control.

## Verification gaps

- Rocky Linux 9.7 release notes were not fetched this pass; 9.7 parity for Rocky is inferred from RHEL sources.
- Neither project's fetched notes state LUKS defaults. Rocky 9.9/10.3 ship a PQC package signing key (see `pqc-security.md`); none was found for AlmaLinux.

## Sources

- https://rockylinux.org/news/rocky-linux-10-1-ga-release (fetched 2026-12-05)
- https://wiki.almalinux.org/release-notes/9.7.html (fetched 2026-12-05)
- https://almalinux.org/blog/2025-11-24-almalinux_101_release/ (fetched 2026-12-04)
- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/security_hardening/index (fetched 2026-12-05; upstream crypto policies)
- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/managing_storage_devices/encrypting-block-devices-using-luks_managing-storage-devices (fetched 2026-12-05; upstream LUKS defaults)
- https://access.redhat.com/security/pqc/rhel (fetched 2026-12-05)
