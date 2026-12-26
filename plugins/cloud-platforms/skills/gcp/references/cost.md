# GCP Cost Optimization Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. GCP's Unique Cost Advantages

### Sustained Use Discounts (SUDs)

Automatic discount of up to 30% for eligible resources running most of the month. No commitment or upfront payment.

- Usage tracked per vCPU-hour and memory-GB-hour per region.
- Starts above 25% monthly usage and grows in steps; the maximum depends on series.
- Applies to: N1, N2, N2D, C2, M1, M2, sole-tenant nodes, N1-attached GPUs.
- NOT: E2, N4, C3, C4, Tau, accelerator-optimized series.
- SUDs + CUDs do not stack. CUDs replace SUDs.

### Custom Machine Types

Specify vCPU and memory (with optional extended memory) on supported series instead of rounding up to a predefined size.

### Per-Second Billing

Compute bills per second (1-minute minimum for VMs).

### Free Tier

> Values use list prices as of 2026-12-26: https://cloud.google.com/products/compute/pricing/general-purpose, https://cloud.google.com/bigquery/pricing, https://cloud.google.com/storage/pricing, https://cloud.google.com/pubsub/pricing, https://cloud.google.com/kubernetes-engine/pricing

| Service | Free Amount | Monthly Value |
|---------|-------------|---------------|
| e2-micro VM | 1 per month (US regions) | ~$6.10 |
| Cloud Run functions | 2M invocations | Significant |
| BigQuery | 1 TiB queries + 10 GiB storage | ~$6.45 |
| Cloud Storage | 5 GB Standard (us-west1, us-central1, us-east1) | ~$0.10 |
| Firestore | 50K reads, 20K writes/day | Significant |
| Cloud Run | 2M requests | Significant |
| Cloud Build | 2,500 build-min/month (e2-standard-2, default pool) | Significant |
| Pub/Sub | 10 GiB | ~$0.40 |
| Secret Manager | 6 active versions, 10K accesses | Small |
| GKE | Cluster fee for one zonal or Autopilot cluster | $74.40 |
| Cloud Logging | 50 GiB per project | Significant |

### CUD Flexibility

Resource-based CUDs commit to resource quantities in one project and region (shareable across the billing account). Compute flexible CUDs commit to hourly spend and follow usage across projects, regions, series, GKE, and Cloud Run.

### Billing Export to BigQuery

Export detailed billing to BigQuery and analyze with SQL. Build custom dashboards, anomaly detection, allocation reports. Far more powerful than console-only tools.

---

## 2. Committed Use Discounts (CUDs)

**Resource-based:** up to 55% off (up to 70% for memory-optimized series). Covers vCPU, memory, GPUs, Local SSD, sole-tenant nodes, OS licenses.

**Compute flexible (spend-based):**

| Spend covered | 1-year | 3-year |
|---------------|--------|--------|
| C2, C2D, C3, C3D, C4, C4A, C4D, E2, N1, N2, N2D, N4, N4D, N4A, Z3 vCPU and memory | 28% | 46% |
| GKE | 28% | 46% |
| Cloud Run instance-based services, jobs, worker pools | 28% | 46% |
| Cloud Run request-based services and Cloud Run functions | 17% | 17% |
| C4N, M4N | 28% | 54% |
| H3, H4D | 17% | 38% |
| G2 (incl. L4) / G4 (incl. RTX PRO 6000) | 21% / 16% | 43% / 42% |
| M1-M4 | none | 63% |

- Flexible CUDs do not cover networking, or GPUs other than those in G2 and G4.
- Other services have their own CUDs (BigQuery, Spanner, Bigtable, AlloyDB, Cloud SQL).
- CUDs replace SUDs on committed usage. Start with 1-year, move to 3-year once confident.

---

## 3. Cost Analysis and Allocation

### Labels

Key-value pairs on resources (e.g., `team:data-platform`, `env:production`):
- Appear in billing export. Essential for cost allocation.
- Up to 64 labels per resource. Automate with Organization Policies or Terraform.

### Billing Export

- Standard usage cost -> BigQuery (per-resource detail).
- Detailed usage cost (resource-level pricing data).
- Pricing export (SKU-level data).
- Query: cost by label, service, trends, anomaly detection.

