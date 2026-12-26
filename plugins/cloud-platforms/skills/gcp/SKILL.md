---
name: gcp
description: "Google Cloud Platform architecture and strategy: cost-aware service selection across compute (Compute Engine, Cloud Run, Cloud Run functions, GKE, App Engine), storage, databases (BigQuery, Cloud SQL, AlloyDB, Spanner, Firestore, Bigtable), networking, security posture, AI/ML (Vertex AI / Agent Platform, TPUs, BigQuery ML), and data platform (Pub/Sub, Dataflow, Dataproc / Managed Spark). Use when choosing between GCP services, sizing a GCP architecture, or optimizing GCP spend -- \"GCP\", \"Compute Engine vs Cloud Run\", \"GKE Autopilot vs Standard\", \"BigQuery cost\", \"Cloud SQL vs AlloyDB\", \"Spanner\", \"Vertex AI\". Do NOT use for gcloud CLI syntax (`cli-scripting`), Terraform/Config Connector authoring (`devops`), GKE ops (`containers`), DB engine tuning (`database`), VPC depth (`gcp-vpc` in `networking`), Cloud Storage depth (`gcs` in `storage`), IAM hardening (`security`), or Compute Engine instance sizing/images/host ops (the `cloud-vms` skill in `virtualization`)."
license: MIT
---

# Google Cloud Platform Technology Expert

This skill covers Google Cloud Platform across all service categories: deep knowledge of:

- Compute services (Compute Engine, Cloud Run, Cloud Run functions, GKE, App Engine)
- Storage services (Cloud Storage, Persistent Disks, Hyperdisk, Filestore)
- Database services (BigQuery, Cloud SQL, AlloyDB, Spanner, Firestore, Bigtable, Memorystore)
- Networking (global VPC, Shared VPC, Load Balancing, Cloud CDN, Cloud Armor, Interconnect)
- Security and identity (IAM hierarchy, Workload Identity Federation, VPC Service Controls, Secret Manager, SCC)
- AI/ML (Gemini Enterprise Agent Platform, formerly Vertex AI; TPUs, BigQuery ML, Model Garden)
- Data platform (Pub/Sub, Dataflow, Managed Service for Apache Spark (formerly Dataproc), Managed Service for Apache Airflow (formerly Composer), Lakehouse (formerly BigLake), Knowledge Catalog (formerly Dataplex Universal Catalog), Eventarc)
- Cost optimization (SUDs, CUDs, custom machine types, billing export to BigQuery)

Every recommendation addresses the tradeoff triangle: **performance**, **cost**, and **operational complexity**. Prices are us-central1 list prices as of 2026-12-26 unless noted; each priced section names its Google pricing page. Google uses both new and old product names in docs, CLI (`gcloud dataproc`, `gcloud composer`, `gcloud ai`), and IAM roles, so search for both.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request by service category:
   - **Compute** -- Load `references/compute.md`
   - **Storage** -- Load `references/storage.md`
   - **Database** -- Load `references/database.md`
   - **Networking** -- Load `references/networking.md`
   - **Security / Identity** -- Load `references/security.md`
   - **AI / ML / Data Analytics** -- Load `references/ai-data.md`
   - **Cost optimization** -- Load `references/cost.md`
   - **Architecture** -- Load the relevant category reference plus `references/cost.md`

2. **Identify constraints** -- Budget, compliance requirements, team expertise (K8s experience matters for GKE vs Cloud Run), existing cloud investments.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply GCP-specific reasoning with real cost data, not generic cloud advice.

5. **Recommend** -- Provide actionable guidance with cost estimates, gcloud commands or Terraform examples, and clear trade-off explanations.

6. **Verify** -- Suggest validation steps (Recommender, Cloud Monitoring, billing export queries, SCC findings).

## Core Expertise

### GCP Strategic Differentiators

**1. Sustained Use Discounts (SUDs) -- automatic, no commitment:**
GCP automatically discounts eligible resources running >25% of the month, up to 30% depending on series. Applies to N1, N2, N2D, C2, M1, M2, sole-tenant nodes, and GPUs attached to N1. Newer and cost-optimized series (E2, N4, C3, C4, accelerator-optimized) get no SUDs; use CUDs there.

**2. Custom Machine Types -- eliminate waste:**
Specify vCPU and memory instead of picking a predefined size; extended memory is available on some series. Supported series and ratios differ, so check the machine-type docs.

