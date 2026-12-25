# SLES Best Practices Reference

Best practices for SUSE Linux Enterprise Server 15 SP5 to SP7 and 16. Covers hardening, patching workflow, SAP tuning, Live Patching, upgrade procedures, firewalld configuration, and crypto policies.

---

## SELinux Hardening (SLES 16)

SLES 16 enforces SELinux (permissive on SLES for SAP) and ships no AppArmor.

```bash
getenforce
sestatus
ausearch -m avc -ts recent                     # Denials
journalctl -g 'avc: +denied' -b
semanage fcontext -a -t httpd_sys_content_t "/srv/www2(/.*)?"
restorecon -Rv /srv/www2
getsebool -a | grep httpd                      # Available booleans
```

Fix labels, ports (`semanage port`) or booleans; do not switch to permissive as a fix.

## AppArmor Hardening (SLES 15)

### Overview

SLES 15 uses AppArmor as its default Mandatory Access Control system. AppArmor profiles are path-based and simpler to write than SELinux Type Enforcement rules.

### Profile Management

```bash
# AppArmor status
aa-status                                  # Full profile list and enforcement mode
systemctl status apparmor.service

# Profile enforcement
aa-enforce /etc/apparmor.d/usr.sbin.nginx  # Set profile to enforce mode
aa-complain /etc/apparmor.d/usr.sbin.nginx # Set to complain (log only) mode
aa-disable /etc/apparmor.d/usr.sbin.nginx  # Disable profile

# Profile development
aa-genprof /usr/sbin/myapp                 # Generate profile interactively
aa-logprof                                 # Update profiles from audit log

# Log inspection
journalctl -k | grep -i apparmor
grep -i apparmor /var/log/audit/audit.log
```

### Best Practices

1. Never disable AppArmor globally -- use `aa-complain` for per-profile troubleshooting
2. Run `aa-genprof` in a test environment first, then deploy profiles to production
3. Review `aa-logprof` suggestions before applying -- avoid granting excessive access
4. Store custom profiles in `/etc/apparmor.d/` and include them in configuration management
5. Use tunables (`/etc/apparmor.d/tunables/`) for path variables that differ across environments

---

## YaST Security Module (SLES 15)

```bash
# Launch YaST security configuration
yast2 security

# Key settings managed:
# - Password policy (minimum length, complexity, aging)
# - Login restrictions (failed attempts, delay)
# - Kernel hardening sysctl values
# - Bootloader protection
# - File permission checks (SUID/SGID audit)
```

---

## FIPS Mode

SUSE publishes FIPS 140-2/140-3 validated modules for specific releases; check the certificate status for yours. SLES 16.0 is not yet FIPS 140-3 certified, and on 16 FIPS mode is set with the `fips=1` boot parameter at installation.

```bash
# SLES 15 (package crypto-policies-scripts; requires reboot)
fips-mode-setup --enable

# Check FIPS status
fips-mode-setup --check
cat /proc/sys/crypto/fips_enabled          # 1 = enabled

# FIPS affects:
# - OpenSSL limited to FIPS-approved ciphers
# - SSH limited to approved algorithms
# - Disables MD5, RC4, DES, DSA < 2048 bit
```

---

## Crypto Policies

SLES supports system-wide crypto policies:

```bash
# View current policy
update-crypto-policies --show

# Available policies: DEFAULT, FUTURE, LEGACY, FIPS
update-crypto-policies --set FUTURE
update-crypto-policies --set FIPS
```

| Policy | Minimum TLS | Minimum RSA | Use case |
|---|---|---|---|
| LEGACY | 1.0 | 1024 | Old peers only |
| DEFAULT | 1.2 | 2048 | General purpose |
| FUTURE | 1.2 | 3072 | Stricter, may break clients |
| FIPS | 1.2 | 2048 | With FIPS mode |

Values from the 16.x policy files; on 15 read `/usr/share/crypto-policies/policies/<NAME>.pol`.

---

## Firewalld Configuration

SLES uses firewalld (enabled by default on 16.1):

```bash
# Status and zones
firewall-cmd --state
firewall-cmd --get-active-zones
firewall-cmd --list-all

# Manage rules
firewall-cmd --permanent --add-service=https
firewall-cmd --permanent --add-port=8080/tcp
firewall-cmd --permanent --remove-service=telnet
firewall-cmd --reload

# Zone management
firewall-cmd --permanent --new-zone=dmz-custom
firewall-cmd --permanent --zone=dmz --add-interface=eth1

# Rich rules
firewall-cmd --permanent --add-rich-rule='rule family="ipv4" source address="10.0.0.0/8" accept'
```

Best practices:
- Use `--permanent` for all rules, then `--reload` to apply
- Assign interfaces to appropriate zones (public, internal, dmz)
- Use service names (`--add-service`) instead of raw port numbers where possible
- Audit open ports regularly with `firewall-cmd --list-all --zone=public`

---

## Patching Workflow

### Standard Procedure

```bash
# Step 1: Refresh repository metadata
zypper refresh

# Step 2: Check pending patches (review before applying)
zypper patches --category security
zypper patches --category recommended

# Step 3: Apply security patches
zypper patch --category security

# Step 4: Apply recommended patches
zypper patch --category recommended

# Step 5: Check if reboot required
zypper needs-rebooting
[ -f /run/reboot-needed ] && echo "REBOOT REQUIRED"

# Step 6: Check for services needing restart
zypper ps -s
```

### Automated Patching

```bash
# Non-interactive security patching (for automation)
zypper --non-interactive patch --category security

# With email notification (custom wrapper)
zypper --non-interactive patch --category security 2>&1 | mail -s "Patch Report" admin@example.com
```

### Pre-Patch Checklist

