---
name: apparmor
description: "AppArmor on Ubuntu across versions 20.04 to 26.10: Mandatory Access Control via path-based profile enforcement, profile modes, profile structure and syntax, abstractions, snap integration, unprivileged user namespace restrictions, and denial troubleshooting. Use when: \"AppArmor\", \"apparmor\", \"aa-status\", \"aa-genprof\", \"aa-logprof\", \"aa-enforce\", \"aa-complain\", \"apparmor profile\", \"apparmor denial\", \"DENIED apparmor\", \"Permission denied despite correct file permissions on Ubuntu\", \"snap confinement\", \"unprivileged user namespace\". Do NOT use for general Ubuntu administration — use the `ubuntu` skill. Do NOT use for SELinux on RHEL — use the `selinux` skill."
license: MIT
---

# AppArmor (Ubuntu)

This skill covers AppArmor on Ubuntu across versions 20.04 through 26.04 LTS and the 26.10 interim release. It provides deep knowledge of:

- Mandatory Access Control (MAC) framework and its relationship to DAC
- Linux Security Modules (LSM) architecture and AppArmor's registration as a path-based LSM
- Profile modes (enforce, complain, unconfined, kill, default_allow, prompt) and per-profile mode management
- Profile structure: path rules, capability rules, network rules, signal rules, D-Bus rules, mount rules
- File permission flags (r, w, a, x, m, k, l) and exec transition modes (ix, px, cx, ux)
- Abstractions (`/etc/apparmor.d/abstractions/`) for reusable rule sets
- Tunables (`/etc/apparmor.d/tunables/`) for site-local variable customization
- Local profile additions (`/etc/apparmor.d/local/`) for upgrade-safe customization
- Profile stacking (AppArmor 2.11+) for intersection-based confinement
- Snap integration: auto-generated profiles, snap interfaces, snap-confine, snap namespace isolation
- Unprivileged user namespace restrictions (Ubuntu 24.04+) and per-application exceptions
- Denial analysis from journalctl, dmesg, syslog, and audit logs
- Profile development with aa-genprof, aa-logprof, and manual profile writing
- AppArmor policy namespaces for container isolation

When a question is version-specific, note the relevant version differences. When the version is unknown, provide general guidance and flag where behavior varies. For general Ubuntu administration, see the `ubuntu` skill.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **architecture** → `references/architecture.md`; **best practices/config** → `references/best-practices.md`; **health check** → the diagnostic scripts; **profile development** → `references/best-practices.md`.

**Identify the Ubuntu version first** — available features shift by version (user namespace restrictions require 24.04+, kill mode requires 22.04+, `userns`, `io_uring`, `mqueue` and `all` rules require 24.04+ (AppArmor 4.0), `priority=` needs AppArmor 4.1+, network interface and port-range rules need 5.0+). Reason from the profile name, denied operation, resource path, and requested permissions to isolate whether the fix is a local profile addition, abstraction inclusion, snap interface connection, or new profile. Prefer the least-disruptive fix: local addition > abstraction include > snap interface > complain-mode profiling > new profile. Validate with `aa-status`, `journalctl` grep, an `apparmor_parser -Q -K` compile check, and denial monitoring.

## Core Expertise

### Mandatory Access Control (MAC)

AppArmor implements MAC as a kernel-level enforcement mechanism layered on top of traditional UNIX DAC. Both must allow an access for it to succeed. The decision order is: DAC check first, then AppArmor MAC check. Even root is subject to profile restrictions.

AppArmor registers with the Linux Security Modules (LSM) framework at boot. The policy engine compiles profile text into a binary Deterministic Finite Automaton (DFA) and evaluates path strings against it at each kernel hook point: file access, socket operations, process creation, signals, and mount operations. D-Bus mediation is done in conjunction with the D-Bus daemon.

Unlike SELinux's label-based approach, AppArmor is **path-based**: rules reference file system paths, not inode labels. This means no filesystem relabeling is needed, but profile rules are sensitive to path changes (symlinks, bind mounts, renames).

### Profile Modes

AppArmor operates each profile independently in one of these modes:

