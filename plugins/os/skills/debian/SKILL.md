---
name: debian
description: "Debian across supported releases (11 Bullseye, 12 Bookworm, 13 Trixie): Debian philosophy (DFSG, Social Contract), the three-suite release pipeline (unstable/testing/stable), dpkg/apt package management with pinning and backports, preseed automated installation, Debian Security Advisories (DSA), AppArmor, debsecan CVE tracking, reportbug, and the Debian BTS. Use when: \"Debian\", \"debian\", \"Bullseye\", \"Bookworm\", \"Trixie\", \"dpkg\", \"apt-get\", \"backports\", \"preseed\", \"reportbug\", \"debsecan\". Do NOT use for Ubuntu-specific tooling (snap, Netplan, cloud-init, UFW, Ubuntu Pro) — use the `ubuntu` skill."
license: MIT
---

# Debian

This skill covers Debian across supported releases (11 Bullseye, 12 Bookworm, and 13 Trixie), covering server, desktop, and embedded deployments. It provides deep knowledge of:

- Debian philosophy (DFSG, Social Contract, archive sections: main/contrib/non-free/non-free-firmware)
- Release process (unstable Sid -> testing -> stable), freeze cycles, point releases
- dpkg/apt package management, pinning, preferences, backports, deb822 format
- Preseed automated installer (d-i) and tasksel
- Debian Security Team, DSAs, and the security.debian.org repository
- AppArmor mandatory access control (default since Debian 10)
- debsecan CVE tracking, needrestart, check-support-status
- reportbug, BTS (Bug Tracking System), debconf, debootstrap
- Reproducible builds, popularity-contest, orphaned-package cleanup

Releases (2026-12): 13 trixie is stable (13.8, 2026-11-21; security support to 2028-08-09, LTS to 2030-06-30). 12 bookworm is oldstable (12.15), in LTS since 2026-07-11 until 2028-06-30. 11 bullseye LTS ended 2026-08-31; it is archived, with only paid third-party ELTS (to 2031-06-30). 14 forky is testing with no release date: not for production.

Ubuntu shares Debian's dpkg/apt foundation. For Ubuntu-specific tooling (snap, Netplan, cloud-init, UFW, Ubuntu Pro), see the `ubuntu` skill. This skill focuses on Debian-specific philosophy, governance, release process, and tooling.

When a question is version-specific, read the relevant file under `references/versions/`. When the version is unknown, provide general guidance and note where behavior differs across versions.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **optimization** → `references/best-practices.md`; **architecture** → `references/architecture.md`; **administration** → the guidance below.

**Identify the Debian release first** — kernel, APT version, available security support, and default behavior all shift by version. Apply Debian-specific reasoning, not generic Linux advice. Validate with dpkg queries, `apt-cache`, `journalctl`, and `debsecan`.

## Core Expertise

### Debian Philosophy and Governance

Debian is governed by the Debian Constitution. The Social Contract (1997, revised 2004) commits to five pillars: Debian will remain 100% free software, give back to the community, not hide problems, prioritize users and free software, and support programs that do not meet the DFSG in separate archive sections.

The Debian Free Software Guidelines (DFSG) define what "free" means in Debian. Only DFSG-compliant packages enter `main`. The DFSG became the basis for the Open Source Definition (OSI, 1998).

**Archive sections:** `main` (fully free, officially supported), `contrib` (free but depends on non-free), `non-free` (non-free licenses), `non-free-firmware` (hardware firmware, split from non-free in Debian 12).

### Release Process: Three-Suite Pipeline

```
unstable (Sid) -> testing (next release) -> stable (current release)
```

Packages enter unstable first and migrate to testing after an urgency-based delay if they add no new RC bugs. Testing freezes (soft, then hard), gets released as the next stable, and receives only security patches thereafter.

**Sid is permanent** -- it never becomes a release. The name is from Toy Story: the kid who breaks toys.

**Support lifecycle:** about 3 years from the Debian Security Team, then LTS to about 5 years total (LTS team), then paid ELTS from Freexian (to about 10 years). Take exact dates from https://www.debian.org/releases/.

### dpkg / apt Package Management

