# GCP Compute Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. Compute Engine (IaaS VMs)

### Machine Type Families

| Family | Series | Use Case |
|--------|--------|----------|
| General purpose | N4, N4A (Axion Arm), N4D (AMD Turin), C4 (Intel), C4A (Axion Arm), C4D (AMD Turin), C3, C3D | Current-generation production workloads |
| General purpose (earlier / cost-optimized) | E2, N2, N2D, N1, T2A, T2D | Dev/test, existing fleets, scale-out |
| Compute optimized | H4D, H3, C2D, C2 | HPC, CPU-bound batch |
| Memory optimized | M4, M4N, M3, M2, M1, X4 | SAP HANA, large in-memory databases |
| Accelerator optimized | A4X, A4, A3, A2, G4, G2 | Training and inference (G4: RTX PRO 6000, G2: L4) |
| Storage optimized | Z3 | Local-SSD-heavy databases and analytics |

N4 runs on Intel Emerald Rapids; C4 is the newer Intel series. Newer series often support only Hyperdisk, so pass `--boot-disk-type=hyperdisk-balanced` and check the series page.

### Custom Machine Types

Specify vCPU and memory instead of a predefined size (`--custom-cpu`, `--custom-memory`, `--custom-vm-type`, default `n1`).
- Extended memory (`--custom-extensions`) for memory-intensive workloads.
- Not every series supports custom sizes, and vCPU/memory ratios differ; check the machine-type docs.

### Pricing Reference (on-demand, per hour)

> Prices as of 2026-12-26: https://cloud.google.com/products/compute/pricing/general-purpose, https://cloud.google.com/products/compute/pricing/accelerator-optimized

- e2-medium (2 vCPU, 4 GB): $0.0335
- n2-standard-8 (8 vCPU, 32 GB): $0.3885
- c3-standard-8 (8 vCPU, 32 GB): $0.4032
- a2-highgpu-1g (12 vCPU, 85 GB, 1xA100): $3.6734

### Sustained Use Discounts (SUDs)

Automatic discount, no commitment needed:
- Starts once a resource runs more than 25% of the month and grows in steps.
- N1 steps: 20%, 40%, 60% off each further quarter of the month, for about 30% off a full month. Other series have a lower maximum.
- Applies to N1, N2, N2D, C2, M1, M2, sole-tenant nodes, and N1-attached GPUs. Not E2, N4, C3, C4, Tau, or accelerator-optimized series.
- SUDs + CUDs do not stack. CUDs replace SUDs for committed resources.

### Committed Use Discounts (CUDs)

- **Resource-based CUDs (1 or 3 years):** commit vCPU, memory, GPU, Local SSD, sole-tenant, or license quantities per project and region. Up to 55% off; up to 70% for memory-optimized series. Enable CUD sharing to spread across projects.
- **Compute flexible CUDs (spend-based, 1 or 3 years):** commit hourly spend at billing-account level; see `references/cost.md` for rates and coverage.

### Spot VMs

60-91% discount on spare capacity. No max lifetime (unlike legacy preemptible VMs, which Spot replaces).
- Short, best-effort shutdown period on preemption (about 30 seconds); `--preemption-notice-duration` can add up to 120 s of notice.
- No SLA, no live migration.
- Best for: batch, CI/CD, data processing, fault-tolerant workloads.

### Live Migration

Compute Engine migrates running VMs during most host maintenance, by default, with no reboot. Some VM types cannot live migrate (for example Spot VMs); set the maintenance policy and handle termination for those.

### Sole-Tenant Nodes

Dedicated physical servers for compliance, BYOL (Windows/Oracle), isolation. Per-node pricing with ability to overcommit.

### Rightsizing Recommender

Analyzes last 8 days of utilization. Recommendations: resize, change type, stop idle instances. Cost impact estimates included.

---

## 2. Cloud Run (Serverless Containers)

### What Makes Cloud Run Unique

Full OCI containers on fully managed serverless. No cluster, no node pools, no K8s YAML. Deploy a container or source, get an HTTPS endpoint.

### Execution Models

- **Services:** Long-running, request-driven. HTTP/1.1, HTTP/2, gRPC, WebSockets.
- **Jobs:** Batch/task execution, run to completion. Array jobs for parallel processing.
- **Worker pools:** Always-on, non-request workloads such as queue or Kafka consumers.

### Limits

- Up to 8 vCPU and 32 GiB per instance.
- Service request timeout up to 60 minutes; job task timeout up to 7 days (12 hours with GPUs).
- GPUs: NVIDIA L4 (min 4 CPU, 16 GiB) and RTX PRO 6000 Blackwell (min 20 CPU, 80 GiB; half-GPU option in Preview).

### Concurrency Model (Major Differentiator)

Single instance handles up to **1000 concurrent requests** (configurable 1-1000).
- vs standard AWS Lambda functions: one request per execution environment.
- Amortizes cold start cost across many requests. Dramatically lower cost for high throughput.
- Set concurrency=1 only when code is not thread-safe.

### Billing Modes and Pricing (Tier 1, us-central1; billed in 100 ms increments)

> Prices as of 2026-12-26: https://cloud.google.com/run/pricing