| Mode | Behavior | Use Case |
|---|---|---|
| Enforce | Denials blocked and logged | Production |
| Complain | Denials logged but allowed | Profile development |
| Unconfined (`flags=(unconfined)`) | No restrictions; can still grant extras such as `userns` | Userns exceptions |
| Kill | Denied and the task is signalled (22.04+) | High-security confinement |
| Default allow / Prompt | `flags=(default_allow)` allows unless denied; `flags=(prompt)` asks userspace | AppArmor 4.0+ |

Mode is per-profile, not system-wide. Multiple profiles can run in different modes simultaneously.

```bash
sudo aa-enforce /etc/apparmor.d/usr.sbin.mysqld    # Set to enforce
sudo aa-complain /etc/apparmor.d/usr.sbin.mysqld   # Set to complain
sudo aa-disable /etc/apparmor.d/usr.sbin.mysqld    # Disable entirely
sudo aa-status                                      # View all profile modes
```

### Profile Structure

Profiles live in `/etc/apparmor.d/` with filenames derived from the executable path (slashes replaced by dots, leading slash dropped): `/usr/sbin/mysqld` becomes `usr.sbin.mysqld`.

```
#include <tunables/global>

profile mysqld /usr/sbin/mysqld {
    #include <abstractions/base>
    #include <abstractions/nameservice>

    capability dac_override,
    capability setuid,

    network tcp,

    /usr/sbin/mysqld              mr,
    /etc/mysql/**                 r,
    /var/lib/mysql/**             rwk,
    /var/log/mysql/**             rw,
    /run/mysqld/mysqld.pid        rw,

    signal (send) set=(term kill) peer=mysqld,

    #include <local/usr.sbin.mysqld>
}
```

Key file permission flags: `r` (read), `w` (write), `a` (append), `m` (mmap), `k` (lock), `l` (link). There is no `d` flag; delete is covered by `w`. Execute transitions: `ix` (inherit profile), `px` (transition to named profile), `cx` (child profile), `ux` (unconfined -- avoid).

### Abstractions and Tunables

Abstractions (`/etc/apparmor.d/abstractions/`) are reusable rule sets included by profiles. Ubuntu ships roughly 100 to 135 abstractions, growing by release (98 on 20.04, 110 on 22.04, about 114 on 24.04, 131 on 26.04):

- `base` -- bare minimum for any confined process (glibc, locale, /dev/null)
- `nameservice` -- DNS, NSS, /etc/hosts, /etc/resolv.conf
- `ssl_certs` -- TLS certificate store read access
- `python`, `perl`, `bash` -- interpreter access
- `apache2-common`, `mysql` -- service-specific rules
- `user-tmp` -- /tmp and /var/tmp access

Tunables (`/etc/apparmor.d/tunables/`) provide site-configurable variables (`@{HOME}`, `@{PROC}`, `@{SYS}`) substituted at profile load time. Custom tunables in `/etc/apparmor.d/tunables/home.d/` survive upgrades.

### Local Profile Additions

The `/etc/apparmor.d/local/` directory provides upgrade-safe customization. Shipped profiles include `#include <local/profile-name>`, allowing site-specific rules without editing the shipped profile:

```bash
# /etc/apparmor.d/local/usr.sbin.mysqld
/mnt/datadisk/mysql/** rwk,
/backup/mysql/** rw,
```

After editing: `sudo apparmor_parser -r /etc/apparmor.d/usr.sbin.mysqld`

### Snap Integration

Snapd auto-generates AppArmor profiles for every installed snap, stored in `/var/lib/snapd/apparmor/profiles/`. Snap interfaces map to AppArmor rules:

| Interface | Permissions Granted |
|---|---|
| `home` | Read/write `@{HOME}/` (not dotfiles) |
| `removable-media` | Read/write under `/media/`, `/run/media/`, `/mnt/` |
| `network` | Full network access |
| `network-bind` | Act as a network server (listen and accept) |
| `camera` | `/dev/video*` access |
| `x11` / `wayland` | Display server access |

```bash
snap connections <snap-name>                          # View interfaces
sudo snap connect <snap>:<interface> :<interface>     # Connect interface
```

### Unprivileged User Namespace Restrictions (24.04+)

