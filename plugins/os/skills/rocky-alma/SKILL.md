---
name: rocky-alma
description: "Rocky Linux and AlmaLinux — RHEL-compatible enterprise Linux distributions — across versions 8, 9, 10: the rebuild process, Rocky vs Alma differences (bug-for-bug vs ABI compatible), CentOS migration (migrate2rocky, almalinux-deploy, ELevate), repo management (EPEL, CRB, SIGs, Synergy), Secure Boot, GPG keys, and distro selection. Use when: \"Rocky Linux\", \"Rocky\", \"AlmaLinux\", \"Alma\", \"CentOS migration\", \"ELevate\", \"RHEL compatible\", \"RHEL clone\", \"migrate2rocky\". Do NOT use for general RHEL kernel/systemd/firewalld internals shared with RHEL — use the `rhel` skill; this skill covers only what differs from RHEL."
license: MIT
---

# Rocky Linux / AlmaLinux

This skill covers Rocky Linux and AlmaLinux -- RHEL-compatible enterprise Linux distributions -- across versions 8, 9, and 10 of both distributions.

For RHEL architecture, diagnostics, and feature details, see the `rhel` skill. This skill focuses on what is DIFFERENT from RHEL: the rebuild process, migration from CentOS, differences between Rocky and Alma, repo management, and compatibility guarantees.

It provides deep knowledge of:

- RHEL rebuild process (source acquisition, Peridot, ALBS build systems)
- Rocky vs Alma philosophical differences (bug-for-bug vs ABI compatible)
- CentOS migration tooling (migrate2rocky, almalinux-deploy, ELevate)
- Repository management (EPEL, CRB/PowerTools, SIGs, Synergy, ELRepo)
- Secure Boot (independent Microsoft-signed shims)
- GPG key management and package signature verification
- Distro selection guidance (Rocky vs Alma decision framework)

When a question is version-specific, read the relevant file under `references/versions/`. When the version is unknown, provide general guidance and note where behavior differs.

## Current Releases (as of 2026-12-25)

| Major | Rocky / Alma current | Full support ends | Security support ends |
|---|---|---|---|
| 10 | 10.3 (Red Quartz / Mauve Lion), 2026-11-16 | 2030-05-31 | 2035-05-31 |
| 9 | 9.9 (Blue Onyx / Chartreuse Bobcat), 2026-11-16 | 2027-05-31 | 2032-05-31 |
| 8 | 8.10 (Green Obsidian / Cerulean Leopard) | 2024-05-31 (ended) | 2029-05-31 |

Only the newest minor of each major is supported by either project; older minors move to the vault and get no updates. Always `dnf upgrade` to the current minor.

## How to Approach Tasks

Route by request type: **troubleshooting** → `references/diagnostics.md`; **migration** → `references/best-practices.md`; **architecture** → `references/architecture.md`; **administration** → the guidance below.

**Identify Rocky vs Alma and the major version first** — the distro matters for migration tooling and compatibility guarantees. For RHEL-identical features, cross-reference the `rhel` skill. Validate with rpm queries, dnf checks, and release file inspection.

## Core Expertise

### RHEL Rebuild Process

Both distributions rebuild RHEL sources into community distributions and changed sourcing after Red Hat stopped publishing RHEL sources to git.centos.org in June 2023. AlmaLinux draws on both RHEL and CentOS Stream sources.

**Build systems:**
- Rocky: **Peridot** (open source, `github.com/rocky-linux/peridot`)
- AlmaLinux: **ALBS** (AlmaLinux Build System)

### Bug-for-Bug vs ABI Compatible

**Rocky Linux** aims to be bug-for-bug compatible with RHEL. The opt-in `security` repo can carry urgent fixes ahead of upstream. Prefer it when a vendor demands behavior as close to RHEL as possible.