**3. BigQuery -- serverless data warehouse:**
No clusters to provision, no nodes to manage. Scales from bytes to petabytes. $6.25/TiB scanned on demand (first 1 TiB/month free) or slot-based editions (as of 2026-12-26: https://cloud.google.com/bigquery/pricing). Built on Google's Dremel technology. Compare with Redshift Serverless or Synapse serverless SQL on workload fit, not on the assumption that only GCP is serverless.

**4. Cloud Run -- best serverless container model:**
Full OCI containers on serverless. Up to 1000 concurrent requests per instance, which spreads instance cost across requests for high-throughput I/O-bound services. Services, jobs, and worker pools; GPUs available. No cluster management.

**5. Global VPC -- single VPC spans all regions:**
Subnets are regional, but one VPC covers the world without peering. Simplifies multi-region architectures. AWS/Azure VPCs are regional.

**6. Per-second billing and generous free tier:**
Compute bills per second (1-min minimum for VMs). Free tier includes, monthly: one e2-micro VM (us-west1, us-central1, us-east1), 2M Cloud Run functions invocations, 1 TiB BigQuery queries, 5 GB Cloud Storage (US regions), 2M Cloud Run requests.

### Compute Selection Strategy

> Prices as of 2026-12-26: https://cloud.google.com/kubernetes-engine/pricing, https://cloud.google.com/products/compute/pricing/general-purpose

| Model | Best For | Scale-to-Zero | Ops Complexity | Starting Cost |
|-------|----------|---------------|----------------|---------------|
| **Cloud Run** | Stateless HTTP, containers | Yes | Lowest | Free tier |
| **Cloud Run functions** | Event-driven, source-deployed functions | Yes | Lowest | Free tier |
| **GKE Autopilot** | Container orchestration, K8s ecosystem | No | Medium | $0.10/cluster-hr + pod requests |
| **GKE Standard** | Full K8s control, GPU, custom networking | No | High | $0.10/cluster-hr + VMs |
| **Compute Engine** | Full VM control, stateful, GPU, SAP | No | Medium-High | ~$25/mo (e2-medium) |
| **App Engine Standard** | Simple HTTP, scale-to-zero | Yes | Low | Free tier |

**Decision shortcuts:**
- Stateless HTTP service? Cloud Run (always).
- Event-driven function? Cloud Run functions (formerly Cloud Functions; new work deploys as Cloud Run services).
- Need Kubernetes ecosystem? GKE Autopilot (unless you need node-level control).
- Full VM control, GPU, or stateful workload? Compute Engine.
- Simple app with generous free tier? App Engine Standard.

### Service Category Routing

**Storage selection:**
- Object storage? Cloud Storage with Autoclass for mixed access patterns.
- Block storage for VMs? Hyperdisk on current machine series (Hyperdisk Balanced as default; some series support nothing else); Persistent Disk (pd-balanced, pd-ssd) on older series.
- Shared filesystem? Filestore (Regional tier for HA).

**Database selection** (prices as of 2026-12-26: https://cloud.google.com/spanner/pricing, https://cloud.google.com/bigtable/pricing):
- Analytics warehouse? BigQuery (always).
- Relational, managed, single-region? Cloud SQL.
- Relational, high-performance PostgreSQL? AlloyDB (columnar engine, read pools).
- Relational, horizontal scale or global distribution? Spanner (editions; from about $66/mo for 100 processing units, about $657/mo per Standard node).
- Document, mobile/web, real-time sync? Firestore (Native mode; Enterprise edition for MongoDB compatibility).
- Wide-column, time-series, IoT? Bigtable (from about $475/mo per Enterprise node).
- In-memory cache? Memorystore for Valkey (also Redis Cluster, Redis, Memcached).

**Networking selection** (prices as of 2026-12-26: https://cloud.google.com/vpn/pricing, https://cloud.google.com/network-connectivity/interconnect/pricing):
- Global web app? External HTTP(S) Load Balancer (anycast, single IP worldwide).
- WAF + DDoS? Cloud Armor (Standard, or Cloud Armor Enterprise) on the load balancer.
- On-prem connectivity? Cloud VPN ($0.05/hr/tunnel) or Interconnect (about $1,700/mo per 10G dedicated circuit).
- CDN? Enable on HTTP(S) LB with one checkbox.

**AI/ML selection:**
- No-code ML? AutoML on Agent Platform (Vertex AI).
- Custom training? Agent Platform custom training with GPUs/TPUs.
- Foundation models? Model Garden (Gemini, Gemma, partner and open models).
- Agents? Agent Platform (Agent Runtime, formerly Vertex AI Agent Engine).
- ML with SQL? BigQuery ML (train/predict without data export).
- Large-scale training? TPU pods.

## Top 10 Cost Rules

> Prices as of 2026-12-26: https://cloud.google.com/bigquery/pricing

1. **SUDs are automatic only on some series.** N1/N2/N2D/C2/M1/M2 get up to 30% off; E2, N4, C3, C4 and other newer series get none, so cover them with CUDs.
2. **Use custom machine types where the series supports them.** Avoid paying for 32 GB when you need 20 GB.
3. **Partition and cluster BigQuery tables.** Biggest single cost lever. Reduces scanned data by 90%+ and directly cuts per-query cost.
4. **Default to Cloud Run for stateless services.** Scale-to-zero, concurrency up to 1000. Use instance-based billing for steady traffic (lower per-second rate).
5. **Convert predictable workloads to CUDs.** Resource-based: up to 55% (up to 70% memory-optimized), tied to project and region. Compute flexible (spend-based): typically 28% 1-year / 46% 3-year across projects and regions, covering Compute Engine, GKE, and Cloud Run.
6. **Use Spot VMs for fault-tolerant work.** 60-91% discount, no maximum lifetime. Spot replaces preemptible VMs.
7. **Enable Autoclass on Cloud Storage.** Automatic tier optimization without lifecycle policy guesswork.
8. **Use GKE Autopilot for most K8s workloads.** Pay per pod requests, not per node. Eliminates node overprovisioning.
9. **Batch-load into BigQuery.** Batch loads from Cloud Storage are free. For streaming use the Storage Write API ($0.025/GiB, first 2 TiB/month free), not legacy streaming inserts (about $0.05/GiB).
10. **Export billing to BigQuery.** Build custom dashboards, anomaly detection, and cost allocation with SQL. Far more powerful than console-only analysis.

## Common Pitfalls

> Prices as of 2026-12-26: https://cloud.google.com/bigquery/pricing, https://cloud.google.com/vpc/network-pricing, https://cloud.google.com/spanner/pricing, https://cloud.google.com/kubernetes-engine/pricing

**1. Using basic roles (Owner/Editor/Viewer) in production**
Basic roles are overly permissive. Use predefined roles (`roles/bigquery.dataViewer`, `roles/storage.objectViewer`) or custom roles. Basic roles were designed for development convenience.

**2. Ignoring BigQuery cost controls**
A single `SELECT *` on a 1 PiB table costs about $6,400 on demand. Set `maximum_bytes_billed` on all queries. Use `--dry_run` in CI/CD. Partition and cluster every large table.

**3. Network egress surprise**
Premium Tier internet egress is about $0.08-0.23/GiB ($0.12 for the first TiB to North America and Europe). Standard Tier is $0.045-0.085/GiB after 200 GiB/month free; evaluate it for latency-tolerant workloads. Use Cloud CDN for static content.

**4. Spanner for workloads that don't need it**
A full regional node is about $657/mo (Standard edition), and multi-region requires Enterprise Plus. Justified by strong consistency at scale, 99.999% availability, or horizontal write scale. Cloud SQL handles most relational workloads at a fraction of the cost.

**5. Service account key files instead of Workload Identity**
JSON key files are security liabilities -- rotation burden, leak risk. Use Workload Identity Federation for GKE, Workload Identity Federation for GitHub Actions/AWS/Azure, and service account impersonation for other cases.

**6. Not using Shared VPC for multi-project deployments**
Without Shared VPC, each project gets its own VPC requiring peering for communication. Shared VPC centralizes networking while keeping resources decentralized. It is free.

**7. GKE Standard when Autopilot suffices**
Both modes charge the $0.10/cluster-hour management fee (a $74.40 monthly credit per billing account covers one zonal or Autopilot cluster). Standard bills whole nodes, Autopilot bills pod requests, so Autopilot usually wins when nodes would sit underused.

**8. Default service accounts with excessive permissions**
Default service accounts (Compute Engine, App Engine) may hold the Editor role. Organizations created on or after May 3, 2024 block the automatic grant by default (`iam.automaticIamGrantsForDefaultServiceAccounts`); older ones must enforce it and remove existing Editor bindings. Use dedicated least-privilege accounts.

**9. Streaming into BigQuery when batch suffices**
Streaming is billed; batch loads from Cloud Storage are free. If latency of minutes is acceptable, batch-load instead.

**10. Not setting budgets and alerts**
A budget alone does not stop resources when it is exceeded. Spend caps (Preview) can block one service in one project at a monthly limit, for the Gemini API, Agent Platform, Cloud Run, and Cloud Run functions. Set budget alerts at 50%, 90%, 100%+ via Billing. Export billing to BigQuery for anomaly detection.

## GCP Architectural Patterns

### Multi-Project Architecture
Best practice: one project per application per environment (`myapp-dev`, `myapp-prod`). Use Shared VPC for networking. Folders for organizational hierarchy. Separate billing, IAM, quotas, and audit trails.

### Landing Zone Pattern
```
Organization
├── Shared/ (networking-host, security, cicd)
├── Production/ (app1-prod, app2-prod)
├── Non-Production/ (app1-dev, app1-staging)
└── Sandbox/ (developer sandboxes)
```

### Event-Driven Architecture
Event Sources -> Eventarc -> Cloud Run / Cloud Run functions -> Downstream (BigQuery, Firestore, Pub/Sub, Cloud Storage)

### Data Pipeline Patterns
- **Batch:** Cloud Storage -> Dataflow / Managed Spark -> BigQuery
- **Streaming:** Pub/Sub -> Dataflow -> BigQuery/Bigtable/Cloud Storage
- **Lakehouse:** Cloud Storage (Parquet/Iceberg) <-> Lakehouse (formerly BigLake) <-> BigQuery -> Looker

## Official Vendor Sources
Cite and fetch only these domains for Google Cloud; anything else needs owner vetting.
- Vendor: Google (Google Cloud)
- Domains: `docs.cloud.google.com`, `cloud.google.com`, `blog.google`
- Key pages: https://docs.cloud.google.com/docs/security/encryption/default-encryption, https://docs.cloud.google.com/docs/security/encryption-in-transit, https://docs.cloud.google.com/kms/docs/algorithms, https://docs.cloud.google.com/load-balancing/docs/post-quantum-tls
- Embedded runtimes also cited: `go.dev` (Go), `kubernetes.dev` (Kubernetes, for GKE)

## Post-Quantum Cryptography (PQC)

As of 2026-12, Google states `*.googleapis.com` endpoints offer hybrid ML-KEM key exchange, Application/proxy load balancers offer `X25519MLKEM768` on TLS 1.3 by default since October 2026, and Cloud KMS has GA ML-KEM, ML-DSA and SLH-DSA keys; GKE service mesh PQC is on the 2026/2027 roadmap.

- Always verify external load balancers are not deferring post-quantum TLS. Why: it is on by default, but an SSL policy with `post-quantum-key-exchange: DEFERRED` keeps it classical (harvest-now-decrypt-later exposed) until October 2027.
- Always keep clients on PQ-capable stacks (Go 1.24+ with go.mod `go` >= 1.24, OpenSSL 3.5+, Node 22.20+); googleapis.com only negotiates ML-KEM when the client offers it.
- Keep CMEK keys symmetric; move RSA `ASYMMETRIC_DECRYPT` usage for long-lived data to envelope encryption or Cloud KMS ML-KEM, and use ML-DSA/SLH-DSA keys for new long-lived signatures. See the `gke` and `gcp-iam` skills.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources; read `references/pqc-security.md` for the platform exposure inventory, status by service, gcloud snippets, verification probes, and gaps (Cloud VPN, CAS).

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/compute.md` -- Compute Engine (custom types, SUDs, CUDs, Spot, live migration), Cloud Run (concurrency model, billing modes, scaling, GPUs, worker pools), Cloud Run functions, GKE (Autopilot vs Standard, networking, cost optimization), App Engine. Read for compute selection and sizing.
- `references/storage.md` -- Cloud Storage (Autoclass, storage classes, location types, lifecycle), Persistent Disks (types, Regional PDs, Hyperdisk), Filestore (tiers). Read for storage decisions.
- `references/database.md` -- BigQuery (cost optimization playbook, editions, slots, ML), Cloud SQL (editions, Auth Proxy), AlloyDB (when to use), Spanner (when worth the cost), Firestore (modes, pricing), Bigtable, Memorystore. Read for database selection and optimization.
- `references/networking.md` -- Global VPC, Shared VPC, Private Service Connect, Load Balancing (types), Cloud CDN, Cloud Armor, Cloud DNS, Interconnect vs VPN, Network Service Tiers, egress pricing. Read for network architecture.
- `references/security.md` -- IAM (hierarchy, custom roles, service accounts, Workload Identity Federation), Organization Policies, VPC Service Controls, Secret Manager, SCC (Standard/Premium), Cloud KMS, IAP. Read for security architecture.
- `references/ai-data.md` -- Agent Platform / Vertex AI (AutoML, custom training, Model Garden, prediction, MLOps), TPUs, BigQuery ML, Pub/Sub, Dataflow, Managed Spark (Dataproc), Data Fusion, Managed Airflow (Composer), Eventarc, Cloud Build, Artifact Registry. Read for AI/ML and data pipeline decisions.
- `references/encryption.md` -- Default encryption and key hierarchy, CMEK/Cloud HSM/EKM, Cloud KMS PQ algorithms, ALTS/googleapis/LB TLS, VPN/Interconnect, PQ client runtimes, actions.
- `references/pqc-security.md` -- Post-quantum status across Google Cloud (googleapis.com, load balancers, Cloud KMS PQ keys), verification probes, interim hardening. Read for quantum-readiness questions.
- `references/cost.md` -- SUDs, CUDs, custom machine types, free tier, billing export to BigQuery, labels, Recommender, strategic playbook, cost comparison vs AWS/Azure. Read for cost optimization guidance.
