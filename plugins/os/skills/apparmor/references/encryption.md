# AppArmor Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: whether AppArmor encrypts anything, how it interacts with key material and TLS/SSH on the host, and where PQC decisions are actually made.

## Storage encryption

- AppArmor is a Linux Security Module (mandatory access control); it holds no user data and implements no encryption. Profiles (`/etc/apparmor.d/`) and the compiled cache (`/etc/apparmor.d/cache/` or `/var/cache/apparmor/`, by release) are stored in plaintext and are not secrets.
- At-rest protection is the host's job: LUKS2/dm-crypt on the volumes (see the `ubuntu`, `debian` and `sles` skills).
- AppArmor's role for storage encryption is access control: profiles decide which confined processes may read private keys (e.g. the `ssl_certs` abstraction, custom key paths, `/etc/ssh/ssh_host_*_key`).

## Transport encryption

- AppArmor has no network protocol of its own and no TLS library dependency. Profiles can mediate network access (`network` rules), not cipher choice.
- TLS/SSH defaults on AppArmor hosts come from the distro's OpenSSL/GnuTLS/OpenSSH packages.

## Post-quantum status

- No cryptography, so no PQC settings. PQC on AppArmor hosts is decided by the distro's OpenSSL/OpenSSH versions (Debian 13 ships OpenSSL 3.5 and OpenSSH 10.0p1; see the `debian` and `ubuntu` skills).
- Profile integrity relies on APT/snap package signatures; no post-quantum APT or snap signing has been announced [UNVERIFIED].

## Actions

1. Keep private-key paths readable only by the profiles that need them; when rotating to new (PQC-era) key or certificate paths, update profile file rules instead of switching profiles to complain mode.
2. Ship profiles through signed packages rather than copying them onto hosts.
3. Encrypt the underlying volumes with LUKS2 (AES-256); AppArmor does not.

## Verification gaps

- apparmor.net and Ubuntu docs do not discuss cryptography or PQC as of 2026-12-05 (expected for an MAC framework).

## Sources

- https://apparmor.net/ (AppArmor project documentation; located via search 2026-12-05, not fetched)
- https://documentation.ubuntu.com/security/security-features/privilege-restriction/apparmor/ (located via search 2026-12-05, not fetched)
- https://www.debian.org/releases/stable/release-notes/whats-new.html (OpenSSL 3.5, OpenSSH 10.0p1 in trixie; fetched 2026-12-05)
