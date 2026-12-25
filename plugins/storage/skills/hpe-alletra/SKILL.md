---
name: hpe-alletra
description: "HPE Alletra enterprise storage portfolio spanning Alletra 5000/6000/9000 and Alletra Storage MP B10000/X10000: CASL architecture, DASE disaggregation, InfoSight AIOps, GreenLake consumption, Peer Persistence, StoreOnce backup integration, and HPE CSI driver for Kubernetes. Use for \"HPE Alletra\", \"Alletra 5000\", \"Alletra 6000\", \"Alletra 9000\", \"Alletra MP\", \"B10000\", \"X10000\", \"InfoSight\", \"HPE GreenLake storage\", \"Peer Persistence\", \"HPE CSI\", \"Nimble\", \"Primera\", \"3PAR migration\", \"dHCI\", \"StoreOnce\", \"DSCC\"."
license: MIT
---

# HPE Alletra

This skill covers the HPE Alletra enterprise storage portfolio spanning five product lines, including:

- Alletra 5000: Nimble-lineage hybrid flash with CASL, Triple+ Parity RAID, dHCI
- Alletra 6000: Nimble-lineage all-NVMe with CASL, PCIe Gen4, scale-out grouping
- Alletra 9000: Primera-lineage all-NVMe mission-critical with multi-node clustering, ASIC acceleration, Active Peer Persistence
- Alletra Storage MP B10000: DASE disaggregated block+file, NVMe/TCP, cloud-native management, 100% data availability guarantee
- Alletra Storage MP X10000: DASE disaggregated object with NFSv4.1, S3/RDMA, Data Intelligence Nodes, DPA backup
- InfoSight AIOps: predictive analytics, cross-stack correlation, anomaly detection
- HPE GreenLake: pay-per-use consumption model, DSCC management console
- Replication: synchronous Peer Persistence (9000, B10000), async volume collections
- StoreOnce backup integration: Catalyst dedup, Cloud Bank Storage
- HPE CSI Driver for Kubernetes: all models, Helm/Operator, StorageClass design

For cross-platform storage questions, see the `overview` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for InfoSight analytics, array CLI commands, performance diagnostics, connectivity issues, support guidance
   - **Architecture / design** -- Load `references/architecture.md` for model-by-model architecture, DASE, dHCI, NVMe, RAID, Peer Persistence, CSI, StoreOnce, InfoSight
   - **Best practices** -- Load `references/best-practices.md` for volume design, performance policies, replication, snapshots, InfoSight habits, host tuning, Kubernetes

2. **Identify the model** -- Capabilities differ significantly across models:
   - 5000/6000: CASL architecture, iSCSI/FC, InfoSight portal, Volume Collections
   - 9000: Primera CLI (`showsys`, `shownode`), Peer Persistence, Application Sets, SAP HANA certified
   - MP B10000: ArcusOS (10.6.0 as of 2026-12), DSCC cloud management, NVMe/TCP, NFS (10.5+), APP for Kubernetes; sold as CapEx or GreenLake
   - MP X10000: S3 object, NFSv4.1, RDMA, DPA nodes, Data Intelligence Nodes

3. **Consider heritage** -- Nimble -> 5000/6000; Primera -> 9000; New DASE -> MP B10000/X10000; 3PAR -> migrate to MP B10000. HPE has issued end-of-life notices for Alletra 5000 and 9000: check the current notice before proposing 5000/6000/9000 for new designs.

## Product Family

| Model | Architecture | Target | Key Differentiator |
|---|---|---|---|
| 5000 | CASL, dual-controller, hybrid | General purpose, dHCI | Triple+ Parity, 99.9999% availability |
| 6000 | CASL, dual-controller, all-NVMe | Mixed business-critical | 3x Nimble performance, scale-out grouping |
| 9000 | Multi-node clustered, all-NVMe, ASIC | Mission-critical, SAP HANA | Sub-250us latency, Active Peer Persistence |
| MP B10000 | DASE, disaggregated scale-out, NVMe | Cloud-native, Kubernetes | NVMe/TCP, 100% data availability, independent scale |
| MP X10000 | DASE, disaggregated object, NVMe | AI/ML, backup, unstructured | S3/RDMA, NFSv4.1, StoreOnce DPA, Data Intelligence |

