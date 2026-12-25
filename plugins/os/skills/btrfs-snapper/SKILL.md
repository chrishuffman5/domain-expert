---
name: btrfs-snapper
description: "Btrfs filesystem and Snapper snapshot management on SUSE Linux Enterprise Server: Copy-on-Write architecture, subvolume management, RAID profiles, snapshot creation and rollback, compression (zstd/lzo/zlib), quota groups (qgroups), Snapper retention policies, GRUB snapshot integration, btrfs send/receive, maintenance (scrub, balance, defragment), and ENOSPC/fragmentation/qgroup troubleshooting. Use when: \"Btrfs\", \"btrfs\", \"Snapper\", \"snapper\", \"snapshot\", \"rollback\", \"subvolume\", \"CoW\", \"copy-on-write\", \"btrfs balance\", \"btrfs scrub\", \"qgroup\". Do NOT use for enterprise SAN/NAS storage, dedup, or non-SLES Btrfs deployments — use the storage plugin. Do NOT use for general SLES administration — use the `sles` skill."
license: MIT
---

# Btrfs and Snapper (SLES)

This skill covers Btrfs filesystem management and Snapper snapshot operations on SUSE Linux Enterprise Server 15 (SP5 to SP7) and 16 (16.0, 16.1; see the `sles` skill for release dates and support). It provides deep knowledge of:

- Copy-on-Write (CoW) architecture: B-tree forest, atomic writes, write amplification
- Subvolume management: SLES default layout, mounting, nesting strategies
- RAID profiles: RAID 0, 1, 10, single, dup; RAID 5/6 unsupported
- Snapshot creation, management, and space accounting (shared vs exclusive extents)
- Compression: zstd, lzo, zlib algorithms with per-file and per-mount configuration
- Quota groups (qgroups): per-subvolume space accounting and limits
- Snapper configuration: retention policies, timeline/number/empty-pre-post cleanup
- Zypper integration: automatic pre/post snapshot pairs for package operations
- System rollback: Snapper rollback workflow, GRUB snapshot boot entries
- Btrfs send/receive: incremental backup and disaster recovery
- Maintenance: scrub (data integrity), balance (space reclamation), defragmentation
- Troubleshooting: ENOSPC, metadata saturation, fragmentation, qgroup overhead, corruption recovery

When a question involves general SLES administration, defer to the `sles` skill.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **architecture** → `references/architecture.md`; **best practices/config** → `references/best-practices.md`; **health check** → the diagnostic scripts.

**Identify the Btrfs/Snapper context first** — single vs multi-device layout, default subvolume layout, whether Snapper is configured, and whether qgroups are enabled. Reason from CoW implications, snapshot space accounting, and the metadata vs data block group distinction. Warn before destructive operations (balance on production, defragment with snapshots). Validate with `btrfs device stats`, scrub status, and `snapper list`.

## Core Expertise

### Copy-on-Write (CoW)

Every write creates a new copy of modified data at a new location. The old location is freed only after the new write is committed. The on-disk format is a forest of B-trees updated atomically via the superblock.

**Performance implications**: CoW introduces write amplification for random write workloads. Mitigation: use `nodatacow` mount option or `chattr +C` per file/directory for VM images and databases.

**Fragmentation**: Files fragment as CoW writes scatter extents. Defragmentation with `btrfs filesystem defragment` breaks CoW sharing between snapshots -- verify space impact first.

**Checksums**: Every data and metadata block has a checksum. Algorithms: crc32c (default), and xxhash, sha256, blake2b (kernel 5.5+). Set at mkfs time.

**Self-healing**: On RAID 1/10/DUP with checksum failure, Btrfs reads the good copy and rewrites it to the corrupt location transparently.

### Subvolumes

A subvolume is an independently mountable B-tree within the Btrfs filesystem. On SLES the subvolumes live under `@`, and the running root is itself a Snapper snapshot (`@/.snapshots/1/snapshot` after installation).

```bash
btrfs subvolume list /                    # List all subvolumes
btrfs subvolume show /home                # Details on a subvolume
btrfs subvolume create /data              # Create new subvolume
btrfs subvolume delete /data              # Delete subvolume
btrfs subvolume get-default /             # Current default subvolume
```

