---
name: sles
description: "SUSE Linux Enterprise Server 15 (SP5 to SP7) and 16 (16.0, 16.1): module/extension system, YaST (15), Agama and Cockpit (16), zypper, Btrfs default filesystem, Snapper basics, Wicked networking, transactional updates, RMT mirroring, supportconfig, saptune, AppArmor, and SUSE-specific hardening. Use when: \"SLES\", \"SUSE\", \"SUSE Linux Enterprise\", \"zypper\", \"YaST\", \"Btrfs\", \"Snapper\", \"SUSEConnect\", \"Wicked\", \"SUSE Manager\", \"supportconfig\", \"transactional-update\", \"SLE Micro\". Do NOT use for deep Btrfs/Snapper internals (qgroups, send/receive, ENOSPC) — use the `btrfs-snapper` skill. Do NOT use for Pacemaker/Corosync HA clustering — use the `sles-ha-extension` skill."
license: MIT
---

# SUSE Linux Enterprise Server

This skill covers SUSE Linux Enterprise Server 15 SP5 to SP7 and SLES 16.0 and 16.1. The two major versions differ in installer, management tooling, networking, MAC system and repository layout, so establish the version before giving any command.

## Versions and Support (as of 2026-12-25, suse.com/lifecycle)

| Release | Released | General support ends | LTSS (15) / LTS (16) ends |
|---|---|---|---|
| **16.1** (latest) | 2026-11-10 | 2028-11-30 | 2031-11-30 |
| 16.0 | 2025-11-04 | 2027-11-30 | 2030-11-30 |
| 15 SP7 (latest 15) | 2025-06-17 | 2031-07-31 | 2034-07-31 |
| 15 SP6 | 2024-06-26 | ended 2025-12-31 | 2028-12-31 |
| 15 SP5 | 2023-06-20 | ended 2024-12-31 | 2027-12-31 |
| 15 SP4 | 2022-06-21 | ended 2023-12-31 | 2026-12-31 |

Recommend 16.1 or 15 SP7 for new deployments. Treat SP5 and SP6 as LTSS-only. Each 16 minor gets 24 months of general support; 16.6 is planned as the last, with 48 months.

## SLES 15 vs 16

| Area | SLES 15 | SLES 16 |
|---|---|---|
| Installer | YaST / AutoYaST | Agama (web, CLI, HTTP API; JSON/Jsonnet profiles; imports most AutoYaST profiles) |
| Administration | YaST | Cockpit (1:1), Ansible / SUSE Multi-Linux Manager (fleet). No YaST |
| Network | wicked (server), NetworkManager | NetworkManager only. No wicked, no `teamd` |
| MAC | AppArmor | SELinux, enforcing (permissive on SLES for SAP). No AppArmor |
| Repositories | Modules and extensions | No modules; extensions such as HA remain |
| cgroups | hybrid (SP5), v2 (SP6+) | v2 only |
| `/tmp` | Btrfs subvolume | tmpfs, lost at reboot |
| Hypervisor | KVM, Xen | KVM only (no Xen host or PV guest) |
| Init scripts | SysV deprecated | SysV removed |
| Kernel | 5.14 (SP5), 6.4 (SP6, SP7) | 6.12 |
| CPU baseline | x86-64 | x86-64-v2, POWER10, z15 |

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **optimization** → `references/best-practices.md`; **architecture** → `references/architecture.md`; **edition selection** → `references/editions.md`; **version differences or upgrades** → `references/versions/`; **administration** → the guidance below.

**Identify the version first** (`cat /etc/os-release`). The reference files other than `encryption.md`, `pqc-security.md` and `versions/16.*` are written around 15; check the 15 vs 16 table before applying them to 16. Apply SLES-specific reasoning, not generic Linux advice. Validate with `zypper`, `SUSEConnect`, `journalctl`, and `supportconfig`.

## Core Expertise

### Module and Extension System

SLES 15 adds functionality through **modules** (included in the subscription) and **extensions** (separately licensed). SLES 16 drops modules and separate Pool/Update channels; only extensions and per-minor-release repositories remain.

