# Cross-Cloud Service Equivalence Tables

> Complete mapping of equivalent services across AWS, Azure, and GCP. Use for migration planning, multi-cloud architecture, and cloud selection by service category. Cloudflare is not in these tables, because most of its services have no one-to-one equivalent: see the `cloudflare` skill. Names and status are as of December 2026; the provider skills hold the detail and sources.

---

## Compute Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Virtual Machines | EC2 | Virtual Machines | Compute Engine |
| Managed Kubernetes | EKS | AKS | GKE |
| Containers (serverless) | Fargate | Container Apps | Cloud Run |
| Containers (managed) | ECS | Container Instances | Cloud Run worker pools (nearest fit) |
| Functions (serverless) | Lambda | Functions (Flex Consumption) | Cloud Run functions |
| Batch compute | AWS Batch | Batch | Batch |
| Spot/preemptible VMs | Spot Instances | Spot VMs | Spot VMs |
| Bare metal | Outposts (bare metal) | Bare Metal Instances | Bare Metal Solution |
| VMware hosting | Amazon Elastic VMware Service (EVS); VMware Cloud on AWS is sold by Broadcom | Azure VMware Solution | Google Cloud VMware Engine |
| Desktop as a service | WorkSpaces | Azure Virtual Desktop | -- |
| App hosting (PaaS) | Elastic Beanstalk | App Service | App Engine |

---

## Storage Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Object storage | S3 | Blob Storage | Cloud Storage |
| Block storage | EBS | Managed Disks | Hyperdisk / Persistent Disk |
| File storage (NFS) | EFS | Azure Files / NetApp Files | Filestore |
| File storage (SMB) | FSx for Windows | Azure Files | -- |
| Archive storage | S3 Glacier / Glacier Deep Archive | Blob Archive Tier | Archive Storage |
| Hybrid storage | Storage Gateway | Azure File Sync | -- |
| Managed Lustre | FSx for Lustre | Azure Managed Lustre | Managed Lustre |
| Local ephemeral disk | Instance Store | Temp disk / local NVMe | Local SSD |

---

## Database Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Managed RDBMS | RDS (MySQL, PostgreSQL, MariaDB, Oracle, SQL Server) | Azure SQL, Azure Database for MySQL/PostgreSQL | Cloud SQL (MySQL, PostgreSQL, SQL Server) |
| Cloud-native RDBMS | Aurora (MySQL/PostgreSQL compatible) | Azure SQL Hyperscale | AlloyDB (PostgreSQL compatible) |
| Globally distributed DB | Aurora Global Database; DynamoDB global tables | Cosmos DB | Spanner |
| NoSQL document | DocumentDB (MongoDB-compatible) | Cosmos DB; Azure DocumentDB (MongoDB-compatible) | Firestore (Enterprise edition is MongoDB-compatible) |
| NoSQL key-value | DynamoDB | Cosmos DB (Table API) / Table Storage | Bigtable |
| In-memory cache | ElastiCache (Valkey, Redis OSS, Memcached) | Azure Managed Redis (Azure Cache for Redis is retiring) | Memorystore (Valkey, Redis, Memcached) |
| Data warehouse | Redshift | Fabric Data Warehouse (new); Synapse (existing) | BigQuery |
| Time-series | Timestream for InfluxDB | Azure Data Explorer | -- (use BigQuery or Bigtable) |
| Graph | Neptune | Cosmos DB (Gremlin API) | -- (use Neo4j on GKE) |
| Ledger / Immutable | -- (QLDB ended July 31, 2025) | Confidential Ledger | -- |

---

## Networking Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Virtual network | VPC | VNet | VPC |
| Subnets | Subnets (per-AZ) | Subnets (regional) | Subnets (regional) |
| Load balancer (L7) | ALB | Application Gateway v2 | Application Load Balancer |
| Load balancer (L4) | NLB | Azure Load Balancer (Standard) | Network Load Balancer |
| DNS | Route 53 | Azure DNS | Cloud DNS |
| CDN | CloudFront | Front Door Standard/Premium | Cloud CDN |
| API Gateway | API Gateway | API Management | API Gateway / Apigee |
| VPN | Site-to-Site VPN | VPN Gateway | Cloud VPN |
| Dedicated connection | Direct Connect | ExpressRoute | Cloud Interconnect |
| Service mesh | VPC Lattice (App Mesh ended September 30, 2026) | Istio add-on for AKS | Cloud Service Mesh |
| Private link to services | PrivateLink | Private Endpoint | Private Service Connect |
| DDoS protection | Shield | DDoS Protection | Cloud Armor |
| Firewall | Network Firewall | Azure Firewall | Cloud Firewall |
| Transit/hub networking | Transit Gateway | Virtual WAN | Network Connectivity Center |
| Global load balancing | Global Accelerator | Front Door | Global external Application Load Balancer |

---