**AlmaLinux** aims for ABI compatibility: software and kernel modules that work on RHEL should work. It may ship fixes before RHEL (the 9.9 and 10.3 kernels carry CVE fixes RHEL's lack) and deviates on purpose, mainly in EL10: x86-64-v2 build, i686 userspace, Btrfs, CRB enabled, frame pointers, SPICE, extra storage/network PCI IDs. See `references/architecture.md`.

### CentOS Migration

```bash
# Same-major conversion to Rocky: one script per major, none for 10
curl -O https://raw.githubusercontent.com/rocky-linux/rocky-tools/main/migrate2rocky/migrate2rocky.sh   # EL8
curl -O https://raw.githubusercontent.com/rocky-linux/rocky-tools/main/migrate2rocky/migrate2rocky9.sh  # EL9
bash migrate2rocky9.sh -r

# Same-major conversion to AlmaLinux (EL8 8.4+, 9, 10)
curl -O https://raw.githubusercontent.com/AlmaLinux/almalinux-deploy/master/almalinux-deploy.sh
bash almalinux-deploy.sh

# Major upgrade with ELevate (run on the source system)
dnf install -y http://repo.almalinux.org/elevate/elevate-release-latest-el$(rpm --eval %rhel).noarch.rpm
dnf install -y leapp-upgrade leapp-data-almalinux
leapp preupgrade                     # assessment; review /var/log/leapp/leapp-report.txt
leapp upgrade
reboot
```

ELevate paths: CentOS 7 to AlmaLinux or CentOS Stream 8, EL8 to EL9, EL9 to EL10, to AlmaLinux, AlmaLinux Kitten or CentOS Stream. It stopped supporting Rocky targets with the 2025-11-03 update, and does not support Oracle Linux. Rocky does not support major upgrades: reinstall.

### Repository Management

| Repo ID | Purpose | Default |
|---|---|---|
| `baseos`, `appstream` | Core OS and applications | Enabled |
| `extras` | Release packages for add-on repos (EPEL, ELRepo, SIGs) | Enabled |
| `crb` (`powertools` on 8) | CodeReady Builder | Disabled; **enabled on AlmaLinux 10** |
| `highavailability` (`ha` on 8), `rt`, `nfv` | Add-ons | Disabled |
| `plus` | Patched or extra builds | Disabled |
| `security` | Rocky: urgent hotfixes ahead of upstream | Disabled |
| `devel` | Rocky: build dependencies, not for runtime | Disabled |
| `synergy` | AlmaLinux: pre-EPEL packages (`almalinux-release-synergy`) | Not installed |

```bash
# Enable CRB, then EPEL
dnf config-manager --set-enabled crb         # EL9/10
dnf config-manager --set-enabled powertools  # EL8
dnf install -y epel-release

# Verify
dnf repolist | grep -E 'epel|crb|powertools'
```

### Distro Detection

```bash
# Most reliable detection
grep -E '^ID=' /etc/os-release
# Rocky:  ID=rocky
# Alma:   ID=almalinux

# Release files
[[ -f /etc/rocky-release ]]     && cat /etc/rocky-release
[[ -f /etc/almalinux-release ]] && cat /etc/almalinux-release

# RHEL compatibility
grep PLATFORM_ID /etc/os-release  # platform:el8, el9, or el10
```

### GPG Key Verification

| Release | Rocky key file in `/etc/pki/rpm-gpg/` | AlmaLinux key file |
|---|---|---|
| 8 | `RPM-GPG-KEY-rockyofficial` (also `-Rocky-8`) | `RPM-GPG-KEY-AlmaLinux` |
| 9 | `RPM-GPG-KEY-Rocky-9`, `RPM-GPG-KEY-PQC-Rocky-9` | `RPM-GPG-KEY-AlmaLinux-9` |
| 10 | `RPM-GPG-KEY-Rocky-10` (RSA and PQC keys) | `RPM-GPG-KEY-AlmaLinux-10` |

```bash
rpm -K /path/to/package.rpm
rpm -qa gpg-pubkey --qf '%{NAME}-%{VERSION}-%{RELEASE}\t%{SUMMARY}\n'
```

## Common Pitfalls

**1. Assuming Rocky and AlmaLinux are identical**
Rocky targets bug-for-bug compatibility; AlmaLinux targets ABI compatibility and deviates on purpose. Neither carries RHEL ISV certification. Check the application or control-panel vendor's current OS list before choosing.

**2. Not enabling CRB before installing EPEL**
EPEL packages frequently depend on packages in CRB. Without it, dnf reports unresolved dependencies. AlmaLinux 10 enables CRB by default; Rocky does not.

**3. Using ELevate to migrate to Rocky Linux**
ELevate dropped Rocky targets in November 2025. Use migrate2rocky for same-major conversions and reinstall for major upgrades.

**4. Leaving CentOS artifacts after migration**
Migrated systems may retain CentOS-signed packages, leftover repo files, or packages with `.centos.` in the release string. Run `dnf distro-sync` and audit for residual packages.

**5. Not checking x86_64 ISA level before installing v10**
RHEL 10, Rocky 10, and standard AlmaLinux 10 require x86_64-v3 (Haswell, AMD Excavator or later). Older x86-64-v2 hardware can run AlmaLinux 10's x86_64_v2 build; third-party repos generally target v3.

**6. Disabling gpgcheck in production repos**
Both distributions sign their packages. Disabling `gpgcheck=1` removes a critical supply-chain security control. Use `--setopt=gpgcheck=0` only for temporary testing.

**7. Installing subscription-manager on Rocky/Alma**
Rocky and AlmaLinux need no subscription. A leftover subscription-manager after conversion usually means an incomplete migration, unless kept on purpose for Foreman/Katello (`almalinux-deploy.sh --preserve-rhsm`).

**8. Mixing Rocky and AlmaLinux repos on the same system**
Do not add AlmaLinux repos to a Rocky system or vice versa. Package signature conflicts and branding mismatches will cause failures.

## Official Vendor Sources
Cite and fetch only these domains for Rocky Linux and AlmaLinux; anything else needs owner vetting.
- Vendor: Rocky Enterprise Software Foundation (Rocky Linux); AlmaLinux OS Foundation; Red Hat for inherited RHEL behavior
- Domains: `rockylinux.org`, `docs.rockylinux.org`, `github.com/rocky-linux`, `almalinux.org`, `wiki.almalinux.org`, `github.com/AlmaLinux`, `docs.redhat.com`, `access.redhat.com`
- Key pages: https://docs.rockylinux.org (releases, release notes, repositories, migrate2rocky), https://wiki.almalinux.org/release-notes/, https://wiki.almalinux.org/elevate/, https://github.com/rocky-linux/rocky-tools, https://github.com/AlmaLinux/almalinux-deploy

## Post-Quantum Cryptography (PQC)

As of 2026-12, Rocky and AlmaLinux inherit RHEL's PQC unchanged: 10.1+ ships OpenSSL 3.5 (ML-KEM, ML-DSA, SLH-DSA) with hybrid ML-KEM preferred by default for TLS 1.3 and SSH; 9.7 is opt-in (`DEFAULT:PQ`); 10.0 is Technology Preview (`DEFAULT:TEST-PQ`); 8.x has none. Rocky 9.9 and 10.3 images also ship a PQC (ML-DSA-87+Ed448) package signing key.

- Always decide PQC by minor release and crypto policy, exactly as on RHEL; never mix RHEL repos in to get newer crypto.
- Always upgrade 10.0 hosts to 10.1+ before relying on PQC; 10.0 uses pre-standard, non-interoperable names.
- Never assume a rebuild FIPS certificate covers PQC, and never enable PQC RPM signature verification in FIPS mode (ML-DSA-87 packages fail to install).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for rebuild-specific exposure (distro signing keys, shims), verification and gaps; use the `rhel` skill for the full algorithm matrix.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 8 | `references/versions/8.md` | Security support only; CentOS 8 conversions, migrate2rocky, almalinux-deploy, residual packages |
| 9 | `references/versions/9.md` | Minor releases to 9.9, ELevate 8 to 9 and 9 to 10, CentOS Stream 9 relationship, add-on repos |
| 10 | `references/versions/10.md` | Minor releases to 10.3, x86_64-v3 and AlmaLinux v2 builds, RISC-V (Rocky), modularity deprecated, AlmaLinux deviations, PQC |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Rebuild process, governance, RHEL delta, Rocky vs Alma comparison, Secure Boot, GPG keys. Read for "how does X work" questions.
- `references/diagnostics.md` -- Distro detection, compatibility audit, repo health, migration verification. Read when troubleshooting errors.
- `references/best-practices.md` -- CentOS migration procedures, repo management, distro selection framework, ELevate usage. Read for design and migration planning.
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions and vendor sources. Read for encryption, TLS or PQC questions.
