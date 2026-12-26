# Ubuntu Editions, Variants, and Ubuntu Pro

> Edition selection, lifecycle, Desktop vs Server differences, cloud images, Ubuntu Core,
> and Ubuntu Pro feature comparison.

---

## 1. Ubuntu Variants

### Official Canonical Editions

| Edition | Target | Default UI | Installer | Key Packages |
|---------|--------|-----------|-----------|--------------|
| **Desktop** | Personal computing | GNOME | Ubiquity (20.04, 22.04) / Flutter installer (24.04+) | LibreOffice, Firefox (snap) |
| **Server** | Headless servers | None | Subiquity | OpenSSH, cloud-init, LVM |
| **Cloud** | AWS / Azure / GCP | None | cloud-init | Minimal base, cloud-guest-utils |
| **Core** | IoT / embedded | None | Snap-based provisioning | Snap-only packages |

### Ubuntu Flavours (Community-Maintained)

| Flavour | Desktop | Notes |
|---------|---------|-------|
| **Kubuntu** | KDE Plasma | Qt-based |
| **Xubuntu** | Xfce | Lightweight; good for older hardware |
| **Lubuntu** | LXQt | Lightest footprint |
| **Ubuntu MATE** | MATE | Traditional GNOME 2 layout |
| **Ubuntu Budgie** | Budgie | Modern, clean desktop |
| **Ubuntu Studio** | | Media production |
| **Ubuntu Cinnamon** | Cinnamon | Windows-like layout; official since 23.04 |
| **Edubuntu** | GNOME | Education-focused; revived in 23.04 |
| **Ubuntu Unity** | Unity | |
| **Ubuntu Kylin** | UKUI | Chinese users |

Flavours share the same base packages, release cadence, and security updates.

---

## 2. Ubuntu Support Lifecycle

### LTS vs Interim

| Release Type | Cadence | Standard Support | Pro / ESM |
|-------------|---------|-----------------|-----------|
| **LTS** | Every 2 years (April) | 5 years | +5 years ESM (10 total); Legacy add-on +5 (15 total) |
| **Interim** | Every 6 months | 9 months | No ESM |

### Extended Support Breakdown (LTS)

```
Year 0-5:   Standard Security Maintenance (free, main repo)
Year 5-10:  ESM-infra via Ubuntu Pro (main, extended)
Year 5-10:  ESM-apps via Ubuntu Pro (universe, 23,000+ packages)
Year 10-15: Legacy add-on on top of Ubuntu Pro (Pro price +50%)
```

### Kernel Tracks

| Track | Description | When to Use |
|-------|-------------|-------------|
| **GA** | Kernel shipped at LTS release | Stable, minimal churn |
| **HWE** | Rolling kernel from newer releases | New hardware support |
| **Pro Real-Time** | PREEMPT_RT patches | Deterministic latency |

---

## 3. Ubuntu Pro vs Free Tier

| Feature | Free | Ubuntu Pro |
|---------|------|-----------|
| Main repo security updates | 5 years | 10 years (ESM-infra) |
| Universe security updates | Community, best effort | 10 years (ESM-apps) |
| Kernel Livepatch | No | Yes |
| FIPS 140-2/140-3 | No | Yes |
| CIS hardening (USG) | No | Yes |
| DISA-STIG profiles | No | Yes |
| Landscape fleet management | No | Yes |
| Real-time kernel | 26.04+ (main archive) | Yes (`pro enable realtime-kernel`) |
| Vendor support | Community | Paid support add-on (not in the base subscription) |

### Pricing (ubuntu.com/pricing/pro, checked 2026-12-25; per machine per year, USD)

| Tier | List price |
|------|------|
| Personal | Free, up to 5 machines (50 for Ubuntu community members) |
| Pro, workstation | $25 |
| Pro, server (unlimited VMs) | $500 |
| With 24/7 Full support, workstation | $300 |
| With 24/7 Infra support, server | $1,775 |
| With 24/7 Full support, server | $3,400 |
| Weekday support | 50% of the 24/7 price |
| Legacy add-on | Pro price +50% |
| Public cloud | Metered per hour, about 3-4.5% of list compute price |

Prices checked 2026-12-25: https://ubuntu.com/pricing/pro

### Ubuntu Pro CLI

```bash
sudo pro attach <TOKEN>
pro status
sudo pro enable esm-infra esm-apps livepatch
sudo pro disable livepatch
pro status --format json | jq '.services[]'
```