## Security and Identity Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Identity and access | IAM (policies + roles) | Entra ID + Azure RBAC | IAM (policies + roles) |
| Managed Active Directory | Directory Service | Entra Domain Services | Managed Service for Microsoft AD |
| Workforce identity | IAM Identity Center | Entra ID | Cloud Identity / Workforce Identity Federation |
| Secrets management | Secrets Manager | Key Vault (secrets) | Secret Manager |
| Key management | KMS | Key Vault (keys) | Cloud KMS |
| Certificate management | ACM | Key Vault (certificates) / App Service Certs | Certificate Manager |
| Threat detection | GuardDuty | Defender for Cloud | Security Command Center |
| Security posture | Security Hub / Security Hub CSPM | Defender for Cloud | Security Command Center |
| WAF | WAF | WAF (via Front Door/App Gateway) | Cloud Armor |
| Managed identities | IAM Roles (for services) | Managed Identities | Service Accounts + Workload Identity Federation |
| Policy enforcement | Organizations SCPs/RCPs + Config | Azure Policy (Blueprints retires January 31, 2027; use Deployment Stacks) | Organization Policy |
| Vulnerability scanning | Inspector | Defender Vulnerability Management | Artifact Analysis + Web Security Scanner |

---

## Serverless and Event-Driven Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Functions | Lambda | Functions | Cloud Run functions |
| Workflow orchestration | Step Functions | Logic Apps / Durable Functions | Workflows |
| Event bus | EventBridge | Event Grid | Eventarc |
| Message queue | SQS | Queue Storage / Service Bus Queues | Cloud Tasks |
| Pub/sub messaging | SNS | Service Bus Topics / Event Grid | Pub/Sub |
| Streaming | Kinesis Data Streams | Event Hubs | Pub/Sub + Dataflow |
| Scheduled tasks | EventBridge Scheduler | Timer-triggered Functions / Logic Apps | Cloud Scheduler |

---

## AI/ML Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| ML platform | SageMaker AI | Azure Machine Learning | Gemini Enterprise Agent Platform (formerly Vertex AI) |
| Pre-built AI APIs | Rekognition, Comprehend, Translate, Polly, Textract | Foundry Tools (formerly Cognitive Services / Azure AI services) | Vision AI, Natural Language, Speech-to-Text, Translation |
| LLM hosting | Bedrock | Microsoft Foundry (includes Azure OpenAI) | Agent Platform (Model Garden) |
| Custom hardware (ML) | Inferentia / Trainium | -- | TPUs |
| AutoML | SageMaker Autopilot | Azure AutoML | AutoML on Agent Platform |
| MLOps | SageMaker Pipelines | Azure ML Pipelines | Agent Platform Pipelines (formerly Vertex AI Pipelines) |
| Notebooks | SageMaker Studio | Azure ML Notebooks | Workbench / Colab Enterprise |

---

## Data and Analytics Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| Data warehouse | Redshift | Fabric Data Warehouse (new); Synapse (existing) | BigQuery |
| ETL / Data integration | Glue | Data Factory / Fabric Data Factory | Dataflow / Managed Service for Apache Spark |
| Data lake storage | S3 + Lake Formation; S3 Tables (Iceberg) | Data Lake Storage Gen2 / OneLake | Cloud Storage + Lakehouse (formerly BigLake) |
| Stream processing | Managed Service for Apache Flink | Stream Analytics | Dataflow |
| Data catalog | Glue Data Catalog | Microsoft Purview | Knowledge Catalog (formerly Dataplex) |
| BI / Visualization | Amazon Quick (formerly QuickSight) | Power BI | Looker |
| Hadoop/Spark managed | EMR | HDInsight | Managed Service for Apache Spark (formerly Dataproc) |
| Managed Airflow | MWAA | Airflow jobs in Fabric | Managed Service for Apache Airflow (formerly Composer) |
| Search | OpenSearch Service | Azure AI Search (formerly Cognitive Search) | -- (use Elastic on GKE) |

---

## DevOps and IaC Services

| Category | AWS | Azure | GCP |
|----------|-----|-------|-----|
| IaC (native) | CloudFormation / CDK | Bicep / ARM templates | Infrastructure Manager (managed Terraform) / Config Connector. Deployment Manager support ended in spring 2026; turndown follows June 30, 2027 |
| IaC (cross-cloud) | Terraform/OpenTofu, Pulumi | Terraform/OpenTofu, Pulumi | Terraform/OpenTofu, Pulumi |
| CI/CD | CodePipeline + CodeBuild | Azure DevOps / GitHub Actions | Cloud Build |
| Container registry | ECR | ACR | Artifact Registry |
| Artifact repository | CodeArtifact | Azure Artifacts | Artifact Registry |
| Monitoring | CloudWatch | Monitor + Log Analytics | Cloud Monitoring + Cloud Logging |
| Tracing | X-Ray (instrument with OpenTelemetry) | Application Insights | Cloud Trace |
| Config management | Systems Manager | Automation / Update Manager | VM Manager (OS Config) |