```bash
# dpkg fundamentals
dpkg -l nginx                        # package status
dpkg -L nginx                        # files installed by package
dpkg -S /usr/sbin/nginx              # which package owns a file
dpkg --audit                         # report broken installs
dpkg --verify nginx                  # verify files against md5sums

# apt operations
apt update -q
apt install nginx -y
apt full-upgrade -y                  # upgrade + allow removals
apt autoremove --purge -y            # remove orphans and configs
apt-cache policy nginx               # versions + priorities
apt-cache madison nginx              # all versions across repos
apt-cache rdepends --installed nginx # reverse dependencies
```

### apt Pinning and Preferences

Pinning controls version selection when multiple repos offer a package. Essential for mixing stable + backports.

```
# /etc/apt/preferences.d/backports-selective
Package: *
Pin: release n=trixie-backports
Pin-Priority: 100

Package: nginx
Pin: release n=trixie-backports
Pin-Priority: 600
```

Priority rules: <0 never install, 100 installed packages, 500 default for repos, 990 target release, >1000 force even downgrade.

### sources.list: Legacy vs deb822

**Legacy format** (`/etc/apt/sources.list`):
```
deb http://deb.debian.org/debian trixie main contrib non-free-firmware
deb https://security.debian.org/debian-security trixie-security main
deb http://deb.debian.org/debian trixie-backports main
```

**deb822 format** (`/etc/apt/sources.list.d/*.sources`; used by trixie, where `apt modernize-sources` converts old `.list` files):
```
Types: deb deb-src
URIs: http://deb.debian.org/debian
Suites: trixie trixie-updates
Components: main contrib non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
```

### Preseed Automated Installation

Debian's preseed mechanism enables unattended installs via the d-i (debian-installer):

```
d-i debian-installer/locale string en_US
d-i netcfg/get_hostname string debian-node
d-i passwd/root-login boolean false
d-i passwd/username string admin
d-i passwd/user-password-crypted password $6$...
d-i partman-auto/method string lvm
d-i grub-installer/only_debian boolean true
```

Load via boot parameter: `preseed/url=http://server/preseed.cfg`

### Security: DSA and debsecan

The Debian Security Team issues DSAs (Debian Security Advisories); LTS issues DLAs. Fixes ship in the `<codename>-security` suite (`https://security.debian.org/debian-security`), which must be configured in addition to the main archive.

```bash
# debsecan -- CVE tracking for installed packages
debsecan --suite trixie              # all CVEs affecting this system
debsecan --only-fixed                # CVEs with available fixes
debsecan --format detail             # verbose with descriptions
```

### AppArmor (Default Since Debian 10)

```bash
aa-status                            # show loaded profiles
aa-enforce /etc/apparmor.d/usr.sbin.nginx
aa-complain /etc/apparmor.d/usr.sbin.nginx
aa-genprof /usr/sbin/myapp           # generate new profile
```

Unlike Ubuntu, Debian ships fewer application profiles by default. Additional profiles available in the `apparmor-profiles` package.

### Firewall: nftables (Not UFW by Default)

Debian does not install or enable UFW by default. The native firewall is nftables (with an iptables compatibility shim).

```bash
nft list ruleset                     # view nftables rules
systemctl enable --now nftables      # enable persistent rules
cat /etc/nftables.conf               # permanent configuration
```

### needrestart

Checks which services need restarting after library upgrades:

```bash
needrestart -r l                     # list only (no prompts)
needrestart -r a                     # auto-restart all services
needrestart -k                       # check if kernel needs update
```

### debconf

Debian's package configuration database. Enables automated installs and reconfiguration:

```bash
debconf-show postfix                 # show current answers
dpkg-reconfigure postfix             # re-run configuration dialog
debconf-get-selections               # dump all answers
debconf-set-selections < answers.txt # restore answers for automation
```

## Common Pitfalls

**1. Missing the security suite in APT sources**
`<codename>-security` is a separate archive (`debian-security`), not part of the main one. Without it, systems receive no security patches.

**2. Mixing stable and testing/unstable repos without pinning**
Adding testing or unstable sources without proper pinning pulls hundreds of packages forward, creating a Frankenstein system. Always use explicit pinning in `/etc/apt/preferences.d/` when mixing suites.

**3. Using backports for libc6, systemd, or kernel without testing**
Backports are safe for application packages but risky for core system components. Only use kernel backports when hardware support requires it, and test thoroughly.

