# Rancher Architecture Reference

Deep technical detail on Rancher management architecture, distributions, Fleet, and Harvester.

---

## Management Cluster Architecture

### Rancher Server Components

Rancher runs as a Helm-deployed application on a dedicated Kubernetes cluster:

```
Rancher Management Cluster (RKE2 recommended)
  │
  ├── rancher Deployment (3 replicas for HA)
  │     ├── Authentication handler (OAuth, SAML, LDAP proxy)
  │     ├── API server (Rancher API, wraps Kubernetes API)
  │     ├── Cluster controller (manages downstream cluster agents)
  │     ├── Project controller (namespace grouping, RBAC propagation)
  │     └── App catalog controller (Helm chart deployment)
  │
  ├── Fleet controller (fleet-controller namespace)
  │     ├── GitRepo controller (watches Git repositories)
  │     ├── Bundle controller (generates Bundles from GitRepos)
  │     └── BundleDeployment controller (deploys to target clusters)
  │
  ├── Ingress or Gateway (Traefik by default on new RKE2/K3s)
  │     └── TLS termination for Rancher UI/API
  │
  └── cert-manager (certificate management for Rancher)
```

### Installation Options

```bash
# Install Rancher via Helm
# cert-manager must be installed first
helm repo add rancher-stable https://releases.rancher.com/server-charts/stable
helm install rancher rancher-stable/rancher \
  --namespace cattle-system \
  --create-namespace \
  --set hostname=rancher.example.com \
  --set bootstrapPassword=<strong-password> \
  --set replicas=3 \
  --set ingress.tls.source=letsEncrypt \
  --set letsEncrypt.email=admin@example.com \
  --set letsEncrypt.ingress.class=traefik
```

Repositories: `rancher-stable` (production), `rancher-latest` (newest features). From 2.16 the chart runs the `rancher/rancher-server` image (single-node Docker installs still use `rancher/rancher`); update air-gap mirrors and image overrides.

**TLS options**:
- Let's Encrypt (automatic certificate management)
- Rancher-generated self-signed (development only)
- Bring your own certificate (production)
- External load balancer TLS termination

### Downstream Cluster Communication

```
Downstream Cluster
  └── cattle-system namespace
        └── cattle-cluster-agent (Deployment)
              ├── WebSocket connection TO Rancher server (outbound only)
              ├── Proxies kubectl/API requests from Rancher to downstream API server
              └── Reports cluster status

Nodes of Rancher-provisioned RKE2/K3s clusters also run rancher-system-agent
(upgrades, etcd snapshots and restores).
```

**Key design**: agents connect outbound to Rancher. No inbound ports needed on downstream clusters. This simplifies firewall rules and works across NAT boundaries.

**Connection resilience**: if the Rancher server is unavailable, downstream clusters continue to operate independently. Agents reconnect automatically when Rancher is available again.

---

## RKE2 Architecture

### Component Layout

```
RKE2 Server Node
  ├── rke2 binary → manages all components
  ├── containerd → container runtime
  ├── kubelet → node agent
  ├── kube-apiserver → API server (embedded)
  ├── kube-controller-manager → controller manager (embedded)
  ├── kube-scheduler → scheduler (embedded)
  ├── etcd → embedded etcd cluster member
  ├── kube-proxy → service networking (or Cilium eBPF replacement)
  └── CNI plugin → Canal (default), Calico, Cilium, or Flannel

RKE2 Agent Node
  ├── rke2 binary
  ├── containerd
  ├── kubelet
  ├── kube-proxy (or Cilium)
  └── CNI plugin
```

### CIS Hardening

RKE2 with `profile: cis`:

| Area | RKE2 Implementation |
|---|---|
| API server audit logging | Hardened `--audit-log-*` flags and a default policy that logs nothing until you raise `level` |
| Secrets encryption at rest | On (AES-CBC by default; `secretbox` selectable) |
| Pod Security Admission | `restricted` enforced, except `kube-system`, `compliance-operator-system`, `tigera-operator` |
| Network policies | Restrictive policies in `kube-system`, `kube-public`, `default` |
| etcd | Runs as the `etcd` user |

Manual steps remain: create the `etcd` user, apply the CIS sysctl file, and set `automountServiceAccountToken: false` on `default` service accounts. CIS Self-Assessment v2.0 covers RKE2 v1.35+.

### etcd Management

```bash
# Snapshot (automatic via config or manual)
rke2 etcd-snapshot save --name manual-backup

# List snapshots
rke2 etcd-snapshot list

# Restore
rke2 server --cluster-reset --cluster-reset-restore-path=/var/lib/rancher/rke2/server/db/snapshots/<snapshot>
```