---

## Pricing Model Comparison

### Compute Discount Mechanisms

| Mechanism | AWS | Azure | GCP |
|-----------|-----|-------|-----|
| Auto-discount for sustained use | -- | -- | SUDs: up to 30% off, older series only (N1, N2, N2D, C2, M1, M2) |
| Resource commitment (maximum, longest term) | RIs: up to 72% | Reservations: up to 72% | Resource-based CUDs: up to 55% (70% memory-optimized) |
| Flexible compute commitment (maximum) | Compute Savings Plans: up to 66% | Savings plan for compute: up to 65% | Flexible CUDs: typically 28% (1-year) / 46% (3-year) |
| Flexible database commitment (1-year) | Database Savings Plans: up to 35% | Savings plan for databases: up to 35% | Per-service CUDs |
| Bring your own license | Dedicated Hosts; License Manager | Azure Hybrid Benefit (Windows Server, SQL Server) | Sole-tenant nodes |
| Custom machine types | -- | -- | Yes, on supported series |
| Spot/preemptible | Up to 90% off (2-min warning) | Up to 90% off (30-sec notice) | Up to 91% off (30-sec notice) |

### Network Egress Pricing

> Prices as of 2026-12-26: AWS https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AWSDataTransfer/current/us-east-1/index.csv (2026-12-25), Azure https://azure.microsoft.com/en-us/pricing/details/bandwidth/ and https://prices.azure.com/api/retail/prices, Google Cloud https://cloud.google.com/vpc/network-pricing

| Tier | AWS | Azure | GCP |
|------|-----|-------|-----|
| Free egress/month | 100 GB | 100 GB | 200 GiB (Standard Tier); 1 GiB (Premium Tier) |
| First paid tier | $0.09/GB | $0.087/GB (Microsoft network) / $0.08/GB (ISP routing) | $0.12/GiB (Premium) / $0.085/GiB (Standard) |
| Same-region cross-zone | $0.01/GB each direction | None on the pricing page; $0.01/GB meter in the price list | $0.01/GiB |

**Key insight:** AWS and GCP both charge for cross-zone traffic within a region, which compounds for chatty distributed architectures. Sources: https://cloud.google.com/vpc/network-pricing, https://azure.microsoft.com/en-us/pricing/details/bandwidth/

### Storage Pricing (Hot Tier)

> Prices as of 2026-12-26, US regions, single-region redundancy (Azure LRS): AWS https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonS3/current/us-east-1/index.csv (2026-12-25), Azure https://prices.azure.com/api/retail/prices, Google Cloud https://cloud.google.com/storage/pricing

| Metric | AWS S3 Standard | Azure Blob Hot | GCP Standard |
|--------|----------------|----------------|--------------|
| Storage per GB-month | $0.023 | $0.0208 | $0.020 |
| Reads (per 1K) | $0.0004 | $0.0004 | $0.0004 (Class B) |
| Writes (per 1K) | $0.005 | $0.005 | $0.005 (Class A) |

### Support Plan Comparison

Percentages are tiered: the first rate applies to the first spend band and falls as spend grows. The minimum applies when it is higher.

| Tier | AWS | Azure | GCP |
|------|-----|-------|-----|
| Entry paid | -- | Developer $29/mo | Standard $29/mo or 3% |
| Production | Business Support+ $29/mo or 9% falling to 3% | Standard $100/mo; Professional Direct $1,000/mo | Enhanced $100/mo or 10% falling to 3% |
| Enterprise | Enterprise $5K/mo or 10% falling to 3% | Unified Enterprise (quoted) | Premium $15K/mo or 10% falling to 3% |
| Mission-critical | Unified Operations $50K/mo or 10% falling to 5% | Unified Enterprise | Premium |
| Fastest critical response | Check the plan page | 1 hour (Standard, ProDirect); 15 minutes (Unified, Sev 1) | 1 hour (Enhanced); 15 minutes (Premium) |

Prices as of: AWS 2026-12-25, https://aws.amazon.com/premiumsupport/pricing/; Azure 2026-10-27, https://azure.microsoft.com/en-us/support/plans; Google Cloud 2026-12-26, https://cloud.google.com/support

### Free Tier Comparison

> Offers as of 2026-12-25 (AWS) and 2026-12-26 (Google Cloud): https://aws.amazon.com/free/, https://cloud.google.com/free

| Aspect | AWS | Azure | GCP |
|--------|-----|-------|-----|
| New-account offer | Up to $200 credits; the free plan ends after 6 months or when credits run out | 12-month offers + always-free | $300 credit for 90 days + always-free |
| Functions (always free) | 1M invocations/mo | 1M executions/mo (Consumption) | 2M invocations/mo |
| Always-free compute | -- | -- | 1 e2-micro (three US regions) |

AWS accounts opened before the July 2025 change may still be on the older 12-month offer. Source: https://aws.amazon.com/free/