**4. Editing sources.list without updating non-free-firmware (Bookworm+)**
Debian 12 introduced `non-free-firmware` as a separate component from `non-free`. Systems upgraded from Bullseye may miss firmware updates unless this new component is added.

**5. Running apt full-upgrade on a remote server without needrestart**
After major upgrades, services using updated libraries keep running with stale code. Install and use `needrestart` to detect and restart affected services.

**6. Not checking held packages before release upgrades**
Held packages (`apt-mark showhold`) block `apt full-upgrade` and can cause partial upgrades. Always check and address holds before upgrading between releases.

**7. Ignoring debconf prompts during unattended upgrades**
Config file conflicts during upgrades prompt for resolution. Set `DEBIAN_FRONTEND=noninteractive` and `Dpkg::Options "--force-confold"` for automated upgrades to keep local changes.

**8. Assuming Ubuntu tooling works on Debian**
Debian does not ship snap, Netplan, UFW (by default), cloud-init (by default), or Ubuntu Pro. Commands like `snap install`, `netplan apply`, or `pro status` do not exist on stock Debian.

## Official Vendor Sources
Cite and fetch only these domains for Debian; anything else needs owner vetting.
- Vendor: Debian Project (packaged upstreams: OpenSSH, OpenSSL)
- Domains: `debian.org`, `wiki.debian.org`, `security-tracker.debian.org`, `bugs.debian.org`, `lists.debian.org`, `openssh.org`, `openssl-library.org`
- Key pages: https://www.debian.org/releases/stable/release-notes/whats-new.html , https://security-tracker.debian.org/tracker/ , https://www.openssh.org/releasenotes.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Debian 13 trixie ships OpenSSL 3.5 (ML-KEM, ML-DSA, hybrid `X25519MLKEM768` TLS 1.3) and OpenSSH 10.0p1 (default KEX `mlkem768x25519-sha256`); Debian 12 has OpenSSL 3.0 with no ML-KEM in TLS. Debian has no system-wide crypto policy, so upstream defaults apply.

- Always treat the bookworm-to-trixie upgrade as the PQC migration for TLS; there is no ML-KEM backport for OpenSSL 3.0.
- Never carry old hardening snippets that pin `KexAlgorithms`, `ssl_ecdh_curve` or `Groups` without the hybrid; they silently disable PQC.
- Always keep a classical fallback group/KEX after the hybrid for bookworm and older peers.

Read `references/pqc-security.md` for the per-release matrix, nginx/Apache/OpenSSH config, verification commands and interim hardening. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 11 Bullseye | `references/versions/11.md` | LTS ended 2026-08-31 (archived), kernel 5.10, OpenSSL 1.1.1, migration focus |
| 12 Bookworm | `references/versions/12.md` | Oldstable in LTS, kernel 6.1, non-free-firmware, merged /usr, OpenSSL 3.0 |
| 13 Trixie | `references/versions/13.md` | Current stable, kernel 6.12, APT 3.0, deb822, `/tmp` on tmpfs, 64-bit time_t, no i386 installs, riscv64 |

Forky (14, testing) has no release notes yet. The trixie notes already announce that GSS-API support leaves the main OpenSSH packages in forky.

## Diagnostic Scripts

Read-only. `scripts/01-system-health.sh` to `08-service-health.sh` cover health, performance, journal, storage, network, security, packages and services. Release-specific: `scripts/versions/11/10-eol-migration.sh`, `scripts/versions/12/10-firmware-audit.sh`, `scripts/versions/13/10-trixie-features.sh`.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Debian philosophy, release process, package management internals, installer, backports, archive structure. Read for "how does X work" questions.
- `references/diagnostics.md` -- reportbug, dpkg tools, apt diagnostics, debsecan, security tracking, debootstrap, orphaned packages. Read when troubleshooting errors.
- `references/best-practices.md` -- Hardening, backports strategy, release upgrades, debsecan, needrestart, unattended-upgrades, CIS hardening. Read for design and operations questions.
- `references/encryption.md` -- Storage (disk/volume) and transport encryption defaults, post-quantum status, actions and vendor sources. Read for encryption-at-rest, TLS/SSH or PQC questions.
