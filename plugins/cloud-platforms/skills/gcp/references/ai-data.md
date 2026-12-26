# GCP AI/ML and Data Platform Reference

> Prices are us-central1 list prices, on demand unless noted. Each priced section names the date and the Google page it was read from. Monthly figures are hourly rates x 730. Recheck before quoting.

## 1. Gemini Enterprise Agent Platform (formerly Vertex AI)

ML and agent platform covering the full lifecycle. Renames in 2026: Vertex AI -> Agent Platform, Vertex AI Studio -> Agent Studio, Vertex AI Agent Engine -> Agent Runtime. APIs and `gcloud ai` commands still use Vertex identifiers in places.

### AutoML (No-Code/Low-Code)

- Image, video, and tabular models without writing code. Supported data types change; check the docs.
- Training: $3.465/node-hour for image classification and object detection, $18.00 for image Edge models, $21.252 for tabular; prediction compute is extra. As of 2026-12-26: https://cloud.google.com/products/gemini-enterprise-agent-platform/pricing

### Custom Training

- Pre-built containers (TensorFlow, PyTorch, XGBoost, scikit-learn) or custom.
- Accelerators: GPUs from the G2/G4/A2/A3/A4 series; TPUs. Check regional availability.
- Distributed training: multi-worker, multi-GPU, parameter servers.
- Hyperparameter tuning: Bayesian optimization via Vizier.

### Model Garden

Google, partner, and open models:
- Google: Gemini, Imagen, Chirp, Gemma.
- Partner and open: for example Llama and Mistral.
- One-click deployment or fine-tuning.
- Never hard-code a model version from memory; check the model lifecycle page for current and retiring versions.

### Prediction

- **Online:** Real-time, auto-scaling endpoints. Pay per vCPU/GPU-hour while running.
- **Batch:** Large datasets asynchronously. Cost-optimized.
- Traffic splitting for A/B testing and canary deployments.

### MLOps

- **Pipelines:** Managed Kubeflow/TFX pipelines.
- **Experiments:** Track parameters, metrics, artifacts.
- **Model Registry:** Version, stage, govern models.
- **Feature Store:** Managed feature engineering and serving.
- **Model Monitoring:** Data drift, prediction drift detection.

### Pricing Summary

> Prices as of 2026-12-26: https://cloud.google.com/products/gemini-enterprise-agent-platform/pricing

| Component | Cost |
|-----------|------|
| AutoML training | $3.465/node-hour (image), $21.252/node-hour (tabular) |
| Gemini API | Per token, by model |
| Prediction endpoints | Per allocated resources |
| Feature Store (Legacy) offline storage | $0.023/GB/month |

---

## 2. TPUs (Tensor Processing Units -- Unique to GCP)