| Mode | vCPU-second | GiB-second | Requests | Free per month |
|------|-------------|------------|----------|----------------|
| Request-based services | $0.000024 | $0.0000025 | $0.40/M | 180K vCPU-s, 360K GiB-s, 2M requests |
| Instance-based services, jobs | $0.000018 | $0.000002 | none | 240K vCPU-s, 450K GiB-s |
| Worker pools | $0.000011244 | $0.000001235 | none | 384,204 vCPU-s, 728,744 GiB-s |

- **Request-based (default):** CPU allocated only while processing requests. Best for intermittent traffic. Idle min instances bill at $0.0000025 per vCPU-second and per GiB-second.
- **Instance-based:** CPU allocated for the instance lifetime (1-minute minimum). Required for background work; lower per-second rate, so it wins for steady traffic.

### Scaling

- **Min instances:** Keep N warm (eliminates cold starts, costs for idle).
- **Max instances:** Hard cap (cost protection).
- **Startup CPU boost:** Extra CPU during startup for heavy frameworks.
- Typical cold start: 200ms-2s.

### When to Choose Cloud Run

- vs Cloud Run functions: choose a container when you need your own image or runtime; choose a function for small event handlers deployed from source.
- vs GKE: zero ops, stateless workloads (including GPU inference). GKE for stateful workloads, complex networking, multi-GPU training.
- vs App Engine: Cloud Run is the modern replacement.

---

## 3. Cloud Run functions (FaaS, formerly Cloud Functions)

Deploy functions as Cloud Run services (`gcloud run deploy --function=ENTRY_POINT --source=. --base-image=RUNTIME`). `gcloud functions deploy --gen2` still works.

### 1st Gen vs Current

| Capability | 1st Gen | Cloud Run functions |
|------------|---------|---------------------|
| Timeout | 9 min | 60 min (HTTP) |
| Instance size | 8 GB / 2 vCPU | 32 GB / 8 vCPU |
| Concurrency | 1 request/instance | Up to 1000/instance |
| Traffic splitting | No | Yes |
| Triggers | HTTP, Pub/Sub, GCS, Firestore | All of 1st gen + Eventarc (120+ types) |

**Do not start new work on 1st gen.**

Pricing: functions deployed on Cloud Run bill at Cloud Run rates. Functions free tier: 2M invocations, 400K GB-seconds, 200K GHz-seconds per month.

---

## 4. Google Kubernetes Engine (GKE)

### Autopilot vs Standard

| Aspect | Autopilot | Standard |
|--------|-----------|----------|
| Node management | Google-managed | Self-managed |
| Pricing | Per-pod resource requests | Per-node (whole VMs) |
| Scaling | Automatic | Manual + autoscaler |
| Security | Hardened, no SSH | Full node access |
| GPU/TPU | Yes | Yes (full control) |
| DaemonSets | Unprivileged only (plus allowlisted partners) | Full support |
| Cost on tightly packed nodes | Often higher | Often lower |

### Autopilot Pricing

> Prices as of 2026-12-26: https://cloud.google.com/kubernetes-engine/pricing

- vCPU: $0.0445/hr (regular), $0.0133/hr (Spot)
- Memory: $0.0049225/GiB-hr (regular), $0.0014767/GiB-hr (Spot)
- Cluster management fee: $0.10/hr, the same as Standard. Some hardware-specific compute classes bill by node instead.

### Standard Pricing

> Prices as of 2026-12-26: https://cloud.google.com/kubernetes-engine/pricing

- Cluster management: $0.10/hr per cluster (about $73/mo); $74.40 monthly free-tier credit per billing account for zonal and Autopilot clusters. Extended-support versions add $0.50/hr.
- Nodes: standard Compute Engine pricing.

### Cost Optimization

1. **Spot pods in Autopilot:** 60-91% savings for fault-tolerant workloads.
2. **CUDs apply:** Compute Engine CUDs to Standard nodes; flexible CUDs (28% / 46%) also cover Autopilot.
3. **GKE cost allocation:** Track costs per namespace, label, team.
4. **Cluster autoscaler + VPA:** Right-size pods and nodes.
5. **Node auto-provisioning:** Optimal VM sizes for pending pods.
6. **Multi-tenant clusters:** Share instead of one-cluster-per-team (each cluster removed saves its management fee, see Standard Pricing).

### GKE Networking

- **Dataplane V2** (eBPF/Cilium): default on new Autopilot clusters; chosen at cluster creation.
- Gateway API support (native, multi-cluster).
- Multi-cluster Services (MCS) for cross-cluster discovery.
- GKE Ingress integrated with Cloud Load Balancing.

### Fleet features (formerly Anthos / GKE Enterprise)

Multi-cluster across GCP, on-prem, other clouds: Config Sync (GitOps), Cloud Service Mesh. GKE is a single offering with no Enterprise tier. Policy Controller is deprecated (end of support 2027-12-31); plan its replacement.

---

## 5. App Engine

- **Standard:** Auto-scales to zero, limited runtimes, sandbox, free daily quotas. Good for simple zero-ops apps.
- **Flexible:** Custom Docker containers on VMs, does NOT scale to zero (min 1 instance).
- **Guidance:** Standard still valid for simple HTTP apps with free tier. For everything else, prefer Cloud Run.
