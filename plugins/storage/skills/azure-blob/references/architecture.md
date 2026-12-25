# Azure Blob Storage Architecture

## Storage Account Types

| Type | Performance | Services | Redundancy | Best For |
|---|---|---|---|---|
| Standard GPv2 | HDD | Blob, Files, Queue, Table | All | Most scenarios (recommended default) |
| Premium block blobs | SSD | Block + append blobs | LRS, ZRS | High transactions, low latency |
| Premium page blobs | SSD | Page blobs only | LRS, ZRS | VM disks |

Account targets (GPv2 standard): no architectural limit on capacity, request rate, ingress or egress (contact Microsoft above 100 PiB, 1 Tbps or 1M transactions/s); 200 private endpoints; 250 accounts per region per subscription by default, up to 1,000 by quota request. Request targets apply per partitioned prefix (up to 3,500 writes/s) and per blob (up to 5,500 reads/s).

## Blob Types

**Block blobs:** General-purpose objects, up to ~190.7 TiB, all access tiers, lifecycle management, ADLS Gen2, object replication.

**Append blobs:** Sequential append only, up to ~195 GiB. Ideal for logs, telemetry. Cannot archive.

**Page blobs:** Random-access 512-byte pages, up to 8 TiB. VM disks. No tiers, no lifecycle.

## Access Tiers

| Tier | Availability | Min Retention | Retrieval | Redundancy |
|---|---|---|---|---|
| Hot | 99.9% (99.99% RA-GRS) | None | ms | All |
| Cool | 99% | 30 days | ms | All |
| Cold | 99% | 90 days | ms | All |
| Archive | 99% | 180 days | Up to 15h | LRS, GRS, RA-GRS only |

Smart tier (GA; default-access-tier setting, zone-redundant GPv2 only) auto-moves block blobs between Hot/Cool/Cold on access patterns. Turbo tier (preview) adds SSD performance. Archive rehydration: Standard (up to 15h), High priority (may complete under 1h for < 10 GB; max 10 GiB per account per hour).

## Redundancy Options

LRS (3 copies, 1 datacenter), ZRS (3 copies, 3 AZs), GRS (6 copies, 2 regions), RA-GRS (+ secondary reads), GZRS (3 zones + paired), RA-GZRS (maximum resiliency).

## ADLS Gen2 (Hierarchical Namespace)

Enables true directory tree. Atomic O(1) directory rename/move/delete. POSIX ACLs at file/directory level. DFS endpoint: `https://<account>.dfs.core.windows.net`. Required for NFS 3.0 and SFTP.

HNS restrictions: cannot disable after enabling; no object replication, blob versioning, change feed, point-in-time restore or version-level WORM (yet).

## NFS 3.0 Support

Mount containers as NFS filesystem on Linux. Requires HNS. Reachable only from authorized VNets or private endpoints (public IP rules not supported). Optimized for high-throughput sequential I/O.

## SFTP Support

SSH File Transfer Protocol for legacy SFTP clients. Requires HNS. Authenticate with Microsoft Entra ID, or local users with password (Azure-generated) or SSH key. A local user can have a home directory.

## Lifecycle Management

Up to 100 rules per account. Filters: prefix (10/rule), blob index tags (10/rule). Conditions: Creation Time, Last Modified, Last Accessed. Actions: transition tier, delete. Takes up to 24 hours to take effect.

Supported: block blob transitions (Hot->Cool->Cold->Archive) and deletion. Append blobs: delete only. Smart tier blobs: delete only. Page blobs: not supported. Cannot rehydrate archived blobs via lifecycle.

## Object Replication

Async copy of block blobs from source to 1-2 destination accounts (GPv2 or premium block blob, no HNS). Requires versioning (both) and change feed (source). Up to 1,000 rules per policy. Priority replication: SLA for 99% within 15 minutes (same continent, supported workloads); one policy per source account; per-GB fee.

Destination container read-only during active replication. Tier changes do not propagate. Archive blobs block replication. Cross-tenant disabled by default (post-Dec 2023).

## Immutability (WORM)

**Time-based retention:** Immutable for specified interval. Locked policies cannot be deleted or shortened; compliant with SEC 17a-4(f), CFTC, FINRA.

**Legal hold:** Indefinite immutability via alphanumeric tag strings. Cleared explicitly.

**Scope:** Container-level (simpler, no versioning needed) or version-level (finer granularity, requires versioning).

## Private Endpoints

NIC in VNet subnet with private IP. Separate endpoint per sub-resource (blob, dfs, file, queue, table, web). Up to 200 per account. DNS resolution via Private DNS Zones. Public access can be disabled entirely.

## Scalability Targets (Block Blobs)

Max blob: ~190.7 TiB. Max block: 4,000 MiB. Max blocks/blob: 50,000. Single-write (Put Blob): 5,000 MiB. Exceeding limits returns 503/500 -- use exponential backoff.