```bash
# Register with SUSE Customer Center (SCC), or against RMT with --url
SUSEConnect --regcode <ACTIVATION_KEY>
SUSEConnect --url https://rmt.example.com

SUSEConnect --list-extensions            # What can be activated on this host
SUSEConnect --status-text                # Registration state

# SLES 15: activate a module (no regcode) or a paid extension (regcode)
SUSEConnect -p sle-module-containers/15.7/x86_64
SUSEConnect -p sle-ha/15.7/x86_64 -r <HA_KEY>
SUSEConnect -d -p sle-module-containers/15.7/x86_64   # Deactivate

# SLES 16: extensions only
SUSEConnect -p sle-ha/16.0/x86_64 -r <HA_KEY>
```

Key 15 modules: Basesystem (required), Server Applications, Containers, Development Tools, Python 3, Systems Management, Public Cloud, HPC.

### YaST (SLES 15 only)

YaST is SLES 15's integrated system administration framework running in GUI, ncurses TUI, and command-line modes. Modules are independent packages installed on-demand.

```bash
# Launch YaST interactively
yast2

# Launch specific module directly
yast2 network
yast2 firewall
yast2 users

# Command-line administration (no TUI)
yast2 users list
yast2 firewall zones

# YaST log location
tail -f /var/log/YaST2/y2log
```

AutoYaST provides automated installation on 15 using XML control files.

### Agama and Cockpit (SLES 16)

Agama installs; it is not a management tool. Check converted AutoYaST profiles: compatibility is high but not drop-in.

```bash
agama config validate profile.json       # Validate an install profile
agama config show                        # Profile of the current installer session
zypper install -t pattern cockpit        # Web management, port 9090
systemctl enable --now cockpit.socket
```

### Zypper -- Package Management

Zypper is the primary package manager. SLES ships fixes as patches that you can filter by category and severity.

```bash
# Repository management
zypper repos --details                    # List all repos with priority and status
zypper refresh                            # Refresh all repo metadata

# Package operations
zypper install <package>                  # Install package
zypper update                             # Update all packages
zypper dup                                # Distribution upgrade (version migration)

# Patch operations (preferred for security compliance)
zypper patch                              # Apply all applicable patches
zypper patch --category security          # Security patches only
zypper patches --category security        # List pending security patches

# System state
zypper ps -s                              # Services needing restart
zypper needs-rebooting                    # Exit code 102 = reboot required, 0 = not
zypper verify                             # Verify package integrity

# Lock management
zypper addlock <package>                  # Prevent package from being modified
zypper locks                              # List all package locks
```

Prefer `zypper patch` for routine security compliance. Use `zypper dup` only for planned upgrades (15 to 16 goes through the Distribution Migration System, see below). Repository priority is numeric (lower = higher precedence, default 99).

### Btrfs Default Filesystem

SLES uses Btrfs as the default root filesystem, enabling rollbacks via Snapper. Root snapshots exclude `/var` (one subvolume, CoW disabled), `/home`, `/opt`, `/root`, `/srv`, `/usr/local` and the architecture-specific GRUB directory, so rollbacks keep that data. `/tmp` is its own subvolume on 15 and tmpfs on 16.

```bash
# Filesystem information
btrfs filesystem show /
btrfs filesystem df /                     # Usage by data/metadata type
btrfs filesystem usage /                  # Detailed space breakdown

# Device health
btrfs device stats /                      # Error counters (check for non-zero)
btrfs scrub start /                       # Start integrity scrub
btrfs scrub status /                      # Check scrub results

# Balance (reclaim space from underused block groups)
btrfs balance start -dusage=50 /          # Balance only chunks <50% used

# Quota groups (per-subvolume space accounting; Snapper uses them for space-aware cleanup)
btrfs quota enable /
btrfs qgroup show -reF /                  # Show per-subvolume exclusive usage
```

SUSE runs Btrfs maintenance via the `btrfsmaintenance` timers `btrfs-scrub.timer` and `btrfs-balance.timer`, configured in `/etc/sysconfig/btrfsmaintenance`. Use XFS for SAP HANA data/log volumes and high-IOPS workloads.

### Snapper -- Snapshot Management

Snapper takes pre/post snapshots around zypper transactions (`snapper-zypp-plugin`).

