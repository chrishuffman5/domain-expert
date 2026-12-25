# Google GKE Architecture Reference

Deep technical detail on GKE Autopilot, Standard mode, fleet features, networking, and security.

---

## Cluster Architecture

### Control Plane

GKE runs the Kubernetes control plane as a managed service:
- Regional clusters: control plane replicated across 3 zones (recommended for production)
- Zonal clusters: single control plane instance (lower cost, lower availability)
- Control plane version: managed by GKE release channels (Rapid, Regular, Stable, Extended)

**Release channels** (as of 2026-12):
| Channel | Description |
|---------|-------------|
| Rapid | Newest versions first; versions offered only here are outside the SLA |
| Regular | Default; receives a minor after Rapid |
| Stable | Receives a minor after Regular |
| Extended | Same cadence as Regular, keeps a minor up to 24 months (14 standard + about 10 extended) |
| No channel | Deprecated; removed 2027-06-14, clusters move to Stable |

### Node Architecture

**Container-Optimized OS (COS)**: default node OS, always used by Autopilot. All node images use containerd (`cos_containerd`, `ubuntu_containerd`, `windows_ltsc_containerd`). cgroup v1 mode is deprecated since 1.31; migrate to cgroup v2.
It is minimal, hardened, auto-updated by Google. Read-only root filesystem, no SSH by default.

**Ubuntu**: alternative for workloads requiring custom kernel modules or specific packages.

**Windows Server**: for Windows containers (separate node pool).

```bash
# Node pool with specific image type
gcloud container node-pools create workers \
  --cluster=prod-cluster \
  --machine-type=e2-standard-8 \
  --image-type=COS_CONTAINERD \
  --num-nodes=3 \
  --enable-autoscaling --min-nodes=1 --max-nodes=20
```

---

## Autopilot Architecture

### How Autopilot Works

```
1. User creates pod with resource requests
2. GKE Autopilot scheduler evaluates resource requirements
3. Autopilot provisions (or reuses) a node matching the requirements
4. Pod is scheduled to the node
5. When pod is deleted and node is empty, node is automatically removed
```

**Key architectural decisions**:
- Nodes are fully managed -- users cannot SSH, modify kubelet, or install custom software
- Default admission: all Baseline rules (with usability changes) plus many Restricted ones; apply Pod Security Admission per namespace for full Restricted
- System workloads (kube-system) are isolated on dedicated nodes
- Burst-to-node: pods can use more resources than requested (up to node capacity)

### Autopilot Pricing

General-purpose Pods are billed per resource request (vCPU, memory, ephemeral storage) in one-second increments, plus the cluster management fee. Check the pricing page for hardware-specific classes and accelerators. Committed Use Discounts apply.

Default requests for general-purpose, Balanced and Scale-Out: 0.5 vCPU, 2 GiB memory, 1 GiB ephemeral storage. Performance and GPU Pods get no CPU/memory default.

### Autopilot Limitations

- Privileged containers and host namespaces blocked (verified partner workloads excepted)
- hostPath: write access blocked; read-only access to `/var/log` allowed
- No SSH to nodes
- Mutating webhooks skip managed namespaces such as `kube-system`; webhooks on some cluster resources (for example nodes) are rejected
- gVisor is available through GKE Sandbox

---

## Networking Architecture

### VPC-Native Clusters

VPC-native (alias IP) is the recommended and default mode for new clusters:

```
Node IP: from node subnet (primary range)
Pod IPs: from pod subnet (secondary range, alias IPs)
Service IPs: from service subnet (secondary range)
```

**IP planning**:
```bash
gcloud container clusters create prod-cluster \
  --network=my-vpc \
  --subnetwork=my-subnet \
  --enable-ip-alias \
  --cluster-secondary-range-name=pods \
  --services-secondary-range-name=services
# Example sizing: pods /14 (262,144 IPs), services /20 (4,096 IPs)
```

### Dataplane V2 (Cilium) Deep Dive

GKE Dataplane V2 uses Cilium as the networking dataplane:

**Architecture**:
```
Pod → eBPF program (attached to veth) → Cilium agent → eBPF maps
                                                          ↓
                                                   Service resolution
                                                   NetworkPolicy enforcement
                                                   Load balancing (DNAT)
                                                          ↓
                                                   Destination pod/node
```

**Features**:
- **kube-proxy replacement**: service load balancing entirely in eBPF (faster, fewer iptables rules)
- **NetworkPolicy logging**: log allowed and denied connections with source/destination pod identity
- **FQDN policy**: control egress by DNS name (e.g., allow `*.googleapis.com`)
- **Observability**: Dataplane V2 metrics and flow observability

Logging is configured with the cluster's `NetworkLogging` object, not a gcloud flag. FQDN policy needs `--enable-fqdn-network-policy` and uses `FQDNNetworkPolicy` (`networking.gke.io/v1alpha1`); on Standard, restart the `anetd` DaemonSet afterwards.

### Cloud NAT for Egress

GKE nodes (especially Autopilot) may not have external IPs. Use Cloud NAT for outbound internet access:

```bash
gcloud compute routers create nat-router --region=us-central1 --network=my-vpc
gcloud compute routers nats create nat-config \
  --router=nat-router \
  --region=us-central1 \
  --auto-allocate-nat-external-ips \
  --nat-all-subnet-ip-ranges
```

### Gateway API Implementation

GKE provides managed Gateway controllers:

