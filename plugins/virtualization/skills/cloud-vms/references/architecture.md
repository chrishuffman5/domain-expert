# Cloud VMs Architecture Reference

## Instance Type Families

### AWS EC2

| Family | Purpose | Examples |
|--------|---------|---------|
| General Purpose | Balanced compute/memory/network | m8i, m8a, m8g, m9g, t8i, t9g |
| Compute Optimized | High CPU-to-memory ratio | c8i, c8a, c8g, c9g, hpc8a |
| Memory Optimized | Large in-memory datasets | r8i, r8g, r9g, x8g, x9g, u7i |
| Storage Optimized | High I/O, local NVMe or dense HDD | i7i, i7ie, i8g, i9g, d3 |
| Accelerated | GPU, FPGA, Inferentia, Trainium | p5, p6, p7, g6, g7, f2, inf2, trn2, trn3 |

Suffixes: `i` Intel, `a` AMD, `g` Graviton (Arm), `d` local NVMe, `n` higher network. Older families from m5/c5/r5 onward are still current generation. F1 and P3 (except P3dn) are gone; use F2 and P5 or later. Since February 2026, nested virtualization (KVM, Hyper-V) works on some virtual instances, starting with C8i, M8i and R8i, not only on bare metal.

Source: https://docs.aws.amazon.com/ec2/latest/instancetypes/instance-types.html (fetched 2026-12-25)

### Azure VMs

| Family | Purpose | Examples |
|--------|---------|---------|
| B-series v2 | Burstable, dev/test | B2s_v2, B2as_v2, B2ps_v2 |
| D-series | General purpose | Dsv7, Dasv7, Dpsv7; D4s_v6, D4s_v5 |
| E-series | Memory optimized | Esv7, Easv7; E8s_v6, E8s_v5 |
| F-series | Compute optimized | Fasv7, Falsv7, Famsv7; F8as_v6 |
| N-series | GPU workloads | ND GB300 v6, ND H200 v5, NCads H100 v5, NVads A10 v5, NVads V710 v5 |
| L-series | Storage optimized | Lsv4, Lasv4; L8s_v3 |
| M-series | Memory extreme, SAP HANA | Msv3, Mdsv3, Mbsv3 |

**Retirements to check in existing estates:**

| Size series | Date |
|---|---|
| NCv3 | Retired 2025-09-30 |
| NVv3, NVv4 | Retired 2026-09-30 |
| NP, HC, HBv2 | 2027-05-31 |
| D, Ds, Dv2, Dsv2, Ls | 2028-05-01 |
| B-series v1, Fsv2, Av2, Lsv2, G, Gs | 2028-11-15 |
| Dv3, Dsv3, Ev3, Esv3 | 2029-11-15 |

Source: https://learn.microsoft.com/en-us/azure/virtual-machines/sizes/lifecycle/retirements-and-capacity-restrictions (fetched 2026-12-25)

### Google Compute Engine

| Family | Purpose | Examples |
|--------|---------|---------|
| e2 | Cost-optimized general purpose | e2-micro, e2-standard-4 |
| n2/n2d | Balanced (Intel/AMD) | n2-standard-4, n2d-highmem-8 |
| n4 / n4d / n4a | Flexible general purpose (Intel / AMD / Axion Arm) | n4-standard-4, n4d-standard-4 |
| c4 / c4d / c4a | High-performance general purpose (Intel / AMD / Axion Arm) | c4-standard-4, c4a-standard-4 |
| c3 / c3d | Previous high-performance general purpose | c3-standard-4, c3d-highcpu-16 |
| h4d, h3, c2, c2d | Compute optimized, HPC | c2d-highcpu-16 |
| m4, x4, m3 | Memory optimized, SAP HANA | m3-megamem-64 |
| z3 | Storage optimized, local SSD | z3 types |
| a4, a4x, a3 | GPU training and large inference | a3-highgpu-8g |
| g4, g2 | GPU inference and graphics | g2-standard-4 |

C3 and C3D are general purpose, not compute optimized. C4, N4, M4, X4, A4, G4 and H4D series accept **Hyperdisk only**: `--boot-disk-type=pd-ssd` fails on them, so use `hyperdisk-balanced`.

Source: https://docs.cloud.google.com/compute/docs/general-purpose-machines and https://docs.cloud.google.com/compute/docs/disks/persistent-disks (fetched 2026-12-25)

---

## Storage

### AWS EBS Volume Types

| Type | Use Case | Max IOPS | Max Throughput |
|------|----------|----------|----------------|
| gp3 | General purpose SSD (use this), up to 64 TiB | 80,000 | 2,000 MiB/s |
| gp2 | General purpose SSD (legacy, but still the API/CLI default) | 16,000 | 250 MiB/s |
| io2 | Provisioned IOPS, databases | 256,000 | 4,000 MiB/s |
| st1 | Throughput HDD, big data | 500 | 500 MiB/s |
| sc1 | Cold HDD, infrequent access | 250 | 250 MiB/s |

### Azure Managed Disk Types

| Type | Use Case | Max IOPS |
|------|----------|----------|
| Standard HDD | Dev/test, infrequent access | 2,000 |
| Standard SSD | Web servers, light apps | 6,000 |
| Premium SSD | Production workloads | 20,000 |
| Premium SSD v2 | Flexible IOPS/throughput | 80,000 |
| Ultra Disk | Mission-critical, sub-ms latency | 400,000 |

Ultra Disk and Premium SSD v2 are data disks only and cannot hold the OS. Standard HDD as an OS disk retires 2028-09-08.

