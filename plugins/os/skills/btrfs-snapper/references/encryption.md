# Btrfs and Snapper Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: encrypting Btrfs volumes, snapshot retention of old keys, protecting `btrfs send` streams, and PQC exposure.

## Storage encryption

- **Btrfs has no native encryption in mainline Linux.** The kernel fscrypt documentation lists support for "ext4, F2FS, UBIFS, and CephFS" only; btrfs fscrypt integration exists as upstream patch series (linux-btrfs list) but is not in the documented support list. Never tell a user to enable fscrypt on Btrfs.
- Supported pattern: Btrfs on top of LUKS2/dm-crypt (per device for multi-device RAID; every member must be unlocked before mount). For installer-level encrypted root on SLES, see the `sles` skill.
- Snapper stores snapshots as read-only Btrfs subvolumes on the same filesystem, so they inherit the underlying LUKS encryption and nothing more. Snapper configs (`/etc/snapper/configs/`) hold no secrets.
- Snapshots of `/etc` retain every retired private key (TLS, SSH host keys) until the snapshot is deleted; key rotation is not complete until those snapshots expire.
- `btrfs send` streams and `btrfs receive` targets are plaintext: an external backup disk needs its own LUKS container.

## Transport encryption

- Btrfs and Snapper have no network protocol. `btrfs send | ssh host btrfs receive` relies entirely on SSH; key exchange is whatever the two hosts' OpenSSH negotiates.
- OpenSSH 10.0+ defaults to the hybrid `mlkem768x25519-sha256` key agreement (documented with sources in the `debian` skill); per-release OpenSSH versions for SLES are in the `sles` skill.

## Post-quantum status

- No cryptography of their own, so no PQC settings.
- Quantum exposure is (a) send streams captured in transit (harvest-now-decrypt-later; mitigated by a PQ-hybrid SSH KEX) and (b) old classical keys retained in snapshots.
- LUKS2 with AES-256 is symmetric and not Shor-exposed.

## Actions

1. Put every Btrfs device on LUKS2 (AES-256 XTS) and encrypt backup targets that receive `btrfs send` streams.
2. Send over SSH with OpenSSH 10+ on both ends (hybrid ML-KEM KEX by default); never over netcat or unencrypted mbuffer links.
3. After a key rotation, delete or let expire the snapper snapshots that still contain the old private keys (`snapper list`, `snapper delete`).
4. Exclude secret-bearing paths you do not want retained from snapshot subvolumes where your rollback design allows it.

## Verification gaps

- No btrfs.readthedocs.io statement on fscrypt timing was fetched; status above comes from the kernel fscrypt document (2026-12-05).
- Snapper documentation does not discuss encryption (expected).

## Sources

- https://www.kernel.org/doc/Documentation/filesystems/fscrypt.rst (supported filesystems list; fetched 2026-12-05)
- https://doc.opensuse.org/documentation/leap/reference/html/book-reference/cha-snapper.html (Snapper reference; located via search 2026-12-05, not fetched)
- https://github.com/openSUSE/snapper (Snapper upstream; located via search 2026-12-05, not fetched)
