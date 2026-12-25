# HPE Alletra Architecture

## Alletra 5000 (Nimble-Lineage, Hybrid Flash)

CASL (Cache Accelerated Sequential Layout) architecture. Dual-controller, active-passive. NVMe cache + HDD/SSD capacity. Triple+ Parity RAID (3 simultaneous drive failures). 99.9999% availability. Scale-out grouping. Up to 6 ES3 shelves (210 TB raw). iSCSI and FC. dHCI support with ProLiant servers (independent compute/storage scale, vCenter managed).

## Alletra 6000 (Nimble-Lineage, All-NVMe)

CASL for NVMe. Dual-controller active-active. PCIe Gen4. Triple+ Parity RAID. Scale-out grouping (up to 4 arrays). iSCSI and FC. 6010: 92 TiB raw. 6080: 4,416 TiB raw / 16,400 TiB effective. 3x Nimble predecessor performance. Inline dedup + compression. Configurable per-volume IOPS/bandwidth limits. Folder-based multi-tenancy.

## Alletra 9000 (Primera-Lineage, Mission-Critical)

Multi-node clustered (2 or 4 nodes, 4U chassis). All-NVMe shared-everything. Dedicated ASICs per controller (zero-detect, SHA-256, XOR, cluster comms, data movement). PCIe Gen3. Active-active across all nodes. 9060 and 9080 models. Max 144 NVMe SSDs. 4-node 9080: 2.1M IOPS, 55 GB/s, sub-250us latency. Up to 96 SAP HANA nodes.

**Active Peer Persistence**: synchronous zero RPO/RTO replication. LUNs share WWN from both sites (transparent to hosts). Metropolitan distances. Rolling non-disruptive firmware updates. Protocols: FC and iSCSI.

## Alletra Storage MP B10000 (DASE, Block + File)

Entirely new DASE (Disaggregated Shared-Everything) architecture. All-active controllers. Switchless B10100 (B10120/10130/10140: 2 nodes; B10140 4N: 4 nodes) keeps drives in the controller chassis; switched B10200 (B10230/10240) has 2-6 nodes and up to 16 JBOFs (about 5.9 PB raw). 24 NVMe SSDs per 2U shelf. Compute and capacity scale independently. 100% data availability guarantee. OS: ArcusOS (10.6.0 as of 2026-12).

Protocols: FC, NVMe/FC, iSCSI (IPv4/IPv6), NVMe/TCP (no IPv6), NFS file service (ArcusOS 10.5.0+, CSI Driver 3.0.0+). Active Peer Persistence: zero RPO, campus distance, third-site Quorum Witness. Classic Peer Persistence: data-path resilience without auto-failover. Managed via HPE GreenLake / DSCC. Bought as CapEx plus software subscription or as GreenLake STaaS.

## Alletra Storage MP X10000 (DASE, Object)

DASE, containerized, Kubernetes-orchestrated. 2U chassis with 2 controller nodes or 24 SSDs; 3-16 controller nodes, up to 16 JBOFs (about 23.5 PB raw). S3 and native-namespace NFSv4.1; S3 and file over RDMA (100 Gbps+, lossless Ethernet). Data Protection Accelerator (DPA) nodes: StoreOnce Gen5-based Catalyst target. Data Intelligence Nodes: Gen11 (2x NVIDIA L40S) or Gen12 (RTX PRO 6000) for metadata extraction, embeddings, AI pipelines; do not mix generations.

## InfoSight AI-Driven Operations

Cloud-hosted AIOps across entire Alletra portfolio. 100,000+ systems monitored globally. Predicts drive failures, controller issues, capacity exhaustion. Cross-stack correlation (storage, hypervisor, network). Automated issue resolution and support case creation. B10000: high-frequency telemetry for enhanced ML anomaly detection.

**Wellness Dashboard** (GreenLake): signature-based automation, prescriptive remediation, centralized in DSCC.

## Cloud-Native Management Stack

| Layer | Component |
|---|---|
| Platform | HPE GreenLake (as-a-service) |
| Console | Data Services Cloud Console (DSCC) |
| AIOps | HPE InfoSight |
| Local | InfoSight Portal (5000/6000/9000) |
| K8s | HPE CSI Driver (Helm/Operator) |
| Legacy | Per-array web UI (5000/6000/9000) |

## StoreOnce Backup Integration

Direct snapshot-to-StoreOnce (B10000). X10000 + DPA Nodes: StoreOnce Catalyst embedded. Veeam + StoreOnce Catalyst validated. Models: 3720, 3760, 5720, 7700. Cloud Bank Storage tiers to AWS/Azure/GCP.

## HPE CSI Driver for Kubernetes

All Alletra models. Helm or Operator installation. Driver 3.4.0 (as of 2026-12): Kubernetes 1.34-1.37. Tested platforms: B10000 10.5.55-10.6.0, X10000 2.1.0.0, Alletra 9000 9.6.30, 5000/6000 6.1.3.400, Primera 4.6.30. X10000 buckets use the separate HPE COSI driver; NFS on X10000 needs OS 2.0.0.0+. Check the SCOD compatibility table for OpenShift and newer releases.

| Protocol | 5000/6000 | 9000 | MP B10000 |
|---|---|---|---|
| iSCSI | Yes | Yes | Yes |
| FC | Yes | Yes | Yes |
| NVMe/TCP | No | No | Yes |
| NFS | No | No | Yes |
| Peer Persistence | No | CPP | APP + CPP |

Replication in K8s: APP (B10000) = zero RPO/RTO for containers with Pod Monitor labels. CPP (9000) = data-path resilience only. LDAP-backed authentication from v2.5.2+.
