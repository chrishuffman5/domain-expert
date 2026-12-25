# Rocky Linux / AlmaLinux Best Practices Reference

## CentOS Migration

### Migration Tool Comparison

| Tool | Maintained by | Does | Versions |
|---|---|---|---|
| migrate2rocky | Rocky | Same-major conversion to Rocky | `migrate2rocky.sh` EL8, `migrate2rocky9.sh` EL9; no EL10 |
| almalinux-deploy | AlmaLinux | Same-major conversion to AlmaLinux | EL8 (8.4+), 9, 10 |
| ELevate | AlmaLinux | Major upgrade | 7 to 8, 8 to 9, 9 to 10; not to Rocky |
| convert2rhel | Red Hat | Conversion to RHEL | See the `rhel` skill |

### migrate2rocky

Sources: CentOS, CentOS Stream, AlmaLinux, RHEL, Oracle Linux, same major only. Update and reboot first; convert to the current minor (8.10, 9.9) so nothing has to be downgraded. CentOS 8 (non-Stream) stops at 8.5; the script pulls it from Rocky's vault mirror of CentOS.

```bash
curl -O https://raw.githubusercontent.com/rocky-linux/rocky-tools/main/migrate2rocky/migrate2rocky9.sh   # EL8: migrate2rocky.sh
bash migrate2rocky9.sh -r        # -V verifies RPMs, -h help
reboot
cat /etc/rocky-release
rpm -qa | grep centos            # review leftovers
```

Restrictions: needs free space in `/usr` 250M, `/var` 1.5G, `/boot` 50M; original distro repos present and enabled, unaltered; no Katello or Uyuni managed systems; `migrate2rocky9.sh` refuses FIPS mode; never run from the Cockpit terminal (use tmux/screen). Log: `/var/log/migrate2rocky.log`.

### almalinux-deploy

Sources: CentOS 8.4+ and Stream (8, 9, 10; Stream needs `-d`), Rocky, RHEL, Oracle Linux, MiracleLinux, VZLinux.

```bash
curl -O https://raw.githubusercontent.com/AlmaLinux/almalinux-deploy/master/almalinux-deploy.sh
bash almalinux-deploy.sh         # -f upgrades old CentOS 8 to 8.5 first
reboot
cat /etc/almalinux-release
```

Needs `dnf-plugins-core` and GRUB2. BTRFS only on EL10+. cPanel, Plesk (18.0.35+) and DirectAdmin are handled. `--preserve-rhsm` keeps subscription-manager for Foreman/Katello hosts. Logs: `/var/log/almalinux-deploy.log` and `.debug.log`. CentOS Stream 10 with `rpm-4.19.1.1-30.el10` cannot install AlmaLinux packages; downgrade rpm first (migration guide).

### ELevate (Major Version Upgrades)

One major per run; CentOS 7 to AlmaLinux 10 is three runs (7 to 8 to 9 to 10). Fully update and reboot first.

```bash
yum install -y http://repo.almalinux.org/elevate/elevate-release-latest-el$(rpm --eval %rhel).noarch.rpm
yum install -y leapp-upgrade leapp-data-almalinux   # or leapp-data-centos, leapp-data-almalinux-kitten
leapp preupgrade                 # review /var/log/leapp/leapp-report.txt and answerfile
leapp upgrade
reboot                           # boots the ELevate-Upgrade-Initramfs entry
```

- AlmaLinux 9 to 10 on v2-only hardware: `leapp-data-almalinux-x86_64_v2` (Stable since 2026-11).
- Air-gapped 8 to 9 and 9 to 10: `leapp preupgrade --iso <dvd.iso>` and `leapp upgrade --iso <dvd.iso>`.
- Changing vendor with Secure Boot on: leapp inhibits on EL8/EL9; on CentOS 7 disable Secure Boot first.
- Third-party repos are handled only for listed vendors (EPEL, Docker CE, MariaDB, nginx, PostgreSQL and a few more).

### Pre-Migration Checklist

```bash
# 1. Check current release
cat /etc/os-release

# 2. Verify disk space
df -h /usr /var /boot /

# 3. Check for problematic packages
rpm -qa | grep -E 'plesk|cpanel|directadmin|cloudlinux'

# 4. Snapshot or backup (mandatory)

# 5. Check for third-party kernels
rpm -qa kernel\*

# 6. Review installed repo list
dnf repolist all
```

## Repository Management

### Enabling CRB and EPEL

```bash
# CRB (required before EPEL)
dnf config-manager --set-enabled crb       # EL9+
dnf config-manager --set-enabled powertools # EL8

# EPEL
dnf install -y epel-release

# Verify
dnf repolist | grep -E 'epel|crb|powertools'
```

### AlmaLinux Synergy Repository

Community-requested packages not in RHEL or EPEL (pre-EPEL staging). Packages leave Synergy once they reach EPEL or RHEL:

```bash
dnf install almalinux-release-synergy
```

### Rocky Add-on Repos and SIGs

```bash
dnf config-manager --set-enabled plus       # also: rt, nfv, security, devel
dnf list 'rocky-release-*' 'centos-release-*'   # SIG release packages, from extras
```

### Third-Party Repo Best Practices

- Set priority to prevent overrides: `dnf config-manager --save --setopt=<repoid>.priority=N`
- On EL8/EL9, check `dnf module list` for stream conflicts before adding repos
- Never disable `gpgcheck=1` in production

## Choosing Between Rocky and AlmaLinux

### Choose Rocky Linux if:
- You want bug-for-bug behavior with RHEL
- You need riscv64 on EL10
- You want the opt-in `security` hotfix repo

### Choose AlmaLinux if:
- x86-64-v2 hardware must run EL10
- You need in-place major upgrades (ELevate)
- You want Btrfs, SPICE, frame pointers or the re-added storage/network drivers
- You want Synergy, or fixes that may land ahead of RHEL

### Either works for:
- General-purpose servers (web, database, application)
- Container base images
- Virtualization hosts (KVM/libvirt)

Control panels and ISV software: check that vendor's current OS list for each distro.

## GPG Key Management

```bash
# Import distro keys (file names per release are in SKILL.md)
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-Rocky-9        # Rocky 9
rpm --import /etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux-9    # AlmaLinux 9

# Verify package signatures
rpm -K /path/to/package.rpm
rpm -qa gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SUMMARY}\n'

# Unsigned packages (check header and legacy tags; Rocky leaves SIGPGP empty)
rpm -qa --qf '%{NAME} %{RSAHEADER} %{DSAHEADER} %{SIGPGP}\n' | awk '$2=="(none)" && $3=="(none)" && $4=="(none)" && $1!="gpg-pubkey"'
```
