# SLES Editions Reference

Edition comparison, module/extension details, lifecycle, and LTSS information for SUSE Linux Enterprise.

---

## SLES vs SLED

| Feature | SLES (Server) | SLED (Desktop) |
|---|---|---|
| Full name | SUSE Linux Enterprise Server | SUSE Linux Enterprise Desktop |
| Default network daemon (15) | Wicked | NetworkManager |
| Desktop environment | None (optional) | GNOME (default) |
| Target workload | Server, virtualization, cloud | Developer workstations |
| Admin tool | YaST (15), Cockpit (16) | YaST (15) |
| Available modules | All server modules | Workstation-oriented subset |
| SAP support | Yes (with extension) | No |
| HA support | Yes (with extension) | No |

---

## SUSE Linux Micro (formerly SLE Micro)

SUSE Linux Micro (latest 6.2, supported to 2029-11-30) is SUSE's immutable/minimal OS for containers and edge deployments:

- Uses transactional updates (read-only root filesystem)
- Minimal footprint -- no YaST GUI, minimal package set
- `transactional-update` replaces zypper for OS changes
- Based on SLES package base but different deployment model
- Cockpit for web-based management (no YaST)
- Designed for Kubernetes nodes, edge computing, and containerized workloads

---

## SLES for SAP Applications

Separate product bundling SLES with SAP-specific capabilities:

- Pre-configured with saptune for SAP HANA and NetWeaver tuning
- SAP-certified kernel configuration
- Includes SUSE HA Extension for SAP system replication
- Extended support lifecycle aligned with SAP product lifecycle
- SAP-specific YaST modules (15)
- SAP HANA resource agents: SAPHana/SAPHanaTopology on 15; SAPHanaSR-angi is the standard for new installations on 16
- On 16: SELinux is permissive by default, each minor release has 5 years of support
- Separate product SKU -- not a module/extension of base SLES

---

## Modules and Extensions Detail

The module list applies to SLES 15. SLES 16 has no modules; only extensions remain.

### Modules (Included in Base Subscription)

| Module | Identifier | Purpose |
|---|---|---|
| Basesystem | sle-module-basesystem | Core RPMs, kernel, glibc, systemd (required) |
| Server Applications | sle-module-server-applications | Apache, nginx, MariaDB, PostgreSQL, BIND |
| Desktop Applications | sle-module-desktop-applications | GNOME, Qt libraries, desktop tools |
| Development Tools | sle-module-development-tools | GCC, GDB, make, cmake, git, perf |
| Containers | sle-module-containers | Podman, Buildah, Skopeo |
| Python 3 | sle-module-python3 | Current Python 3 with pip, virtualenv |
| Web and Scripting | sle-module-web-scripting | PHP, Node.js, Ruby |
| Legacy | sle-module-legacy | Older libraries for compatibility |
| Public Cloud | sle-module-public-cloud | cloud-init, provider agents |
| HPC | sle-module-hpc | MPI, Slurm (moved from separate product in SP6) |
| Systems Management | sle-module-systems-management | Salt, Ansible |

### Extensions (Separate License Required)

| Extension | Identifier | Purpose |
|---|---|---|
| HA Extension | sle-ha | Pacemaker, Corosync, HAWK, SBD |
| Live Patching (15) | sle-module-live-patching | Rebootless kernel patches; included in the base subscription on 16 |
| Workstation Extension | sle-we | Additional desktop tools for SLES |
| SUSE Multi-Linux Manager client tools (formerly SUSE Manager) | see SCC product list | Fleet management integration |
| Confidential Computing (SP6) | sle-module-confidential-computing | Intel TDX, AMD SEV (tech preview) |

---

## Lifecycle

Dates from suse.com/lifecycle, checked 2026-12-25.

| Release | GA | General support ends | LTSS / LTS ends |
|---|---|---|---|
| 15 SP4 | 2022-06-21 | 2023-12-31 | 2026-12-31 |
| 15 SP5 | 2023-06-20 | 2024-12-31 | 2027-12-31 |
| 15 SP6 | 2024-06-26 | 2025-12-31 | 2028-12-31 |
| 15 SP7 (last 15) | 2025-06-17 | 2031-07-31 | 2034-07-31 |
| 16.0 | 2025-11-04 | 2027-11-30 | 2030-11-30 |
| 16.1 | 2026-11-10 | 2028-11-30 | 2031-11-30 |

### Lifecycle Rules

- **SLES 15**: earlier service packs have short overlap after the successor; SP7 carries general support to 2031.
- **SLES 16**: a minor release every year; 16.0 to 16.5 get 2 years of general support, 16.6 (planned last) gets 4. LTS is bought in 12-month steps up to 3 years.
- **Module lifecycle (15)**: modules may end before the base; check the module's dates on suse.com/lifecycle.

### Lifecycle Commands

```bash
cat /etc/os-release                # Release and service pack
SUSEConnect --status-text          # Registration and subscription state
```

---

## LTSS (15) and LTS (16)

Separately licensed extension of security fixes for one release beyond general support, for systems that cannot move yet. No new features.

Use it for application certification tied to a release, regulatory constraints, or staged fleet migrations.

---

## Content Delivery Architecture

### SUSE Customer Center (SCC)

SCC is the cloud-hosted registration and content delivery service. All SLES systems register with SCC (or a local proxy) to receive updates.

### RMT (Repository Mirroring Tool)

For air-gapped or bandwidth-limited environments. RMT syncs content from SCC and serves it locally.

### SUSE Multi-Linux Manager (formerly SUSE Manager)

Enterprise-scale systems management platform providing:
- Centralized patch management across large fleets
- Configuration management
- Monitoring and compliance reporting
- Salt-based infrastructure automation
- Content lifecycle management (staging, testing, production channels)

---

## Migration Paths

- **Within 15**: `zypper migration` moves the base product and all modules to the next service pack (target SP7).
- **15 to 16**: Distribution Migration System (`suse-migration-sle16-activation`), offline. 16.0 accepts SP6 and SP7; 16.1 accepts SP5, SP6 and SP7.
- **16.0 to 16.1**: online upgrade.
- **SLES 12 to 15**: supported through the SUSE upgrade documentation; plan it as a major migration.

### Migration from Other Distributions

SUSE documents conversion from RHEL-compatible systems; verify the supported tool and source releases in current SUSE documentation before using it.