---

## 4. Desktop vs Server

| Aspect | Desktop | Server |
|--------|---------|--------|
| Installer | Ubiquity (20.04, 22.04) / Flutter (24.04+) | Subiquity |
| Default GUI | GNOME Shell | None |
| Firewall (UFW) | Available, not enabled | Available, not enabled |
| cloud-init | Not included | Included |
| SSH server | Not installed | OpenSSH enabled |
| Default storage | ext4 (LVM, ZFS or encryption optional) | LVM, encryption optional |
| Target | End users, developers | Sysadmins, cloud workloads |

---

## 5. Cloud Images

### Image Types

| Type | Description | Format |
|------|-------------|--------|
| Minimal | Stripped-down; cloud-init | qcow2, vmdk, vhd |
| AWS AMI | EC2 optimized | AMI |
| Azure VHD | Azure optimized | VHD/VHDX |
| GCP Image | GCP optimized | GCE image |

### Ubuntu Pro on Cloud

Cloud Pro instances auto-activate via IMDS -- no `pro attach` required.

| Source | URL |
|--------|-----|
| Official images | cloud-images.ubuntu.com |
| AWS finder | ubuntu.com/aws/finder |
| Daily images | cloud-images.ubuntu.com/daily |

---

## 6. Ubuntu Core (IoT)

### Architecture

Snap-only OS for IoT/embedded. Fully transactional and atomic.

| Component | Role |
|-----------|------|
| Core snap | Minimal Ubuntu runtime |
| Kernel snap | Kernel + initrd |
| Gadget snap | Boot assets, partition layout |
| App snaps | All user applications |

Features: transactional updates, Secure Boot, brand stores, factory reset, OTA updates.

---

## 7. Identification Commands

```bash
lsb_release -a                         # full release info
cat /etc/os-release                    # machine-readable
uname -r                              # kernel version
apt-cache policy linux-image-generic   # GA vs HWE
pro status                             # Pro subscription
snap list                              # installed snaps
ubuntu-distro-info --all --supported   # release dates
```

---

## 8. Edition Selection Guide

| Scenario | Recommended |
|---------|-------------|
| Home desktop | Ubuntu Desktop (or flavour) |
| Web/app server | Ubuntu Server LTS |
| Kubernetes node | Ubuntu Server LTS + HWE kernel |
| Public cloud VM | Ubuntu Cloud Image (Pro for compliance) |
| IoT device | Ubuntu Core |
| Low-latency (telecom) | Server + Pro Real-Time kernel |
| FIPS/FedRAMP | Server + Pro fips-updates |
| Long-running legacy (10+ yr) | Server LTS + Pro ESM |
| Media production | Ubuntu Studio |
| Education lab | Edubuntu |

---

## 9. Release Calendar (ubuntu.com/about/release-cycle)

| Release | Version | Type | End of standard | End of ESM | End of Legacy | Latest point |
|---------|---------|------|-----------|----------|------|------|
| Focal Fossa | 20.04 | LTS | May 2025 (ended) | May 2030 | May 2035 | |
| Jammy Jellyfish | 22.04 | LTS | May 2027 | May 2032 | May 2037 | 22.04.5 |
| Noble Numbat | 24.04 | LTS | May 2029 | May 2034 | May 2039 | 24.04.5 |
| Resolute Raccoon | 26.04 | LTS | May 2031 | May 2036 | May 2041 | 26.04.1 |
| Stonking Stingray | 26.10 | Interim | Jul 2027 | none | none | |

25.10 is out of support. The 26.04 release notes give April 2031 for standard support.

HWE kernels: 20.04 5.15, 22.04 6.8, 24.04 7.0 (26.04's GA kernel); 26.04 GA is 7.0. Desktop installs track HWE by default; servers default to GA. Upgrade LTS to LTS one step at a time.

---

## 10. Repository Structure

| Component | Description | Pro Required? |
|-----------|-------------|--------------|
| main | Canonical-supported free | No |
| restricted | Proprietary drivers | No |
| universe | Community OSS | No |
| multiverse | Non-free software | No |
| esm-infra | Extended main | Yes |
| esm-apps | Extended universe | Yes |
| fips | FIPS certified | Yes |
| fips-updates | FIPS + security | Yes |
| realtime | RT kernel (22.04, 24.04) | Yes (in main on 26.04) |