Custom ASICs designed for ML workloads:
- **TPU v7x:** newest generation; large-scale training and inference.
- **TPU v6e:** current general choice for training and inference.
- **TPU v5p / v5e:** earlier generations; v5p for large-scale training, v5e for cost-efficient work (from $1.20/chip-hour on demand, $0.54 with a 3-year commitment; v5p $4.20 and $1.89, Trillium (v6e) $2.70 and $1.22, Ironwood $12.00 and $5.40; US regions, as of 2026-12-26: https://cloud.google.com/tpu/pricing).
- Check TPU regions and versions before sizing.
- vs GPUs: TPUs excel at large matrix operations (transformers). GPUs more flexible (custom CUDA kernels, diverse architectures).
- Multislice training: span jobs across TPU slices for massive parallelism.

---

## 3. Pub/Sub (Messaging)

### Standard Pub/Sub

Fully managed, globally distributed messaging:
- Publisher -> Topic -> Subscription -> Subscriber.
- Push (HTTP), Pull, BigQuery, and Cloud Storage subscriptions.
- At-least-once delivery by default. Exactly-once delivery is a pull-subscription option; ordering (by key) is a separate subscription setting.
- Subscription retention: 7 days default, up to 31 days.

### Pricing

> Prices as of 2026-12-26: https://cloud.google.com/pubsub/pricing

- Message delivery: $40/TiB (first 10 GiB/month free); BigQuery and Cloud Storage subscriptions $50/TiB.
- Storage: $0.27/GiB-month for retained messages and backlog older than 1 day.
- Seek (replay): the pricing page lists no separate charge; replayed messages are billed as delivery again.
- Minimum 1 KB per message for billing.

### Pub/Sub Lite

Turned down on March 18, 2026. Use Pub/Sub, or Google Cloud Managed Service for Apache Kafka.

---

## 4. Dataflow (Stream/Batch Processing)

Managed Apache Beam runner (unified batch + stream):
- Autoscaling workers, exactly-once processing.
- Streaming Engine: offloads shuffle to managed service (reduces worker cost).
- FlexRS: batch jobs on Spot VMs (40% savings).
- Pricing: batch vCPU $0.056/hr, streaming vCPU $0.069/hr, memory $0.003557/GiB-hr. Shuffle $0.011/GiB (batch); Streaming Engine $0.018/GiB processed, or $0.089 per compute unit with resource-based billing. As of 2026-12-26: https://cloud.google.com/dataflow/pricing
- vs Managed Service for Apache Spark: Dataflow runs Beam; Managed Spark runs the Spark ecosystem.

---

## 5. Managed Service for Apache Spark (formerly Dataproc)

- Managed Spark, Hadoop, Flink, Presto. CLI remains `gcloud dataproc`.
- 90-second cluster startup.
- Pricing: $0.01/vCPU/hr management fee on Compute Engine costs; serverless $0.06/DCU-hour standard, $0.089 premium. As of 2026-12-26: https://cloud.google.com/products/managed-service-for-apache-spark/pricing
- **Serverless mode** (formerly Dataproc Serverless): submit Spark jobs without cluster management.
- Cost optimization: Spot secondary workers (`--num-secondary-workers`), autoscaling, ephemeral clusters (store data in GCS).

---

## 6. Data Fusion (Visual ETL/ELT)

- Based on CDAP (open-source). 200+ connectors.
- Editions: Developer ($0.35/hr), Basic ($1.80/hr), Enterprise ($4.20/hr). Basic includes 120 free hours per month. As of 2026-12-26: https://cloud.google.com/data-fusion/pricing
- For enterprise ETL with visual drag-and-drop. For code-first, prefer Dataflow/Dataproc.

---

## 7. Managed Service for Apache Airflow (formerly Composer)

- Workflow orchestration with DAGs.
- Use the Gen 3 environment (`composer-3-airflow-*` images) for new deployments; autoscaling, pay-per-use compute. CLI remains `gcloud composer`.
- Gen 3 compute is $0.06/DCU-hour, billed while the environment exists. Google's sample environment uses 3,240 DCU-hours in 10 days ($194.40), about $590/month. As of 2026-12-26: https://cloud.google.com/products/managed-service-for-apache-airflow/pricing
- For complex pipeline orchestration with scheduling, dependencies, monitoring.

---

## 8. Eventarc (Event Routing)

- Unified eventing for GCP. 130+ source services.
- Sources: Google Cloud services, Pub/Sub, third-party (Cloud Audit Logs).
- Targets: Cloud Run, Cloud Run functions, GKE, Workflows.
- No separate Eventarc charge (pay for underlying services).

---

## 9. Cloud Build (CI/CD)

- Serverless CI/CD. Build steps as Docker containers.
- Triggers: GitHub, Cloud Source, Bitbucket, webhook, Pub/Sub.
- Private pools for VPC access.
- Pricing: $0.006/build-minute (e2-standard-2, default pool); first 2,500 build-minutes/month free. As of 2026-12-26: https://cloud.google.com/build/pricing

---

## 10. Artifact Registry

- Container images + language packages (Docker, Maven, npm, Python, Go, Helm, Apt, Yum).
- Container Registry is turned down; use Artifact Registry (`gcloud artifacts docker upgrade` helps migrate).
- Remote repositories: proxy upstream (Docker Hub, npm, Maven Central).
- Vulnerability scanning.
- Pricing: $0.10/GiB/month after 0.5 GiB free, + egress. As of 2026-12-26: https://cloud.google.com/artifact-registry/pricing

---

## 11. Cloud Monitoring and Logging

### Monitoring

- Metrics, dashboards, alerting. Managed Prometheus.
- Uptime checks: free for up to 1M/month.
- Alerting: email, PagerDuty, Slack, Pub/Sub, webhooks.
- Pricing: first 150 MiB of metrics free per billing account, then $0.258/MiB, falling with volume. As of 2026-12-26: https://cloud.google.com/products/observability/pricing

### Logging

- Centralized for all GCP services.
- Log Router: route to Cloud Storage, BigQuery, Pub/Sub, Splunk.
- Log Analytics: SQL-based (backed by BigQuery).
- Pricing: $0.50/GiB ingestion (first 50 GiB/project free). Retention free up to 30 days, then $0.01/GiB/month. As of 2026-12-26: https://cloud.google.com/products/observability/pricing
- Cost optimization: exclude verbose logs at router, downsample.

### Trace and Profiler

- Cloud Trace: distributed tracing, $0.20/M spans after 2.5M free per month (as of 2026-12-26: https://cloud.google.com/products/observability/pricing). OpenTelemetry compatible.
- Cloud Profiler: continuous CPU/heap profiling. Free.

---

## 12. Workflows (Serverless Orchestration)

- YAML/JSON workflow definitions. HTTP callbacks, conditionals, parallel execution.
- 200+ Google Cloud API connectors + external HTTP.
- Pricing: $0.01/1K internal steps, $0.025/1K external steps; 5,000 internal and 2,000 external free per month. As of 2026-12-26: https://cloud.google.com/workflows/pricing
- Like AWS Step Functions. For multi-service coordination, approvals, data pipelines.

---

## 13. Cloud Tasks

- HTTP and App Engine task targets.
- Rate limiting, retry, deduplication, delay (up to 30 days).
- $0.40/M operations (first 1M free/month). As of 2026-12-26: https://cloud.google.com/tasks/pricing
- vs Pub/Sub: Tasks = directed work dispatch. Pub/Sub = broadcast to multiple subscribers.
