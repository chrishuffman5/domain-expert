# SELinux Encryption and Post-Quantum Status

> Baseline compiled 2026-12-05. SELinux performs no cryptography; this file records what it touches. Documentation baseline, not a runtime audit.

Read this for: how SELinux interacts with encrypted storage, TLS/SSH key files and crypto-policy changes.

## Storage encryption

- SELinux stores no data needing encryption beyond its own policy store (`/etc/selinux/<policy>/`), which holds no secrets. File labels are xattrs on the (possibly LUKS-encrypted) filesystem.
- Disk encryption is the distro's job (LUKS2 on RHEL, see `rhel`; on SLES 16, where SELinux is the enforcing default except SLES for SAP, see `sles`). SELinux confines who can read keyfiles and `/etc/crypttab` targets; it does not protect data at rest.

## Transport encryption

- SELinux does not terminate TLS or SSH. Labeled IPsec and NetLabel/CIPSO carry security labels across the network; labeled IPsec inherits the kernel IPsec ciphers.
- TLS/SSH defaults come from the distro crypto policy (`rhel`, `sles`).
- Key and certificate files need correct types (for example `cert_t`, `sshd_key_t`, or `httpd_config_t` paths). New key locations after a crypto upgrade cause AVC denials, which look like TLS failures.

## Post-quantum status

- No SELinux PQC setting. PQC posture comes from the RHEL crypto policy and libraries (see `rhel`). Policy modules shipped as RPMs are trusted through RPM signatures (RHEL 10.1+ adds hybrid ML-DSA-87+Ed448 signatures, per the `rhel` skill's Red Hat sources).

## Actions

1. Ship custom policy modules as signed RPMs, not ad-hoc `semodule -i`.
2. After crypto or PQC upgrades, fix new key/cert paths with `semanage fcontext` + `restorecon`; never go permissive.
3. Keep labeled IPsec on strong ciphers through the system crypto policy rather than per-SA overrides.

## Verification gaps

- No Red Hat or SELinux Project page was fetched in this pass; exact file types for key material should be checked with `semanage fcontext -l` on the host.

## Sources

- https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html-single/using_selinux/index (located via search 2026-12-05, not fetched)
- https://documentation.suse.com/sles/16.0/html/SLE-comparison/index.html (fetched 2026-12-05; SELinux enforcing by default on SUSE Linux 16)