## Strategic Direction

The Alletra Storage MP (B10000, X10000) is HPE's strategic future. DASE architecture independently scales compute and capacity. HPE is shifting its storage portfolio to its own IP; HPE Solutions with WEKA are retired.

## Purchase and Consumption

B10000: CapEx hardware plus per-TB Software and Support SaaS subscription (3-5 years), or GreenLake Storage-as-a-Service (pay per use). X10000: cloud-managed with per-TB software subscriptions (1-7 years); a disconnected option exists. Both are managed through GreenLake / DSCC.

## Critical Numbers

| Metric | Value | Platform |
|---|---|---|
| Max IOPS | 2.1M | 9000 (4-node 9080) |
| Max throughput | 55 GB/s | 9000 (4-node 9080) |
| Latency target | <250us (75th percentile) | 9000 |
| Availability | 99.9999% | 5000, 6000 |
| Data availability guarantee | 100% | MP B10000 |
| K8s hostname limit | 27 characters | CSI Driver |
| K8s VolumeAttachments/node | 250 default `maxVolumesPerNode`; keep under 1000 and 4000 paths | CSI Driver |

## Official Vendor Sources
Cite and fetch only these domains for HPE Alletra; anything else needs owner vetting.
- Vendor: Hewlett Packard Enterprise (HPE)
- Domains: `support.hpe.com`, `www.hpe.com`, `github.com/hpe-storage`
- Key pages: https://www.hpe.com/services/hpe/pdf/a00146015enw, https://support.hpe.com/hpesc/public/docDisplay?docId=sd00003463en_us&page=dom_encrypt_dscc.html&docLocale=en_US
- Also: https://github.com/hpe-storage/scod (CSI compatibility matrix), https://www.hpe.com/il/en/collaterals/collateral.a50006985enw.html (B10000 QuickSpecs), https://www.hpe.com/us/en/collaterals/collateral.a50009215enw.html (X10000 QuickSpecs)
- Inherited runtime: Go (`go.dev`) for the CSI driver.

## Post-Quantum Cryptography (PQC)

As of 2026-12, no HPE Alletra PQC support or roadmap was confirmed in this review. Data at rest is AES-256 (SED or software) and already quantum-resistant. The exposure is Remote Copy/replication, KMIP, GreenLake/InfoSight connectivity, management TLS/SSH, and X10000 S3.

- Always encrypt inter-site replication, natively or with PQ-capable IPsec/MACsec.
- Always test management and S3 endpoints with `openssl s_client -groups X25519MLKEM768`. For B10000, the GreenLake control plane's PQ status depends on HPE, so raise it in contract reviews.
- Run the CSI driver and automation on PQ-capable runtimes (Go 1.24+, OpenSSL 3.5+).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, verification steps, and interim hardening.

## Reference Files

- `references/architecture.md` -- Model architectures, DASE, dHCI, RAID, Peer Persistence, CSI driver, StoreOnce, InfoSight, cloud-native management
- `references/best-practices.md` -- Volume design, performance policies, replication, snapshot management, InfoSight habits, host tuning, Kubernetes StorageClass, DR testing
- `references/diagnostics.md` -- InfoSight predictive analytics, array CLI commands (9000/6000/B10000), performance diagnostics, connectivity troubleshooting, support workflow, firmware management
- `references/encryption.md` -- Storage (at-rest, key management) and transport encryption baseline, PQ status, actions, vendor sources
- `references/pqc-security.md` -- Post-quantum exposure inventory, vendor/inherited PQC status, configuration, verification, interim hardening