```bash
# List snapshots
snapper list

# Create manual snapshot
snapper create --description "Before config change"

# Show diff between snapshots
snapper status 42..43                     # File change summary
snapper diff 42..43                       # Unified diff

# Rollback to snapshot
snapper rollback 42                       # Sets snapshot as new default subvolume
# Then reboot

# Undo specific files from a snapshot
snapper undochange 42..43 /etc/nginx/nginx.conf

# Delete snapshots
snapper delete 40-45                      # Delete range

# Configuration
snapper get-config                        # Show Snapper config
```

Snapshots appear in the GRUB boot menu for boot-time rollback. Timeline snapshots are off for `/` by default; installation snapshots are bounded by `NUMBER_LIMIT` and `NUMBER_LIMIT_IMPORTANT` in `/etc/snapper/configs/root`.

### Networking

SLES 16 uses NetworkManager only (`nmcli`, `nmtui`; profiles in `/etc/NetworkManager/system-connections/`). Replace `teamd` setups with NetworkManager bonding before upgrading.

SLES 15 servers default to wicked, with configuration in `/etc/sysconfig/network/`:

```bash
wicked show all                           # Show all interfaces with status
wicked ifup eth0                          # Bring up with config from ifcfg-eth0
wicked ifreload eth0                      # Reload config without full cycle
wicked show-config                        # Effective configuration
journalctl -u wickedd.service             # Wicked daemon logs

nmcli connection show                     # NetworkManager (16, or 15 if selected)
```

### Transactional Updates

Transactional updates provide atomic OS updates using Btrfs snapshots with a read-only root filesystem. This is the update model for SUSE Linux Micro (formerly SLE Micro), MicroOS, and the SLES 16.1 immutable installation mode.

```bash
transactional-update                      # Apply all pending updates atomically
transactional-update patch                # Apply only security updates
transactional-update pkg install <pkg>    # Install a package (into next snapshot)
transactional-update rollback             # Rollback (reboot into previous snapshot)
```

The live root filesystem is not modified during the update process. On reboot, GRUB boots into the new snapshot.

### RMT -- Repository Mirroring Tool

RMT creates a local mirror of SUSE Customer Center repositories for air-gapped or bandwidth-limited environments.

```bash
# On the RMT server
rmt-cli sync                              # Sync metadata from SCC
rmt-cli products enable SLES/15.7/x86_64  # Enable mirroring for a product
rmt-cli mirror                            # Mirror enabled repos

# Client registration to RMT
SUSEConnect --url https://rmt.example.com
```

SLES 16 clients can register against RMT on SLES 15. SLES 16.1 also ships the RMT server itself.

### Security Overview

**SELinux** is the MAC system on SLES 16, enforcing by default (permissive on SLES for SAP, and set permissive when the system is configured for SAP software):

```bash
getenforce; sestatus                      # Mode and policy
ausearch -m avc -ts recent                # Recent denials
semanage fcontext -a -t httpd_sys_content_t "/srv/www2(/.*)?"
restorecon -Rv /srv/www2                  # Apply file contexts
```

**AppArmor** is the default on SLES 15:

```bash
aa-status                                 # Profiles and enforcement mode
aa-enforce /etc/apparmor.d/usr.sbin.nginx # Enforce a profile
aa-complain /etc/apparmor.d/usr.sbin.nginx # Log only
aa-logprof                                # Update profiles from audit events
```

On 16, password SSH login for root is disabled by default (keys work; `openssh-server-config-rootlogin` restores it), and `wheel` members authenticate to sudo with their own password.

**Crypto policies** apply system-wide cryptographic defaults:

```bash
update-crypto-policies --show             # Current policy
update-crypto-policies --set FUTURE       # DEFAULT, FUTURE, LEGACY, FIPS
```

**FIPS**: on 15, `fips-mode-setup --enable` (package `crypto-policies-scripts`) or the `fips=1` kernel parameter with `patterns-base-fips`. For 16, install with `fips=1` on the Agama boot line; SUSE states 16.0 is not yet FIPS 140-3 validated.

**firewalld** manages zone-based firewalling (replaced SuSEfirewall2 in SLES 15):

