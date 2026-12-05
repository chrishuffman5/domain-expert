# KVM/QEMU/libvirt Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running libvirt/QEMU build and host distribution. TLS and SSH come from the host's GnuTLS and OpenSSH.

## Storage encryption

- **Off by default**: libvirt and QEMU do not encrypt disk images unless configured. Options are host-level (LUKS/dm-crypt on the volume or filesystem), image-level (QEMU LUKS-format images or qcow2 with LUKS encryption, keyed via libvirt secrets), or in-guest encryption [UNVERIFIED: QEMU/libvirt storage-encryption pages not fetched this round].
- Never use legacy qcow2 AES (`encryption.format=aes`); prefer LUKS [UNVERIFIED on pages read].
- libvirt secrets (passphrases) are stored on the host; protect `/etc/libvirt/secrets` and prefer ephemeral/private secrets.
- Guest memory snapshots and saved-state files are plaintext on disk unless the backing storage is encrypted.

## Transport encryption

- **Migration data stream**: native transports "may or may not support encryption"; plain TCP migration is unencrypted.
  - **Native TLS**: `virsh migrate --tls` (`VIR_MIGRATE_TLS`); force it host-wide with `migrate_tls_force` in `/etc/libvirt/qemu.conf`.
  - **Tunnelled** (`VIR_MIGRATE_TUNNELLED`): always strongly encrypted through the libvirt RPC channel, at the cost of extra data copies.
- **libvirt remote access**: `qemu+tls://` (GnuTLS, x509, port 16514) or `qemu+ssh://` (OpenSSH). Avoid `qemu+tcp://` without SASL encryption.
- **Consoles**: VNC with TLS (GnuTLS) and SPICE with TLS are opt-in; library for SPICE is [UNVERIFIED].
- TLS priority follows GnuTLS system defaults (crypto-policies on RHEL/SLES) unless `tls_priority`/`priority=` overrides it; see `pqc-security.md`.

## Post-quantum status

- libvirt and QEMU publish no PQC feature of their own [UNVERIFIED]; the migration page does not mention GnuTLS groups or PQC.
- RHEL 10.1+ hosts get hybrid ML-KEM by default in GnuTLS and OpenSSH; RHEL 9.7 needs `DEFAULT:PQ`; Debian 13/Ubuntu 25.10+ get ML-KEM SSH; Debian/Ubuntu GnuTLS PQ is [UNVERIFIED]. Per-distribution matrix: `pqc-security.md`; distro detail in the `os` plugin `rhel`/`debian`/`ubuntu` skills.

## Actions

1. Set `migrate_tls_force = 1` in `qemu.conf` (or always use `--tls`/tunnelled migration) so guest memory never crosses the network in plaintext.
2. Use `qemu+tls://` or `qemu+ssh://` for remote management; never expose unencrypted `qemu+tcp://`.
3. Encrypt disk images or backing volumes with LUKS for any VM holding regulated data; keep passphrases in libvirt secrets, not in XML.
4. Do not override `tls_priority`/`priority=` or SSH `KexAlgorithms` in ways that drop ML-KEM groups; upgrade migration peers together.

## Verification gaps

- QEMU/libvirt storage encryption formats and secret handling, VNC/SPICE TLS defaults, the libvirt release that introduced `migrate_tls_force`: not fetched as of 2026-12-05.

## Sources

- https://libvirt.org/migration.html (fetched 2026-12-05)
- https://www.libvirt.org/manpages/virsh.html (located via search 2026-12-05, not fetched)
- https://access.redhat.com/security/pqc/rhel (cited in `pqc-security.md`, not re-fetched)
- https://www.debian.org/releases/stable/release-notes/whats-new.html (cited in `pqc-security.md`, not re-fetched)