**S3 backup**: RKE2 can automatically push etcd snapshots to S3:
```yaml
# /etc/rancher/rke2/config.yaml
etcd-snapshot-schedule-cron: "0 */6 * * *"
etcd-snapshot-retention: 10
etcd-s3: true
etcd-s3-bucket: my-rke2-backups
etcd-s3-region: us-east-1
etcd-s3-access-key: AKIAIOSFODNN7EXAMPLE
etcd-s3-secret-key: wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY
```

### Certificate Rotation

RKE2 automatically rotates certificates:
- Client and server certificates last 365 days; those within 120 days of expiry renew when RKE2 restarts
- Force new certificates and keys: `rke2 certificate rotate`
- Custom CA: provide your own CA during initial setup

---

## K3s Architecture

### Lightweight Design

```
K3s Server
  ├── k3s binary (single binary, <100 MB)
  │     ├── containerd (embedded)
  │     ├── kube-apiserver
  │     ├── kube-controller-manager
  │     ├── kube-scheduler
  │     ├── kubelet
  │     └── kube-proxy
  ├── SQLite (default, single-server) or embedded etcd (HA)
  └── Built-in add-ons:
        ├── Flannel (CNI)
        ├── CoreDNS
        ├── Traefik (ingress)
        ├── local-path-provisioner (storage)
        ├── metrics-server
        └── ServiceLB (formerly Klipper LB)
```

### Disable Built-in Components

```bash
# Disable Traefik (use your own ingress)
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable traefik" sh -

# Disable ServiceLB (use MetalLB instead)
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable servicelb" sh -

# Disable Flannel (use Cilium or Calico)
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--flannel-backend=none --disable-network-policy" sh -
```

### Edge Deployment Patterns

**Single-node edge**:
```bash
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--disable traefik" sh -
```

**HA edge** (3 nodes with embedded etcd):
```bash
# Node 1
curl -sfL https://get.k3s.io | K3S_TOKEN=mysecret sh -s - server --cluster-init

# Node 2, 3
curl -sfL https://get.k3s.io | K3S_TOKEN=mysecret sh -s - server --server https://node1:6443
```

**Air-gapped installation**:
```bash
# Pre-stage images
mkdir -p /var/lib/rancher/k3s/agent/images/
cp k3s-airgap-images-amd64.tar.gz /var/lib/rancher/k3s/agent/images/

# Install with pre-staged binary
INSTALL_K3S_SKIP_DOWNLOAD=true ./install.sh
```

---

## Fleet Architecture

### Reconciliation Flow

```
GitRepo (user-defined)
    ↓ Git polling (every pollingInterval, default 15s) or webhook
Fleet Controller
    ↓ Parse paths (Helm charts, Kustomize, raw YAML)
Bundle (auto-generated per path)
    ↓ Match targets (clusterSelector, clusterGroup)
BundleDeployment (one per Bundle × target cluster)
    ↓ Fleet agent on target cluster
Helm install/upgrade (or kubectl apply for raw YAML)
```

### Bundle Processing

Fleet processes Git repository contents in this order:
1. Look for `fleet.yaml` in each path
2. If `Chart.yaml` exists → treat as Helm chart
3. If `kustomization.yaml` exists → treat as Kustomize
4. Otherwise → treat as raw YAML manifests

**fleet.yaml** is optional. Without it, Fleet uses defaults (auto-detected format, default namespace).

### Multi-Cluster Targeting

```yaml
# Target by cluster labels
targets:
- name: production
  clusterSelector:
    matchLabels:
      env: production
    matchExpressions:
    - key: region
      operator: In
      values: ["us-east-1", "us-west-2"]

# Target by cluster group
targets:
- name: us-clusters
  clusterGroup: us-regions

# Target all clusters
targets:
- name: everywhere
  clusterSelector: {}
```

### Fleet Drift Detection

Fleet monitors deployed resources for drift:
- If a resource is modified outside Fleet (e.g., kubectl edit), Fleet detects the change
- Fleet can auto-remediate by re-applying the expected state
- Or report the drift without remediation (configurable)

```yaml
# fleet.yaml
correctDrift:
  enabled: true        # auto-remediate drift
  force: false          # force apply (overwrite conflicts)
  keepFailHistory: true
```

---

## Harvester Architecture

### Components