```bash
firewall-cmd --get-active-zones
firewall-cmd --list-all
firewall-cmd --permanent --add-service=https
firewall-cmd --reload
```

### SAP Tuning with saptune

```bash
saptune solution list                     # Available solutions
saptune solution apply HANA              # Apply SAP HANA tuning
saptune solution verify HANA             # Verify current tuning
saptune status                            # Check saptune status
saptune service enablestart               # Enable and start; stops competing sapconf/tuned
```

saptune applies SAP Note settings (sysctl, I/O scheduler, limits, THP and more). SLES 16 removes `sapconf` and the old `saptune daemon` and `simulate` actions. SAP software is not supported on 16.1 immutable mode.

## Common Pitfalls

**1. Running zypper update instead of zypper patch for routine patching**
`zypper update` updates individual packages to latest versions, which may introduce unintended changes. Use `zypper patch --category security` for controlled, SUSE-curated security compliance.

**2. Ignoring Btrfs metadata saturation (ENOSPC with free space showing)**
`df` shows data block group space, not metadata. When metadata block groups fill, Btrfs reports "No space left" even with data space available. Monitor with `btrfs filesystem usage /` and balance with `btrfs balance start -musage=50 /`.

**3. Treating Btrfs snapshots as backups**
Snapshots reside on the same physical device. A device failure destroys snapshots and live data simultaneously. Always maintain off-device backups using `btrfs send/receive` or rsync.

**4. Disabling the MAC system instead of troubleshooting denials**
Keep enforcing. On 16 read AVC records and fix labels or booleans; on 15 use `aa-complain` per profile and `aa-logprof`.

**5. Editing Wicked config files without wicked ifreload**
Changes to `/etc/sysconfig/network/ifcfg-*` are not picked up until `wicked ifreload <iface>` or `wicked ifup <iface>` is run. This applies to SLES 15 only; 16 has no wicked.

**6. Not registering modules before installing packages**
On SLES 15, a package in an unactivated module is reported as not found. Use `zypper search-packages` or `SUSEConnect --list-extensions` to find the module.

**7. Upgrading without a verified rollback path**
Always run `snapper create --description "Pre-SP-upgrade"` before `zypper dup`. If the upgrade fails, boot from the pre-upgrade GRUB snapshot entry and run `snapper rollback`.

**8. Hand-editing products for an upgrade**
Use `zypper migration` for 15 SP upgrades so every module moves together. Use the Distribution Migration System (`suse-migration-sle16-activation`) for 15 to 16; it is an offline, reboot-based upgrade. 16.1 accepts 15 SP5, SP6 and SP7 as sources.

**9. Disabling qgroups without considering Snapper**
Qgroups cost performance with many snapshots, but Snapper needs them for space-aware cleanup. Reduce snapshot counts first.

**10. No baseline performance data before SAP deployment**
Without a pre-SAP baseline from `saptune solution verify HANA` and `sar`, you cannot determine if saptune changes improved or degraded performance. Enable `sysstat.service` within the first week.

## Official Vendor Sources
Cite and fetch only these domains for SLES; anything else needs owner vetting.
- Vendor: SUSE
- Domains: `documentation.suse.com`, `www.suse.com`, `scc.suse.com`
- Key pages: https://documentation.suse.com/releasenotes/sles/html/releasenotes_sles_16.0/ , https://www.suse.com/lifecycle/ , https://github.com/SUSE/release-notes , https://documentation.suse.com/sles/16.0/html/SLE-comparison/index.html , https://www.suse.com/c/suse-state-of-and-strategy-for-post-quantum-cryptography-at-the-end-of-2025

## Post-Quantum Cryptography (PQC)

As of 2026-12, SUSE lists native ML-KEM/ML-DSA/SLH-DSA and hybrid `x25519mlkem768` TLS in OpenSSL, GnuTLS and mozilla-nss on SLES 16.0; SLES 15 SP6 (OpenSSL 3.1.4) and SP7 (OpenSSL 3.2.3) get PQC only via the oqs provider, Go 1.24+ and mozilla-nss. SLES 16.0's default crypto policy enables hybrid PQ SSH key exchange (`mlkem768x25519-sha256`, `sntrup761x25519-sha512`) per its release notes, superseding SUSE's end-2025 statement that ML-KEM SSH was not yet shipped.