1. Take a Snapper snapshot: `snapper create --description "Pre-patch $(date +%F)"`
2. Verify registration: `SUSEConnect --status`
3. Refresh repos: `zypper refresh`
4. Review pending patches: `zypper patches --category security`
5. Apply in maintenance window
6. Verify: `zypper needs-rebooting`, `zypper ps -s`
7. Reboot if required
8. Validate services post-reboot

---

## Live Patching

Applies kernel security fixes without a reboot. Each live patch is supported for 13 months from the kernel's release.

```bash
# SLES 15: separate extension with its own registration code
SUSEConnect -p sle-module-live-patching/15.7/x86_64 -r <KEY>

# SLES 16: included in the standard subscription
zypper install -t pattern kernel_livepatching

klp status                                 # Ready / not ready
klp -v patches                             # Loaded and installed live patches
```

Plan periodic reboots into a current kernel. SP7 also offers userspace live patching (libpulp) for glibc and openssl.

---

## Upgrade Procedures

### Pre-Upgrade

```bash
snapper create --description "Pre-upgrade" --type single
SUSEConnect --status-text
zypper patch                                # Apply pending patches first
```

### Within 15 (service pack)

```bash
zypper install zypper-migration-plugin
zypper migration                            # Moves base and modules together
reboot
```

### 15 to 16

Offline, through the Distribution Migration System. 16.0 accepts SP6 and SP7; 16.1 accepts SP5 to SP7.

```bash
zypper install suse-migration-sle16-activation
reboot                                      # Boots the migration system
```

Read `versions/16.0.md` for what must be converted first (wicked, AppArmor, SysV scripts, removed packages).

### Validation and Rollback

```bash
cat /etc/os-release
uname -r
SUSEConnect --status-text
systemctl --failed
zypper verify
```

For a failed service pack upgrade, boot the pre-upgrade snapshot from GRUB and run `snapper rollback`. A rollback restores only the root subvolume, not `/var`; keep a full backup for a major-version upgrade.

---

## SAP Tuning with saptune

### Overview

saptune is SUSE's tool for applying SAP Note tuning. It sets kernel parameters, I/O scheduler, limits and more. On SLES 16 it replaces `sapconf`.

### Applying SAP Solutions

```bash
# Install saptune
zypper install saptune

# List available solutions and notes
saptune solution list
saptune note list

# Apply a solution
saptune solution apply HANA
saptune solution apply NETWEAVER

# Verify current tuning
saptune solution verify HANA
saptune note verify 2382421

# Check saptune status
saptune status
saptune service status

# Enable at boot and start (takeover also stops conflicting sapconf/tuned)
saptune service enablestart
saptune service takeover
```

The `daemon` and `simulate` actions of saptune 2.x are removed on SLES 16. To see what a Note changes, run `saptune note verify <NoteID>`; values come from the SAP Notes and change between releases, so do not copy them into sysctl files.

### Hugepages Configuration

```bash
# Check current hugepage allocation
grep HugePages /proc/meminfo

# Configure persistent hugepages
# /etc/sysctl.d/90-sap-hana.conf:
vm.nr_hugepages = 2048

# Apply without reboot
sysctl -w vm.nr_hugepages=2048
```

### saptune vs tuned

Use saptune for SAP workloads. Do not let `tuned` (installed by default on 16) manage the same host: `saptune service takeover` disables competing tuning services.

---

## Logging and Audit Best Practices

### Journal Persistence

Ensure journal logs persist across reboots:

```bash
# Check current storage mode
journalctl --disk-usage

# Enable persistent storage
mkdir -p /var/log/journal
systemd-tmpfiles --create --prefix /var/log/journal
systemctl restart systemd-journald

# Set size limits in /etc/systemd/journald.conf
# SystemMaxUse=2G
# SystemKeepFree=4G
```

### Audit Framework

```bash
# Check auditd status
systemctl status auditd.service
auditctl -s                                # Audit daemon status

# Add watch rules
auditctl -w /etc/shadow -p wa -k shadow_changes
auditctl -w /etc/sudoers -p wa -k sudoers_changes

# Persist rules
# Add to /etc/audit/rules.d/99-custom.rules
```

---

## Backup and Recovery

### Snapper Snapshot Strategy

SLES defaults for `/etc/snapper/configs/root` keep timeline snapshots off and bound zypper and installation snapshots:

```ini
TIMELINE_CREATE="no"
NUMBER_LIMIT="2-10"
NUMBER_LIMIT_IMPORTANT="4-10"
```

Turn on timeline snapshots only for data volumes that need them.

Plan for 20-40% extra disk space beyond OS data for snapshots.

### Off-Device Backup

Snapshots are NOT backups. Always maintain off-device copies:

```bash
# Btrfs send/receive for incremental backup
btrfs send /.snapshots/42/snapshot | btrfs receive /mnt/backup/
btrfs send -p /.snapshots/41/snapshot /.snapshots/42/snapshot | btrfs receive /mnt/backup/

# rsync from a read-only snapshot for consistency
rsync -avz --delete /.snapshots/42/snapshot/etc /backup/etc/
```

---

## Performance Tuning Checklist

1. **Enable sysstat**: `zypper install sysstat && systemctl enable --now sysstat`
2. **Capture baseline**: Run `02-performance-baseline.sh` script before workload deployment
3. **Apply tuning profile**: `saptune solution apply HANA` for SAP, or manual sysctl for other workloads
4. **Monitor Btrfs**: Schedule monthly scrubs, watch metadata saturation
5. **Manage snapshots**: Configure Snapper retention, run cleanup regularly
6. **Check qgroup overhead**: Keep snapshot counts low; Snapper needs qgroups for space-aware cleanup
7. **Disable CoW for databases**: `/var` is already nodatacow by default; elsewhere use `chattr +C` on an empty directory