### Recommender (Active Assist)

- Idle resource detection: VMs, IPs, disks, Cloud SQL with low usage.
- Rightsizing: VM type recommendations based on utilization.
- CUD recommendations.
- Unattended project detection.
- IAM: remove unused permissions.
- All include estimated savings.

---

## 4. Strategic Cost Playbook

### Compute

1. Verify SUDs are applying (check billing reports).
2. Right-size with Recommender (check weekly).
3. Use custom machine types to eliminate waste.
4. Convert predictable workloads to CUDs (1yr first, then 3yr).
5. Spot VMs for fault-tolerant work.
6. Cloud Run / Cloud Run functions for intermittent workloads (scale to zero).
7. Schedule non-production VMs to stop outside business hours.

### Storage

1. Enable Autoclass on Cloud Storage (automatic tier optimization).
2. Set lifecycle policies: delete old objects, abort incomplete multipart.
3. Use Nearline/Coldline/Archive for infrequent data.
4. Delete orphaned disks and unused snapshots.
5. Regional storage when multi-region not required.

### Data/Analytics

1. Partition and cluster BigQuery tables (biggest lever).
2. Set `maximum_bytes_billed` on all queries.
3. Use BigQuery editions with autoscaling for heavy users.
4. Batch-load into BigQuery (free); when streaming, use the Storage Write API.
5. Monitor INFORMATION_SCHEMA for expensive queries.
6. Use materialized views for common aggregations.

### Networking

1. Evaluate Standard Tier for latency-tolerant workloads.
2. Cloud Interconnect for high-volume transfers (much lower egress than Premium Tier internet).
3. Same-zone traffic when possible (free).
4. Cloud CDN for static content.

### GKE

1. Autopilot for most workloads (pay per pod, not node waste).
2. Spot pods for fault-tolerant workloads (60-91% savings).
3. Standard: right-size nodes, cluster autoscaler, VPA.
4. GKE cost allocation per namespace/team.
5. Consolidate into fewer clusters (each cluster removed saves its management fee, Autopilot included).

---

## 5. Cost Comparison vs AWS/Azure

### Where GCP Is Typically Cheaper

- **BigQuery** vs Redshift/Synapse: serverless model wins for variable analytics.
- **GKE Autopilot** vs EKS/AKS: per-pod billing avoids overprovisioning.
- **Cloud Run** vs always-on container services: scale-to-zero and request-based billing.
- **SUDs:** up to 30% automatic discount on eligible series.
- **Custom machine types:** Avoid paying for unused resources.
- **Sustained workloads without commitment:** SUDs = built-in advantage.

### Where GCP Is Typically More Expensive

- **Network egress:** Premium Tier $0.08-0.23/GiB; compare with AWS and Azure list prices for the same path. As of 2026-12-26: https://cloud.google.com/vpc/network-pricing
- **GKE cluster fee:** $0.10/hr in both modes (AKS has a free control-plane tier). As of 2026-12-26: https://cloud.google.com/kubernetes-engine/pricing
- **Spanner:** higher entry cost than a single-instance relational service.
- **Object storage cold retrieval:** Fees can add up.

### Roughly Equivalent

- Compute Engine vs EC2 vs Azure VMs (on-demand): similar; compare the specific series and region.
- Cloud Storage vs S3 vs Blob: similar Standard pricing.
- Cloud Run functions vs Lambda vs Azure Functions: similar models.
- Cloud SQL vs RDS vs Azure SQL: similar; compare the specific configuration.

---

## 6. Budget and Alerts

A budget alone does not stop resources. **Spend caps** (Preview) block further usage of one service in one project at a monthly limit until lifted; they cover the Gemini API, Agent Platform, Cloud Run, and Cloud Run functions (https://cloud.google.com/blog/topics/cost-management/new-early-anomalies-and-spend-caps-on-google-cloud-budgets). Set alerts:
- Thresholds at 50%, 90%, 100%+ of budget.
- Notifications via email or Pub/Sub.
- Quotas: API rate limits and resource caps (request increases as needed).
- Budgets are per billing account, per project, or per label filter.