### GCP Persistent Disk and Hyperdisk Types

| Type | Use Case | Max IOPS |
|------|----------|----------|
| pd-standard | HDD, sequential workloads | varies by size |
| pd-balanced | Balanced SSD (default) | 80,000 |
| pd-ssd | Performance SSD | 100,000 |
| pd-extreme | Highest IOPS | 120,000 |
| Hyperdisk Balanced | Default choice for new series; bootable, IOPS and throughput set separately | 160,000 |
| Hyperdisk Extreme | Provisioned IOPS | 350,000 |

### Ephemeral Storage

- **AWS Instance Store** -- NVMe physically attached to host. Data lost on stop/terminate. Cannot be detached or reattached.
- **Azure Temp Disk** -- Local SSD on host. Data lost on deallocate/resize. Size varies by VM family.
- **GCP Local SSD** -- 375 GB NVMe each, up to 24 per instance. Data lost on stop/terminate.

All ephemeral storage is unsuitable for persistent data. Use for caches, scratch space, and temporary processing only.

---

## Networking

### Virtual Networks

| Feature | AWS | Azure | GCP |
|---------|-----|-------|-----|
| Network scope | VPC (regional) | VNet (regional) | VPC (global) |
| Subnet scope | Availability Zone | Regional | Regional |
| Default behavior | Default VPC per region | No default VNet | Default network (auto-mode) |
| Peering | VPC Peering (non-transitive) | VNet Peering | VPC Peering |
| Private connectivity | PrivateLink, VPN, Direct Connect | Private Endpoint, VPN, ExpressRoute | Private Service Connect, VPN, Interconnect |

### Firewall Models

| Feature | AWS Security Groups | Azure NSGs | GCP Firewall Rules |
|---------|-------------------|-----------|-------------------|
| Attachment | Per-ENI (default quota 5 per network interface) | Per-NIC or per-subnet | Per-network, targeted via tags |
| Statefulness | Stateful | Stateful | Stateful |
| Default inbound | Deny all | Deny all | Deny all (except default-allow rules) |
| Default outbound | Allow all | Allow all | Allow all |
| Rule format | Protocol/port/source | Priority/protocol/port/source/action | Priority/protocol/port/source/target-tags |

### Static IPs

- **AWS**: Elastic IP -- allocated to account, associated with ENI. AWS charges for every public IPv4 address, in use or idle, including auto-assigned ones.
- **Azure**: Public IP (Standard SKU) -- static allocation, zone-redundant. Must be explicitly associated.
- **GCP**: Static external address -- reserved per region. Charges when unattached.

---

## High Availability

### AWS

- **Availability Zones** -- Physically separate datacenters within a region.
- **Placement Groups** -- Cluster (low-latency), Spread (max 7 per AZ, separate hardware), Partition (isolated racks).
- **Auto Scaling Groups** -- Launch template-based, health checks via EC2 or ELB, scaling policies.

### Azure

- **Availability Sets** -- Fault domains + update domains within a datacenter.
- **Availability Zones** -- Physically separate datacenters within a region (99.99% SLA).
- **Proximity Placement Groups** -- Co-locate VMs for low latency.
- **VM Scale Sets (VMSS)** -- Auto-scaling group with flexible or uniform orchestration.

### GCP

- **Zones** -- Independent failure domains within a region.
- **Managed Instance Groups (MIG)** -- Auto-scaling, auto-healing, rolling updates via instance templates.
- **Sole-Tenant Nodes** -- Dedicated physical hosts for compliance and licensing.

---

## Instance Lifecycle States

### AWS

```
pending -> running -> stopping -> stopped -> (start again)
                   -> shutting-down -> terminated
```

`stop` always deallocates compute. EBS volumes persist. `terminate` is permanent.

### Azure

```
Creating -> Running -> Stopping -> Stopped -> Deallocating -> Deallocated -> (start again)
                    -> Deleting -> Deleted
```

`Stopped` (OS halted) still bills compute. `Deallocated` releases compute resources.

### GCP

```
PROVISIONING -> STAGING -> RUNNING -> STOPPING -> TERMINATED -> (start again)
                        RUNNING -> SUSPENDING -> SUSPENDED -> (resume)
```

`stop` always deallocates compute. `delete` is permanent. `suspend` preserves memory state.

---

## Identity and Access

| Feature | AWS | Azure | GCP |
|---------|-----|-------|-----|
| Instance identity | IAM Instance Profile (role) | Managed Identity (MSI) | Service Account |
| Metadata endpoint | `169.254.169.254` (IMDSv2) | `169.254.169.254` (header required) | `metadata.google.internal` (header required) |
| SSH key management | Key pairs (RSA/ED25519) | SSH keys at creation or extension | OS Login (IAM) or project metadata |
| Agentless access | SSM Session Manager | Serial Console, Run Command | IAP tunnel, Serial Console |

---

## Purchasing Models

| Model | AWS | Azure | GCP |
|-------|-----|-------|-----|
| On-demand | Per-second billing | Per-second billing | Per-second billing |
| Commitment | Reserved Instances, Savings Plans | Reserved VM Instances, savings plan for compute | Committed Use Discounts (CUDs) |
| Preemptible | Spot Instances (up to 90% off) | Spot VMs (variable price by region and size) | Spot VMs (up to 91% off) |
| Sustained use | None (use RI/SP) | None | Sustained Use Discounts, automatic, on N1, N2, N2D, C2, M1 and M2 only |

Prices checked 2026-12-07: https://aws.amazon.com/ec2/spot/pricing/; 2026-12-26: https://cloud.google.com/spot-vms