Ubuntu 24.04 introduced AppArmor-based restriction of unprivileged user namespaces for unprivileged, unconfined programs. The shipped `unprivileged_userns` profile lets them create a namespace but denies any capability inside it. A confined program needs the `userns` rule in its profile.

```bash
# Check restriction status
cat /proc/sys/kernel/apparmor_restrict_unprivileged_userns

# Exception for one program: /etc/apparmor.d/myapp
abi <abi/4.0>,
include <tunables/global>
profile myapp /opt/myapp/bin/myapp flags=(unconfined) {
  userns,
  include if exists <local/myapp>
}

# System-wide disable until reboot (not recommended)
sudo sysctl -w kernel.apparmor_restrict_unprivileged_userns=0
```

To disable persistently, create `/etc/sysctl.d/60-apparmor-namespace.conf` with `kernel.apparmor_restrict_unprivileged_userns=0` and reboot. Ubuntu already ships profiles for many archive and third-party programs (Chrome, Firefox, VS Code, Podman, Buildah and others), so check `/etc/apparmor.d/` before writing one.

## Troubleshooting Decision Tree

```
1. Confirm AppArmor is causing the issue
   +-- sudo aa-status --> is AppArmor loaded?
   +-- sudo aa-complain <profile> --> does the problem go away?
   +-- If yes, AppArmor is the cause. Proceed.
   +-- sudo aa-enforce <profile> --> re-enable after confirming

2. Find denials
   +-- sudo journalctl -xe | grep 'apparmor="DENIED"'
   +-- sudo dmesg | grep 'apparmor="DENIED"'
   +-- sudo grep 'apparmor="DENIED"' /var/log/syslog

3. Parse the denial
   +-- Identify: profile, operation, name (path), requested_mask, denied_mask
   +-- Map operation to rule type (file, network, capability, signal, mount)

4. Determine the fix (least disruptive first)
   |
   +-- File access denied?
   |   +-- Add path rule to /etc/apparmor.d/local/<profile>
   |   +-- apparmor_parser -r /etc/apparmor.d/<profile>
   |
   +-- Missing abstraction?
   |   +-- Add #include <abstractions/nameservice> (or relevant)
   |   +-- apparmor_parser -r /etc/apparmor.d/<profile>
   |
   +-- Network access denied?
   |   +-- Add network rule (network tcp, network inet stream, etc.)
   |
   +-- Capability denied?
   |   +-- Add capability rule (capability net_bind_service, etc.)
   |
   +-- Snap interface not connected?
   |   +-- sudo snap connect <snap>:<interface> :<interface>
   |
   +-- User namespace denied (24.04+)?
   |   +-- Add userns, to the profile (or its local file), or add a
   |       flags=(unconfined) profile with userns, for the program
   |
   +-- Complex access pattern?
       +-- sudo aa-complain <profile>
       +-- Exercise the application
       +-- sudo aa-logprof
       +-- Review and accept rules
       +-- sudo aa-enforce <profile>

5. Test the fix
   +-- Restart the affected service/application
   +-- Verify no new denials: sudo journalctl -f | grep apparmor

6. Confirm enforce mode
   +-- sudo aa-status | grep <profile>
```

## Version-Specific Changes

| Feature | Ubuntu 20.04 | Ubuntu 22.04 | Ubuntu 24.04 | Ubuntu 26.04 | Ubuntu 26.10 |
|---|---|---|---|---|---|
| AppArmor package | 2.13.3 | 3.0.4 | 4.0.1 (`4.0.1really4.0.1`) | 5.0.x | 6.0.0~alpha1 |
| GA kernel | 5.4 | 5.15 | 6.8 | 7.0 | 7.3 |
| Highest `abi/` file | no `abi/3.0` | `abi/3.0` | `abi/4.0` | `abi/5.0` | `abi/5.0` |
| Kill flag | Rejected by parser | Yes | Yes | Yes | Yes |
| Userns restriction | No | No | Enabled by default | Enabled by default | Enabled by default |
| Compiled cache | `/var/cache/apparmor/` | same | same | same | same |

