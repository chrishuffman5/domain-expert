---
name: gke
description: "Expert coverage of Google Kubernetes Engine (GKE): Autopilot, Standard mode, Config Sync, Policy Controller, GKE Enterprise, multi-cluster, and Node Auto Provisioning. Use for \"GKE\", \"Google Kubernetes Engine\", \"GKE Autopilot\", \"Config Sync\", \"Policy Controller\", \"GKE Enterprise\", \"Autopilot mode\"."
license: MIT
---

# Google GKE

This skill covers Google Kubernetes Engine (GKE), including:

- Autopilot mode (recommended for most workloads)
- Standard mode (full control over nodes)
- Config Sync (GitOps at fleet scale)
- Policy Controller (deprecated 2026-11; migration to built-in admission policies)
- Fleet and multi-cluster features (formerly the GKE Enterprise tier)
- Node pool auto-creation (node auto-provisioning) and custom ComputeClasses
- Networking (VPC-native, Dataplane V2/Cilium, Gateway API)
- Security (Binary Authorization, Workload Identity Federation, GKE Sandbox)
- Storage (Persistent Disk CSI, Filestore CSI)
- Observability (GKE-integrated Cloud Monitoring, Managed Prometheus)

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for Autopilot vs Standard, networking, fleet features
   - **Mode selection** -- Autopilot vs Standard decision guidance
   - **GitOps/Policy** -- Config Sync configuration, admission policy, Policy Controller migration
   - **Multi-cluster** -- Fleet management, MCS, multi-cluster ingress
   - **Troubleshooting** -- Node issues, networking, IAM errors

2. **Identify mode** -- Autopilot or Standard? Which release channel and minor version? Fleet member or standalone? Ask if unclear.

3. **Load context** -- Read the reference file for deep technical detail.

4. **Apply** -- Provide gcloud CLI, Terraform, or kubectl examples as appropriate.

5. **Validate** -- Suggest `gcloud container clusters describe`, `kubectl get nodes`, Cloud Monitoring dashboards.

## Versions, Channels and Pricing (as of 2026-12)

