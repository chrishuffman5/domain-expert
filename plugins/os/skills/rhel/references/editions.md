# RHEL Editions, Subscriptions, and Variants

## 1. Subscription Tiers

| Feature | Self-Support | Standard | Premium |
|---------|-------------|----------|---------|
| Portal, downloads, updates | Yes | Yes | Yes |
| Phone / web cases | No | Business hours | Sev 1-2: 24x7; Sev 3-4: business hours |
| Sev 1 initial response | None | 1 business hour | 1 hour |
| Sev 2 initial response | None | 4 business hours | 2 hours |
| US list price, RHEL Server, 1 year | $383.90 | $878.90 | $1,428.90 |

Prices checked 2026-12-24: https://www.redhat.com/en/store/red-hat-enterprise-linux-server

**Self-Support**: physical systems only, not intended for production, cannot be stacked.
**Standard**: business-hours support; physical, cloud or virtual guest.
**Premium**: 24x7 for severity 1 and 2.

Sources: https://www.redhat.com/en/store/red-hat-enterprise-linux-server, https://access.redhat.com/support/offerings/production/sla

---

## 2. Product Variants

| Variant | Use Case | Differentiators |
|---------|----------|-----------------|
| RHEL Server | General-purpose | Broadest hardware certification |
| RHEL Workstation | Developer / CAD / graphics | Desktop with OpenGL, 3D drivers |
| RHEL for SAP Solutions | SAP NetWeaver / S/4HANA | Long-lived minor releases (E4S on 8.x and 9.x/10.0-10.4 legacy streams; Extended Life Cycle Premium later), HANA tunables |
| RHEL for Edge | IoT and edge computing | rpm-ostree image-based updates, minimal footprint |
| RHEL for HPC | Clusters | MPI tuning, InfiniBand support |
| RHEL for ARM (aarch64) | ARM64 cloud/edge | Graviton/Ampere certified |
| RHEL for IBM Z (s390x) | IBM Z mainframe | z15+ certified |
| RHEL for IBM Power (ppc64le) | IBM Power Systems | POWER9/POWER10 support |

RHEL for Edge (rpm-ostree) makes updates image-based and atomic. For new image-based designs on 9 and 10, use image mode (`bootc`).

---

## 3. Add-Ons

| Add-On | Purpose |
|--------|---------|
| High Availability (HA) | Pacemaker + Corosync cluster stack, fence agents |
| Resilient Storage | GFS2 shared filesystem, DLM |
| Smart Management | Satellite for on-premises content management |
| Extended Life Cycle, Premium | Unified extended support for even-numbered minors (see Lifecycle) |
| Extended Update Support (EUS) | Legacy minor-release streams on RHEL 8 and 9 |
| Update Services for SAP (E4S) | Legacy long-lived SAP streams; RHEL 10.4 is planned as the last |

---

## 4. Developer Program

### Individual Developer Subscription (No-Cost)

- Up to 16 physical or virtual nodes; one subscription per individual Red Hat account
- Allowed for development, testing and small production use
- Self-service support only
- Renew as described at developers.redhat.com
- Teams and organizations use Red Hat Developer Subscription for Teams; IBM Power and Z are covered only there

Source: https://developers.redhat.com/articles/faqs-no-cost-red-hat-enterprise-linux

---

## 5. Simple Content Access (SCA)

SCA removes per-system subscription attachment. Enabled at the organization level.

| Aspect | Classic Mode | SCA Mode |
|--------|-------------|----------|
| Attachment | Required per-system | Not required |
| Repo access | Gated by certs | All purchased content org-wide |
| `subscription-manager attach` | Required | Not needed; removed in RHEL 10 |

Systems still must be registered. SCA is the default for new accounts since 2022.

---

## 6. RHEL Lifecycle

RHEL 8, 9 and 10 each have a ten-year life cycle, then an Extended Life Phase.