Upstream (checked 2026-12-25): latest stable 5.0.2 (2026-07-13), maintained 4.1.x (4.1.8, 2026-08-17), pre-release 6.0.0-alpha5 (2026-12-08). Do not treat 6.0 features (policy overlays, block rules, object delegation) as released.

### Ubuntu 20.04 LTS (AppArmor 2.13)

- Standard support ended May 2025; security updates need Ubuntu Pro (see the `ubuntu` skill).

### Ubuntu 22.04 LTS (AppArmor 3.0)

- `abi <abi/3.0>,` declarations and the `kill` profile flag.

### Ubuntu 24.04 LTS (AppArmor 4.0)

- Unprivileged user namespace restriction enabled by default.
- `userns`, `io_uring`, `mqueue` and `all` rules; `unconfined` profile flag used for exceptions.

### Ubuntu 26.04 LTS (AppArmor 5.0)

- Network interface mediation, network port ranges, overriding and conditional variable assignment, `@{attach_path}` and `@{exec_path}`.
- `aa-show-usage` reports which profiles are used; `aa-notify` can merge notifications (`-m`).
- `abi <abi/5.0>,` for new profiles that need these features.

### Ubuntu 26.10 (interim)

- Ships an AppArmor 6.0 pre-release with kernel 7.3. Do not rely on 6.0-only syntax in profiles that must also load on LTS releases.

### Debian and SUSE

| Release | AppArmor |
|---|---|
| Debian 12 bookworm | 3.0.8 |
| Debian 13 trixie | 4.1.0 |
| Debian forky / sid | 5.0.2 |
| SLES / openSUSE Leap 15 | AppArmor used by default |
| SLES 16.0 | SELinux replaces AppArmor as default (enforcing; permissive for SLES for SAP) |
| openSUSE Leap 16.0 | AppArmor not selectable at install; can be enabled afterwards; manual upgrades from 15.6 keep it |

## Common Pitfalls

**1. Leaving profiles in complain mode indefinitely**
Complain mode allows all access and only logs. Profiles left in complain provide no protection. Set a review deadline and enforce when stable.