| GatewayClass | Load Balancer Type |
|-------------|-------------------|
| `gke-l7-global-external-managed` | Global External Application LB |
| `gke-l7-regional-external-managed` | Regional External Application LB |
| `gke-l7-rilb` | Internal Application LB |
| `gke-l7-gxlb` | Classic Global External LB |
| `*-mc` variants | Multi-cluster: global, regional, classic external, internal (`gke-l7-rilb-mc`), cross-regional internal (`gke-l7-cross-regional-internal-managed-mc`) |

**Multi-cluster Gateway**: route traffic across clusters in different regions:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: global-gateway
spec:
  gatewayClassName: gke-l7-global-external-managed-mc
  listeners:
  - name: https
    port: 443
    protocol: HTTPS
    tls:
      certificateRefs:
      - name: my-cert
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: global-route
spec:
  parentRefs:
  - name: global-gateway
  rules:
  - backendRefs:
    - group: net.gke.io
      kind: ServiceImport       # references a multi-cluster service
      name: myapp
      port: 80
```

---

## Config Sync Architecture

### Sync Model

```
Git Repository (source of truth)
    ↓ (pull every 15s by default)
Config Sync Agent (runs in config-management-system namespace)
    ↓
Reconciliation Engine
    ├── Apply new/changed resources
    ├── Delete removed resources
    └── Detect and remediate drift
```

**Source types** (`spec.sourceType`):
- `git` (branch, tag, or commit)
- `oci` (images, for example in Artifact Registry)
- `helm` (Helm charts)

### Hierarchy

- **RootSync**: cluster-scoped. Manages cluster-level resources (namespaces, CRDs, ClusterRoles) and can manage resources in any namespace. Runs with cluster-admin privileges.
- **RepoSync**: namespace-scoped. Manages resources within a single namespace. Delegated to app teams with limited privileges.

**Multiple sources of truth**: use several RootSync and RepoSync objects for separation of concerns:
```
Platform team → RootSync (cluster infra, namespaces, policies)
Security team → RootSync (NetworkPolicies, PodSecurity, RBAC)
Team Alpha → RepoSync (team-alpha namespace apps and configs)
Team Beta → RepoSync (team-beta namespace apps and configs)
```

### Drift Detection

Config Sync watches for changes to managed resources. If someone modifies a resource via kubectl or the API, Config Sync detects the drift and remediates it within seconds.

**Stop managing an object**: add this annotation to its config file in the source of truth (not with `kubectl`, which Config Sync overrides):
```yaml
metadata:
  annotations:
    configmanagement.gke.io/managed: disabled
```

---

## Policy Controller Migration

Policy Controller (managed OPA Gatekeeper) is deprecated as of 2026-11-12, with end of support 2027-12-31; GKE 1.39+ does not support it. See SKILL.md for replacements.

1. Back up ConstraintTemplates, constraints, sync configs and mutators.
2. Port each constraint: ValidatingAdmissionPolicy with `validationActions: [Audit]` or `[Warn]` first, then `[Deny]`; Pod Security Admission for PSS bundles; self-managed Gatekeeper for referential or Rego policies; Binary Authorization instead of `K8sRequireBinAuthZ`.
3. Remove replaced constraints from the Git source and confirm they are gone from clusters.
4. Uninstall Policy Controller (with the ConfigManagement Operator, remove the `policyController` field).

---

## Storage Architecture

### Persistent Disk CSI

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: ssd-regional
provisioner: pd.csi.storage.gke.io
parameters:
  type: pd-ssd
  replication-type: regional-pd    # replicate across 2 zones
reclaimPolicy: Delete
allowVolumeExpansion: true
volumeBindingMode: WaitForFirstConsumer
```

**Disk types**:
- `pd-standard`: HDD, lowest cost
- `pd-balanced`: SSD, balanced price/performance
- `pd-ssd`: SSD, highest IOPS
- `pd-extreme`: highest IOPS and throughput (up to 120K IOPS)
- `hyperdisk-balanced`: next-gen, flexible IOPS/throughput/capacity

**Regional PD**: replicated across 2 zones. Enables StatefulSet failover across zones without data loss.

### Filestore CSI

Managed NFS (ReadWriteMany):

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: filestore-standard
provisioner: filestore.csi.storage.gke.io
parameters:
  tier: standard    # standard, premium, enterprise
  network: my-vpc
```

---

## Security Architecture

### Workload Identity Federation

```
1. KSA (Kubernetes ServiceAccount) annotated with GSA email
2. Pod starts with projected SA token
3. GKE metadata server intercepts token requests
4. Returns GCP credentials scoped to the bound GSA
5. App authenticates to GCP services as the GSA
```

**Metadata server**: GKE runs a per-node metadata server that intercepts requests to the GCE metadata endpoint (169.254.169.254). It returns workload identity tokens instead of node-level credentials.

### Binary Authorization

```yaml
# Attestor-based policy
defaultAdmissionRule:
  evaluationMode: REQUIRE_ATTESTATION
  enforcementMode: ENFORCED_BLOCK_AND_AUDIT_LOG
  requireAttestationsBy:
  - projects/PROJECT/attestors/build-attestor
  - projects/PROJECT/attestors/security-scan-attestor
```

**Flow**: CI/CD pipeline builds image → signs with attestor key → pushes to Artifact Registry → Binary Authorization validates signatures at deploy time → allows or blocks.

### VPC Service Controls

Restrict GKE API access to authorized VPCs:

```bash
gcloud access-context-manager perimeters create gke-perimeter \
  --resources=projects/PROJECT_NUMBER \
  --restricted-services=container.googleapis.com
```

Prevents data exfiltration by blocking GKE API calls from outside the perimeter.