| Phase | Duration | Scope |
|-------|----------|-------|
| Full Support | Years 1-5 | New minor releases, features, hardware enablement, security and bug fixes |
| Maintenance Support | Years 6-10 | Security errata (Critical, Important, and Moderate with CVSS 7 or higher) and urgent or selected high-priority bug fixes |
| Extended Life Phase | After year 10 | Limited; paid extended support is separate |

| Major | GA | Full Support ends (about) | Maintenance ends (about) |
|-------|----|---------------------------|--------------------------|
| 8 | May 2019 | May 2024 | May 2029 |
| 9 | May 2022 | May 2027 | May 2032 |
| 10 | May 2025 | May 2030 | May 2035 |

**Extended Life Cycle, Premium (ELCP)** replaces the separate EUS, Enhanced EUS and E4S offerings from RHEL 9 on. It covers eligible minors for 6 years from their GA (9 years for the final `.10` minor): 8.10; 9.2, 9.4, 9.6, 9.8, 9.10; 10.2, 10.4, 10.6, 10.8, 10.10. Odd-numbered minors get no extended support. ELCP replaces the ELS add-on starting with RHEL 8.10 on 2029-06-01. Legacy streams already bought run to their committed dates (for example RHEL 9.6 EUS to 2027-05-31, 9.8 EUS to 2028-05-31).

Sources: https://access.redhat.com/support/policy/updates/errata, https://access.redhat.com/support/policy/updates/errata_legacy

---

## 7. Content Delivery

### Repositories

| Repository | Content |
|------------|---------|
| BaseOS | Core OS packages (full lifecycle) |
| AppStream | Applications and runtimes (shorter lifecycle) |
| CodeReady Builder (CRB) | Developer tools and build deps (not for production) |
| Supplementary | Proprietary / third-party components |

### Red Hat Satellite

On-premises content mirror providing Content Views (repo snapshots), Lifecycle Environments (Dev/QA/Prod), activation keys, and synchronization scheduling.

---

## 8. Convert2RHEL

In-place conversion from EL-compatible distributions to the same RHEL minor release. Check the source minor before planning; CentOS Stream is not a listed source.

| Source OS | Supported versions (2026-12) |
|-----------|------------------------------|
| CentOS Linux | 8.5, 7.9 |
| Oracle Linux | 9.9, 8.10, 7.9 |
| Rocky Linux | 9.9, 9.8, 8.10 |
| AlmaLinux | 9.9, 9.8, 8.10 |

Source: https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/8/html/converting_from_a_linux_distribution_to_rhel_using_the_convert2rhel_utility/con_supported-conversion-paths_converting-from-a-linux-distribution-to-rhel

---

## 9. Image Builder

Creates customized RHEL images for various deployment targets.

### Output Formats

| Format | Use Case |
|--------|----------|
| qcow2 | KVM/QEMU, OpenStack |
| vmdk | VMware vSphere |
| ami | AWS EC2 |
| vhd | Azure, Hyper-V |
| iso | Bare metal |
| container | OCI container image |
| edge-commit | RHEL for Edge (OSTree) |

For bootable container images (image mode) use the `image-builder` CLI (generally available in 10.3 and 9.9); `bootc-image-builder` is deprecated.

### Workflow (osbuild-composer)

```bash
systemctl enable --now osbuild-composer.socket
composer-cli blueprints push blueprint.toml
composer-cli compose start my-image qcow2
composer-cli compose status
composer-cli compose image <UUID>
```

---

## Choosing the Right Subscription

```
Development, learning, small self-run workload?
  -> Individual Developer Subscription (no cost, up to 16 systems)

Non-production physical servers with internal expertise?
  -> Self-Support

Standard production, business-hours support?
  -> Standard

Mission-critical, 24x7 for severity 1 and 2?
  -> Premium

Need to stay on a specific minor release for years?
  -> Extended Life Cycle, Premium on an even-numbered minor (9.x, 10.x; 8.10)

SAP on long-lived minors?
  -> RHEL for SAP Solutions
```