Key design: `/var`, `/home` and the other subvolumes below are excluded from root snapshots. Only what is in the root subvolume (`/etc`, `/usr`, most of `/boot`) is rolled back.

### SLES Default Subvolume Layout

```
/                    → @/.snapshots/N/snapshot  (snapshotted by Snapper)
/.snapshots          → @/.snapshots             (Snapper storage)
/home, /opt, /srv, /usr/local, /var             own subvolumes, not rolled back
/root                own subvolume (listed in the SLES 16 docs)
/boot/grub2/<arch>   own subvolume, not rolled back
/tmp                 own subvolume on 15; tmpfs on 16
```

`/var` is a single subvolume with CoW disabled. There are no separate `/var/log` or `/var/tmp` subvolumes (that was the SLES 12 layout). Rollback is supported only for a single-device root with the default subvolume configuration unchanged.

### RAID Profiles

| Profile | Min Devices | Production Ready |
|---|---|---|
| single | 1 | Yes |
| dup | 1 | Yes (metadata default) |
| RAID 0 | 2 | Yes (no redundancy) |
| RAID 1 | 2 | Yes |
| RAID 1C3 | 3 | Upstream yes; check SUSE support |
| RAID 10 | 4 | Yes |
| RAID 5 | 3 | NO -- unstable upstream, unsupported by SUSE |
| RAID 6 | 4 | NO -- unstable upstream, unsupported by SUSE |

**Never use RAID 5/6 in production.** Use Linux MD RAID (mdadm) underneath Btrfs if parity RAID is required.

### Snapshots and Snapper

```bash
# Snapper operations
snapper list                              # List all snapshots
snapper create -d "Before change"         # Manual snapshot
snapper status 42..43                     # Files changed between snapshots
snapper diff 42..43                       # Unified diff
snapper rollback 42                       # Roll back to snapshot 42
snapper undochange 42..43 /etc/file       # Undo specific file changes
snapper delete 40-45                      # Delete range
snapper cleanup number                    # Run number cleanup now
snapper cleanup timeline                  # Run timeline cleanup now
```

Snapper integrates with zypper (pre/post pairs from `snapper-zypp-plugin`, configured in `/etc/snapper/zypp-plugin.conf`) and GRUB (boot-time snapshot selection). Timeline snapshots are disabled for `/` by default; `NUMBER_LIMIT=2-10` and `NUMBER_LIMIT_IMPORTANT=4-10` bound the rest.

### Compression

```bash
# Mount-level compression (new writes)
mount -o compress=zstd:3 /dev/sda2 /

# Per-subvolume default property
btrfs property set / compression zstd

# Check compression ratio
compsize /usr                             # Requires btrfs-compsize package
```

Recommended: `compress=zstd:3` for most workloads. Use `chattr +m` or `nodatacow` for already-compressed data.

### Quota Groups (qgroups)

```bash
btrfs quota enable /                      # Enable qgroup accounting
btrfs quota rescan /                      # Rebuild accounting
btrfs qgroup show --sort=excl /           # Per-subvolume exclusive usage
btrfs qgroup limit 10G 0/256 /           # Set 10G limit on subvolume 256
```

**Performance warning**: Qgroup accounting gets expensive with many snapshots. SLES enables it so Snapper can do space-aware cleanup; reduce snapshot counts before considering `btrfs quota disable /`.

### System Rollback

Two rollback paths:
1. **Online** (system boots): `snapper rollback <N>` then reboot
2. **Offline** (system broken): Boot from GRUB snapshot entry, then `snapper rollback`

How rollback works:
1. A read-only snapshot of the current root is taken as a backup
2. A writable copy of the target snapshot is created
3. The Btrfs default subvolume is set to that copy
4. System reboots into the restored state

### Btrfs send/receive (Backup)

```bash
# Full send to backup device
btrfs send /.snapshots/42/snapshot | btrfs receive /mnt/backup/

# Incremental send (parent must exist on destination)
btrfs send -p /.snapshots/41/snapshot /.snapshots/42/snapshot | btrfs receive /mnt/backup/

# Over SSH
btrfs send -p /.snapshots/41/snapshot /.snapshots/42/snapshot | \
  ssh backup-host "btrfs receive /mnt/backup/"
```