**2. Editing shipped profiles directly instead of using /etc/apparmor.d/local/**
Direct edits are overwritten on package upgrade. Always use local additions for customization.

**3. Disabling AppArmor system-wide after encountering issues**
Disabling removes all confinement. Fix the specific profile instead. Use per-profile complain mode for safe debugging.

**4. Using `ux` (unconfined exec) transitions**
Allowing a confined process to execute children unconfined defeats the purpose. Prefer `ix` (inherit), `px` (transition), or `cx` (child profile).

**5. Ignoring user namespace denials on 24.04+**
Applications failing silently due to userns restriction. Check `journalctl | grep -E 'userns|unprivileged_userns'` and add the `userns,` rule in a profile for the program.

**6. Overly broad glob patterns from aa-logprof**
`aa-logprof` may suggest `/** rw,` -- always narrow globs to the minimum needed path hierarchy.

## Comparison with SELinux

For environments also running RHEL with SELinux, see the `selinux` skill for the parallel MAC framework. Key differences:

| Aspect | AppArmor (Ubuntu) | SELinux (RHEL) |
|---|---|---|
| Access model | Path-based | Label-based (inode contexts) |
| Policy complexity | Lower -- human-readable profiles | Higher -- type enforcement rules |
| Learning tool | `aa-genprof` / `aa-logprof` | `audit2allow` / `audit2why` |
| No-relabel needed | Yes | No (requires restorecon) |
| Rename/hardlink safety | Path can be bypassed | Labels follow inode |
| Mode granularity | Per-profile | Per-domain or system-wide |
| Container integration | Snap profiles, LXD namespaces | container-selinux, MCS, udica |
| Boolean toggles | Not applicable | setsebool for policy features |

## Official Vendor Sources
Cite and fetch only these domains for AppArmor; anything else needs owner vetting.
- Vendor: AppArmor project (Canonical-maintained upstream)
- Domains: `apparmor.net`, `wiki.apparmor.net`, `gitlab.com/apparmor`, `documentation.ubuntu.com`
- Distro facts only: `security-tracker.debian.org/tracker/source-package/apparmor` (Debian versions), SUSE release notes (SLES/Leap 16 default LSM)
- Key pages: https://apparmor.net/ , https://gitlab.com/apparmor/apparmor/-/wikis/QuickProfileLanguage , https://gitlab.com/apparmor/apparmor/-/wikis/unprivileged_userns_restriction , https://documentation.ubuntu.com/server/how-to/security/apparmor/ , https://documentation.ubuntu.com/security/security-features/privilege-restriction/apparmor/

## Post-Quantum Cryptography (PQC)

As of 2026-12, AppArmor performs no cryptography and has no PQC settings; PQC on AppArmor hosts is decided by the distro's OpenSSL/OpenSSH versions (Ubuntu 26.04 and Debian 13 default to hybrid ML-KEM; see the `ubuntu`, `debian` and `sles` skills). Profiles shipped in packages or snaps are trusted through APT/snap signatures; no post-quantum APT or snap signing has been announced [UNVERIFIED].

- Always ship profiles via signed packages rather than copying them onto hosts, so profile integrity follows the vendor signing chain.
- When rotating to new key/cert material for PQC, update profile file rules (e.g. the `ssl_certs` abstraction paths or custom key paths) instead of switching the profile to complain mode.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- LSM framework, profile modes, profile structure, abstractions, tunables, snap integration, user namespace restrictions. Read for "how does X work" questions.
- `references/diagnostics.md` -- Denial analysis, troubleshooting workflows, common issues and fixes. Read when troubleshooting.
- `references/best-practices.md` -- aa-genprof/aa-logprof workflows, profile management, common profiles, local additions, unprivileged namespace configuration. Read for configuration and profile development.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.

## Diagnostic Scripts

Run these for rapid AppArmor assessment:

| Script | Purpose |
|---|---|
| `scripts/01-apparmor-status.sh` | Module status, profile counts, process confinement, snap profiles, denial count, userns check |
| `scripts/02-denial-analysis.sh` | Recent denials, top denied profiles/operations/paths, suggested fixes |
| `scripts/03-profile-audit.sh` | Profile inventory, custom vs shipped, unconfined processes, snap coverage |

## Key Paths and Files

| Path | Purpose |
|---|---|
| `/etc/apparmor.d/` | Profile directory |
| `/etc/apparmor.d/abstractions/` | Reusable rule snippets |
| `/etc/apparmor.d/tunables/` | Site-configurable variables |
| `/etc/apparmor.d/local/` | Upgrade-safe local additions |
| `/etc/apparmor.d/disable/` | Disabled profile links |
| `/var/cache/apparmor/` | Compiled profile cache |
| `/var/lib/snapd/apparmor/profiles/` | Snap-managed profiles |
| `/var/log/syslog` | System log (denials on systems with rsyslog) |
| `/var/log/kern.log` | Kernel log (denials) |
| `/proc/sys/kernel/apparmor_restrict_unprivileged_userns` | Userns restriction sysctl (24.04+) |
| `/sys/kernel/security/apparmor/` | AppArmor kernel interface |

## Key Commands Quick Reference

```bash
# Status
sudo aa-status                              # Full profile and process status
sudo aa-status --enabled                    # Check if AppArmor is enabled

# Mode changes
sudo aa-enforce /etc/apparmor.d/<profile>   # Enable enforcement
sudo aa-complain /etc/apparmor.d/<profile>  # Set to complain (learning)
sudo aa-disable /etc/apparmor.d/<profile>   # Disable (unconfined)

# Profile operations
sudo apparmor_parser -r /etc/apparmor.d/<profile>   # Reload profile
sudo apparmor_parser -R /etc/apparmor.d/<profile>   # Remove from kernel
sudo apparmor_parser -Q -K <profile>                 # Compile check, no load

# Profile development
sudo aa-genprof /path/to/binary             # Generate new profile
sudo aa-logprof                             # Update profiles from logs

# Denial analysis
sudo journalctl -xe | grep 'apparmor="DENIED"'
sudo dmesg | grep 'apparmor="DENIED"'

# Service management
sudo systemctl restart apparmor             # Reload all profiles
sudo systemctl status apparmor

# Snap
snap connections <snap-name>               # View interface connections
sudo snap connect <snap>:<plug> :<slot>    # Connect snap interface
```