```
Harvester Cluster
  ├── RKE2 (Kubernetes layer)
  ├── KubeVirt (VM workload API)
  │     ├── virt-controller (watches VirtualMachine CRs)
  │     ├── virt-handler (DaemonSet, manages VMs on each node)
  │     └── virt-launcher (per-VM pod, runs QEMU/KVM)
  ├── Longhorn (distributed block storage)
  │     ├── Replicated volumes across nodes
  │     ├── Snapshots and backups (S3/NFS)
  │     └── Volume encryption
  ├── Multus CNI (multi-network for VMs)
  │     └── VLAN, bridge, SR-IOV network attachments
  └── Harvester Controller
        ├── VM lifecycle management
        ├── VM template management
        ├── Network management
        └── Rancher integration (nested K8s provisioning)
```

### VM Management

```yaml
# VM template: the template and its versions are separate resources
apiVersion: harvesterhci.io/v1beta1
kind: VirtualMachineTemplate
metadata:
  name: ubuntu-template
  namespace: default
spec:
  description: Ubuntu template
---
apiVersion: harvesterhci.io/v1beta1
kind: VirtualMachineTemplateVersion
metadata:
  name: ubuntu-template-v1
  namespace: default
spec:
  templateId: default/ubuntu-template
  vm:
    spec:
      runStrategy: RerunOnFailure
      template:
        spec:
          domain:
            cpu:
              cores: 2
            memory:
              guest: 4Gi
            devices:
              disks:
              - name: rootdisk
                disk:
                  bus: virtio
              interfaces:
              - name: default
                masquerade: {}
          volumes:
          - name: rootdisk
            persistentVolumeClaim:
              claimName: ubuntu-rootdisk
          networks:
          - name: default
            pod: {}
```

### Storage Architecture (Longhorn)

Longhorn provides distributed block storage for Harvester:

```
Volume (requested by VM or PVC)
  ├── Engine (iSCSI target, runs on the node where the volume is attached)
  └── Replicas (data copies, distributed across nodes)
       ├── Replica 1 (Node A)
       ├── Replica 2 (Node B)
       └── Replica 3 (Node C)
```

**Features**: automatic replica rebuilding, scheduled snapshots, backup to S3/NFS, volume encryption, clone.

### Nested Kubernetes on Harvester

Rancher can provision RKE2/K3s clusters using Harvester VMs as infrastructure:

```
Rancher → Provisioning v2 → Harvester Node Driver → Create VMs → Install RKE2/K3s
```

This enables a fully integrated stack: bare metal → Harvester → VMs → Kubernetes clusters, all managed from Rancher.

---

## Authentication Integration

### SAML (AD FS, Okta, Ping, Keycloak, Shibboleth, generic)

```
User → Rancher login page → Redirect to IdP → SAML assertion → Rancher validates → Session created
```

2.16 adds a configurable generic SAML provider and lets several identity providers be enabled at once.

### LDAP/Active Directory

```
User → Rancher login → Rancher queries LDAP server → Validates credentials → Maps groups to Rancher roles
```

Configuration:
- Service account DN for LDAP binding
- User search base and filter
- Group search base and filter
- Group-to-role mappings (AD group "k8s-admins" → Rancher "Cluster Owner")

### OIDC

```
User → Rancher login → Redirect to OIDC provider → Authorization code flow → Token exchange → Session
```

Built-in options include Keycloak (OIDC), Amazon Cognito, Entra ID (Azure AD), and generic OIDC. GitHub, GitHub App, Google, and FreeIPA have their own providers.

---

## Compliance Scanning

The `rancher-compliance` app runs CIS, STIG, or BSI style benchmarks with kube-bench on RKE2, K3s, and hosted clusters:

```bash
# Rancher UI: install the compliance app, then run a scan on the cluster
# Available profiles depend on the chart version
```

Scan results show pass, fail (with remediation), skip, and not applicable. Scans can run on a schedule.

---

## Sizing and Performance

### Rancher Server

Size the management cluster per the table in SKILL.md (150/1500 clusters/nodes at 4 vCPU, 16 GB per node, up to 500/5000 at 16 vCPU, 64 GB). Use SSDs for etcd.

### RKE2 Server Nodes

Minimum 2 CPU (4 recommended). Vendor test guidance:

| Server CPU | Server RAM | Agents |
|---|---|---|
| 2 | 4 GB | 0-225 |
| 4 | 8 GB | 226-450 |

See https://docs.rke2.io/install/requirements for larger sizes.

### K3s

| Node | Minimum |
|---|---|
| Server | 2 cores, 2 GB RAM |
| Agent | 1 core, 512 MB RAM |