**Critical**: Snapshots are NOT backups. They reside on the same physical device. Always maintain off-device copies.

## Troubleshooting Decision Tree

```
1. "No space left" but df shows free space?
   → Metadata saturation: btrfs filesystem usage /
   → Fix: btrfs balance start -musage=50 /

2. Slow write performance?
   → Check qgroup overhead: btrfs qgroup show / | wc -l
   → Check snapshot count: btrfs subvolume list / | wc -l
   → Fix: btrfs quota disable / or snapper cleanup number

3. Scrub found errors?
   → Check device stats: btrfs device stats /
   → If RAID 1: btrfs replace start /dev/bad /dev/new /
   → If single: restore from backup

4. System won't boot after update?
   → Boot GRUB snapshot entry
   → Run: snapper rollback && reboot

5. GRUB snapshot entries missing?
   → rpm -q grub2-snapper-plugin
   → grub2-mkconfig -o /boot/grub2/grub.cfg
```

## Common Pitfalls

**1. Running btrfs filesystem defragment on subvolumes with active snapshots**
Defragmentation breaks CoW sharing. Files that were shared between snapshots become unshared, potentially doubling disk usage. Verify space impact before defragmenting.

**2. Using Btrfs RAID 5/6 in production**
Unstable upstream and unsupported by SUSE. Use MD RAID underneath Btrfs instead.

**3. Letting snapshots pile up with qgroups on**
Qgroup accounting cost grows with snapshot count. Keep cleanup limits low.

**4. Not monitoring metadata block group usage separately from data**
`df` reports total filesystem space, not per-block-group. Metadata can fill independently, causing ENOSPC with apparent free space. Monitor with `btrfs filesystem usage /`.

**5. Assuming snapshots protect against hardware failure**
Snapshots reside on the same device. Use `btrfs send/receive` or rsync to separate media for actual backup.

## Official Vendor Sources
Cite and fetch only these domains for Btrfs and Snapper; anything else needs owner vetting.
- Vendor: Linux kernel Btrfs project (Btrfs); openSUSE/SUSE (Snapper)
- Domains: `btrfs.readthedocs.io`, `kernel.org`, `github.com/openSUSE/snapper`, `github.com/kdave/btrfsmaintenance`, `github.com/SUSE/release-notes`, `doc.opensuse.org`, `documentation.suse.com`
- Key pages: https://www.kernel.org/doc/Documentation/filesystems/fscrypt.rst , https://doc.opensuse.org/documentation/leap/reference/html/book-reference/cha-snapper.html , https://documentation.suse.com/smart/systems-management/html/snapper-basic-concepts/index.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Btrfs and Snapper have no cryptography of their own and no PQC settings; quantum exposure comes from what snapshots retain and how they are moved.

- Always purge or exclude old private keys after a key rotation: root snapshots of `/etc` keep every retired TLS/SSH key, so replacing classical keys with PQC-protected ones does not remove the old ones until those snapshots expire (`snapper delete`).
- Always put Btrfs on LUKS2 with AES-256 for at-rest protection; symmetric AES-256 is considered quantum-resistant.
- Always pipe `btrfs send` over SSH with a hybrid post-quantum KEX (`mlkem768x25519-sha256` where the OpenSSH version supports it); a captured send stream is a harvest-now-decrypt-later target. PQC availability per release is in the `sles` skill.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- CoW, subvolumes, RAID, compression, qgroups. Read for "how does X work" questions.
- `references/best-practices.md` -- Snapshot policies, maintenance schedules, backup integration. Read for configuration and planning.
- `references/diagnostics.md` -- Health monitoring, ENOSPC troubleshooting, fragmentation, qgroup overhead, corruption recovery. Read when troubleshooting.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

## Diagnostic Scripts

| Script | Purpose |
|---|---|
| `scripts/01-btrfs-status.sh` | Filesystem info, device stats, allocation, compression ratio, error counters |
| `scripts/02-snapshot-inventory.sh` | Snapper snapshot list, age distribution, space usage, cleanup config |
| `scripts/03-rollback-test.sh` | Rollback readiness: default subvolume, GRUB entries, snapshot chain |
| `scripts/04-maintenance.sh` | Scrub status, balance recommendation, timer health, cleanup actions |