- Always plan SLES 16 as the PQC path for TLS terminators, or front 15 SP7 services with a PQC-capable proxy.
- Never pin classical-only KEX or TLS group lists; keep the hybrid first and a classical fallback.
- Always verify negotiation with `openssl s_client -groups X25519MLKEM768`; SUSE has not documented PQC defaults or a PQ crypto-policies subpolicy.

Read `references/pqc-security.md` for the SUSE status table, config, verification and gaps. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 16.1 | `references/versions/16.1.md` | Immutable mode, RT kernel included, Python 3.14 short-term interpreter, RMT server, firewalld on by default, upgrade paths |
| 16.0 | `references/versions/16.0.md` | Agama, Cockpit, SELinux, NetworkManager only, no modules, removed packages, PQC SSH |
| 15 SP7 | `references/versions/15-sp7.md` | OpenSSL 3.2.3, Python 3.13 module, Valkey replaces Redis, Kea, removed packages |
| 15 SP6 (LTSS) | `references/versions/15-sp6.md` | Kernel 6.4, OpenSSL 3.1.4, cgroup v2, LUKS2, OpenSSH 9.6, NFS over TLS |
| 15 SP5 (LTSS) | `references/versions/15-sp5.md` | Kernel 5.14.21, Podman 4.3 with Netavark, NVMe-oF TCP boot, Python 3.11, 4096-bit signing key |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Module/extension system, YaST (15), zypper internals, Btrfs filesystem layout, networking, transactional updates, RMT architecture. Read for "how does X work" questions.
- `references/diagnostics.md` -- supportconfig, YaST logs, zypper diagnostics, system health indicators, Btrfs error analysis. Read when troubleshooting.
- `references/best-practices.md` -- AppArmor and SELinux hardening, patching workflow, SAP tuning with saptune, Live Patching, upgrade procedures, firewalld, crypto policies. Read for design and operations questions.
- `references/editions.md` -- SLES vs SLED vs SUSE Linux Micro, modules and extensions, lifecycle and LTSS, SLES for SAP Applications. Read for edition selection and licensing questions.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

## Diagnostic Scripts

Run these for rapid SLES assessment:

| Script | Purpose |
|---|---|
| `scripts/01-system-health.sh` | OS version, registration, repos, failed units, reboot status, FIPS |
| `scripts/02-performance-baseline.sh` | CPU, memory, disk I/O, Btrfs usage, saptune status |
| `scripts/03-journal-analysis.sh` | Critical errors, OOM events, AppArmor/SELinux denials, boot time |
| `scripts/04-btrfs-health.sh` | Btrfs space, device errors, subvolumes, snapshots, scrub status |
| `scripts/05-network-diagnostics.sh` | Wicked/NM status, interface config, routing, DNS, firewall |
| `scripts/06-security-audit.sh` | SELinux/AppArmor state, crypto policy, FIPS, SSH config, open ports |
| `scripts/07-package-audit.sh` | Pending patches, locked packages, orphaned RPMs, repo health |
| `scripts/08-registration-status.sh` | SUSEConnect registration, module status, RMT connectivity |
| `scripts/09-supportconfig.sh` | Automated supportconfig collection with guided analysis |

## Key Paths and Files

| Path | Purpose |
|---|---|
| `/etc/os-release` | OS identification and version |
| `/etc/sysconfig/network/` | Wicked network configuration (15) |
| `/etc/NetworkManager/system-connections/` | NetworkManager profiles |
| `/etc/snapper/configs/root` | Snapper retention policy |
| `/etc/sysconfig/btrfsmaintenance` | Btrfs maintenance schedule |
| `/var/log/YaST2/y2log` | YaST operation log (15) |
| `/var/log/zypp/history` | Zypper transaction history |
| `/var/log/scc_*.txz` | supportconfig output archives |
| `/etc/rmt.conf` | RMT server configuration |
| `/etc/apparmor.d/` | AppArmor profiles (15) |
| `/etc/selinux/config` | SELinux mode (16) |
| `/.snapshots/` | Snapper snapshot storage |