Check the [release schedule](https://docs.cloud.google.com/kubernetes-engine/docs/release-schedule) before quoting any of this.

| Minor | End of standard support | End of extended support |
|-------|------------------------|-------------------------|
| 1.33 | 2026-08-12 (ended) | 2027-06-12 |
| 1.34 | 2027-01-25 | 2027-11-25 |
| 1.35 | 2027-04-11 | 2028-02-11 |
| 1.36 | 2027-08-09 | 2028-06-09 |
| 1.37 | 2027-12-22 | 2028-10-22 |

1.32 is in extended support only (until 2027-02-11); 1.31 and older are out of support. Channel defaults on 2026-12-10: Rapid 1.37, Regular 1.36, Stable 1.35.

- Channels: Rapid, Regular (default), Stable, Extended (up to 24 months on a minor). "No channel" is deprecated and is removed on 2027-06-14, when remaining clusters move to Stable.
- Pricing: $0.10 per cluster-hour management fee; Extended-channel clusters past standard support add $0.50 (total $0.60). $74.40 monthly free-tier credit per billing account (zonal and Autopilot clusters only).
- SLA: control plane 99.95% (regional, Autopilot), 99.5% (zonal); Autopilot Pods in multiple zones 99.9% (lower figures in some regions, e.g. Stockholm). Not covered: minors offered only in Rapid, or past standard support without the Extended channel.

Prices checked 2026-12-26: https://cloud.google.com/kubernetes-engine/pricing

## Autopilot vs Standard

| Dimension | Autopilot | Standard |
|-----------|-----------|---------|
| Node management | Fully managed by Google | User-managed node pools |
| Billing | Per Pod requests (general-purpose) | Per node (VM cost) |
| Security | Hardened by default (Baseline plus many Restricted constraints) | Configurable |
| Node SSH | No | Yes |
| Custom node pools | No (use ComputeClasses) | Yes |
| DaemonSets | Yes, unprivileged (privileged only for allowlisted partners) | Full support |
| Privileged pods | No (allowlisted partners excepted) | Yes |
| Max pods/node | Managed | Configurable |
| GPU support | Yes (auto-provisioned) | Yes (dedicated node pools) |
| Cost optimization | Automatic (right-sized pods) | Manual |

**Autopilot is recommended** for most workloads (as of 2026-12). Choose Standard when you need: SSH access to nodes, a node image other than Container-Optimized OS, privileged containers, specific kernel parameters, or DaemonSets with host access.

```bash
# Create Autopilot cluster
gcloud container clusters create-auto prod-cluster \
  --region=us-central1 \
  --release-channel=regular

# Create Standard cluster
gcloud container clusters create prod-cluster \
  --region=us-central1 \
  --num-nodes=3 \
  --machine-type=e2-standard-4 \
  --enable-autoscaling --min-nodes=1 --max-nodes=10 \
  --release-channel=regular \
  --workload-pool=PROJECT_ID.svc.id.goog
```

## Autopilot Details

### Resource Management

Autopilot enforces resource requests on all pods. If requests are not specified, defaults are applied:
- Default CPU request: 500m
- Default memory request: 2Gi
- Default ephemeral storage request: 1Gi

Pods are billed based on their resource requests (not actual usage). Right-sizing requests is critical for cost control.

### Compute Classes

Autopilot has built-in compute classes, requested with a node selector (general-purpose is the default and needs none):

```yaml
spec:
  nodeSelector:
    cloud.google.com/compute-class: "Scale-Out"    # Balanced, Performance, Scale-Out
```

| Class | Best For |
|-------|----------|
| General-purpose | Default, most workloads |
| Scale-Out | High-density, cost-sensitive |
| Balanced | Production, balanced CPU/memory |
| Performance | CPU-intensive, low-latency |

Custom ComputeClasses (Autopilot and Standard) define an ordered fallback list and can create node pools:

```yaml
apiVersion: cloud.google.com/v1
kind: ComputeClass
metadata:
  name: batch
spec:
  priorities:
  - machineFamily: n4
    spot: true
  - machineFamily: n4
  nodePoolAutoCreation:
    enabled: true
  whenUnsatisfiable: DoNotScaleUp
```

Select it with `cloud.google.com/compute-class: batch`.

### Spot Pods (Autopilot)

```yaml
spec:
  nodeSelector:
    cloud.google.com/gke-spot: "true"      # GKE adds the matching toleration
  terminationGracePeriodSeconds: 15        # preemption honors at most 15s
```

## Fleet Features

The GKE Enterprise edition was folded into GKE (September 2025): GKE is a single offering with no tiers. Config Sync, Policy Controller, fleets and teams carry no extra charge; hybrid and multi-cloud is billed separately per vCPU. The service mesh is named Cloud Service Mesh.

### Config Sync

GitOps engine that synchronizes cluster configuration from Git repositories:

```yaml
apiVersion: configsync.gke.io/v1beta1
kind: RootSync
metadata:
  name: root-sync
  namespace: config-management-system
spec:
  sourceFormat: unstructured
  git:
    repo: https://github.com/myorg/k8s-config
    branch: main
    dir: clusters/production
    auth: ssh
    secretRef:
      name: git-creds
  override:
    reconcileTimeout: 5m
```

```yaml
# RepoSync: namespace-scoped sync (delegated to app teams)
apiVersion: configsync.gke.io/v1beta1
kind: RepoSync
metadata:
  name: repo-sync
  namespace: team-alpha
spec:
  sourceFormat: unstructured
  git:
    repo: https://github.com/myorg/team-alpha-config
    branch: main
    dir: config
    auth: ssh
    secretRef:
      name: git-creds
```

**Config Sync features**:
- Drift detection and auto-remediation
- Root (cluster-wide) and namespace-scoped syncs
- Sources: `git`, `oci`, or `helm` (`sourceType`)
- Set `sourceFormat: unstructured` on RootSync; the default is `hierarchy`
- Multi-cluster: same RootSync deployed to all fleet clusters

### Policy Controller (deprecated)

Policy Controller was deprecated on 2026-11-12, reaches end of support on 2027-12-31, and blocks upgrades to GKE 1.39+ while installed. Do not deploy it on new clusters. Uninstalling deletes its CRDs and every constraint, so back them up first.

| Policy type | Replacement |
|-------------|-------------|
| Single-resource validation | ValidatingAdmissionPolicy (GKE 1.30+) |
| Pod security bundles | Pod Security Admission |
| Referential, Rego, or audit of existing objects | Self-managed OPA Gatekeeper (not supported by Google) |
| Mutation | MutatingAdmissionPolicy (GKE 1.36+) or Gatekeeper |

```yaml
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata:
  name: require-team-label
spec:
  failurePolicy: Fail
  matchConstraints:
    resourceRules:
    - apiGroups: [""]
      apiVersions: ["v1"]
      operations: ["CREATE", "UPDATE"]
      resources: ["namespaces"]
  validations:
  - expression: "has(object.metadata.labels) && 'team' in object.metadata.labels"
    message: "namespaces need a team label"
---
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicyBinding
metadata:
  name: require-team-label
spec:
  policyName: require-team-label
  validationActions: ["Deny"]
```

### Multi-Cluster

| Feature | Description |
|---------|-------------|
| Fleet | Logical grouping of clusters for centralized management |
| Multi-Cluster Services (MCS) | Export services across clusters with unified DNS |
| Multi-Cluster Ingress (MCI) | Global L7 load balancing across regional clusters |
| Team scopes | Group fleet clusters and namespaces per application team |

```yaml
# Export a service to the fleet
apiVersion: net.gke.io/v1
kind: ServiceExport
metadata:
  name: myapp
  namespace: production
```

Other clusters in the fleet can access this service via `myapp.production.svc.clusterset.local`.

## Node Pool Auto-Creation (Node Auto-Provisioning)

GKE creates node pools when no existing pool satisfies pending Pods. Enable it per ComputeClass (`nodePoolAutoCreation`) or cluster-wide with limits:

```bash
gcloud container clusters update prod-cluster \
  --location=us-central1 \
  --enable-autoprovisioning \
  --min-cpu=1 --max-cpu=100 \
  --min-memory=1 --max-memory=400
```

Unlike Karpenter, it works through Cluster Autoscaler and creates node pools (not individual nodes).

## Networking

### Dataplane V2 (Cilium)

Dataplane V2 uses Cilium/eBPF. It is on by default for new Autopilot clusters; on Standard, request it at cluster creation (existing clusters cannot be converted):
- eBPF-based service load balancing (replaces kube-proxy)
- Native NetworkPolicy enforcement
- Built-in network policy logging
- FQDN network policies (`--enable-fqdn-network-policy`)

```bash
gcloud container clusters create prod-cluster \
  --enable-dataplane-v2
```

### Gateway API

GKE provides a native Gateway controller:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: external
  namespace: infra
spec:
  gatewayClassName: gke-l7-global-external-managed
  listeners:
  - name: https
    port: 443
    protocol: HTTPS
    tls:
      certificateRefs:
      - name: my-cert
```

GatewayClasses: `gke-l7-global-external-managed` (Global External), `gke-l7-regional-external-managed` (Regional External), `gke-l7-rilb` (Internal), `gke-l7-gxlb` (classic). Multi-cluster variants end in `-mc`.

## Security

### Workload Identity Federation

```bash
# Enable on cluster
gcloud container clusters update prod-cluster \
  --workload-pool=PROJECT_ID.svc.id.goog

# Bind KSA to GSA
gcloud iam service-accounts add-iam-policy-binding \
  GSA_NAME@PROJECT_ID.iam.gserviceaccount.com \
  --role=roles/iam.workloadIdentityUser \
  --member="serviceAccount:PROJECT_ID.svc.id.goog[NAMESPACE/KSA_NAME]"
```

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: myapp-sa
  namespace: production
  annotations:
    iam.gke.io/gcp-service-account: GSA_NAME@PROJECT_ID.iam.gserviceaccount.com
```

### GKE Sandbox (gVisor)

Runs pods in a gVisor sandbox for defense-in-depth:

```yaml
spec:
  runtimeClassName: gvisor
  containers:
  - name: untrusted-app
    image: untrusted:latest
```

### Binary Authorization

Enforce deploy-time container image policies:

```bash
gcloud container binauthz policy import policy.yaml
```

Only allows images signed by trusted attestors. Prevents deploying unscanned or unsigned images.

## Official Vendor Sources
Cite and fetch only these domains for GKE; anything else needs owner vetting.
- Vendor: Google Cloud (Google Kubernetes Engine), plus the Kubernetes project for upstream components
- Domains: `cloud.google.com`, `docs.cloud.google.com`, `kubernetes.io`, `github.com/kubernetes`
- Key pages: https://docs.cloud.google.com/kubernetes-engine/docs/release-schedule, https://docs.cloud.google.com/kubernetes-engine/docs/deprecations, https://cloud.google.com/kubernetes-engine/pricing, https://cloud.google.com/kubernetes-engine/sla, https://docs.cloud.google.com/kubernetes-engine/docs/concepts/control-plane-security, https://docs.cloud.google.com/kubernetes-engine/docs/how-to/encrypting-secrets, https://docs.cloud.google.com/docs/security/encryption-in-transit

## Post-Quantum Cryptography (PQC)

As of 2026-12, Google states `*.googleapis.com` endpoints offer hybrid ML-KEM key exchange, Application/proxy load balancers offer `X25519MLKEM768` for TLS 1.3 by default since October 2026, Cloud KMS has GA ML-KEM/ML-DSA/SLH-DSA keys, and "GKE service mesh" PQC is on the 2026/2027 roadmap. No GKE-specific statement covers the cluster API endpoint, but GKE 1.33+ runs Go 1.24+ Kubernetes, which defaults to `X25519MLKEM768`.

- Always verify the cluster endpoint with `openssl s_client -connect <endpoint>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+), and keep gcloud/kubectl on current Go 1.24+ builds. Why: mixed versions silently fall back to classical key exchange.
- Always verify GKE Gateway/Ingress load balancers are not deferring post-quantum TLS. Why: it is on by default, but an SSL policy with `post-quantum-key-exchange: DEFERRED` turns it off until October 2027.
- Prefer Cloud KMS-backed application-layer Secrets encryption. Binary Authorization PKIX attestors accept `ML_DSA_65` (v1 API `SignatureAlgorithm`, checked 2026-12-05), so plan ML-DSA KMS keys for attestors once your signing tooling produces them.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. See the `kubernetes` skill's PQC section for Go inheritance, etcd, and verification detail.

## Reference Files

- `references/architecture.md` -- Autopilot internals, Standard mode details, Config Sync architecture, Policy Controller migration, multi-cluster networking, storage, security model. Read for architecture and design questions.
- `references/encryption.md` -- Storage and transport encryption baseline, PQ status, actions, vendor sources. Read for encryption-at-rest, TLS/mTLS, or quantum-safe questions.
