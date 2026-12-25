---
name: rancher
description: "Expert coverage of SUSE Rancher multi-cluster Kubernetes management: RKE2, K3s, Fleet GitOps, Harvester HCI, multi-cluster RBAC, and Provisioning v2. Use for \"Rancher\", \"RKE2\", \"K3s\", \"Fleet GitOps\", \"Harvester\", \"multi-cluster management\", \"cattle.io\", \"SUSE Kubernetes\"."
license: MIT
---

# SUSE Rancher

This skill covers SUSE Rancher, the multi-cluster Kubernetes management platform, including:

- Rancher server architecture (management cluster, downstream clusters)
- RKE2 (enterprise-grade Kubernetes distribution, CIS hardened)
- K3s (lightweight Kubernetes for edge and IoT)
- Fleet GitOps (multi-cluster continuous delivery)
- Harvester HCI (hyperconverged infrastructure on Kubernetes)
- Provisioning v2 (CAPI-based cluster lifecycle management)
- Multi-cluster RBAC and project-based multi-tenancy
- Authentication integration (AD, LDAP, SAML, OIDC)
- Monitoring and alerting (per-cluster Prometheus/Grafana stacks)
- Compliance (CIS) scanning

## Releases and Support (as of 2026-12)

| Component | Latest | Notes |
|---|---|---|
| Rancher | 2.16.0 (2026-11-30); also 2.15.5, 2.14.9 | Product name for the supported offering: SUSE Rancher Prime |
| RKE2 / K3s | v1.37.4+rke2r1 / v1.37.4+k3s1 | 1.37 lines: end of maintenance 2027-08-28, end of life 2028-02-28 |
| Fleet | 0.17.1 | Rancher 2.16.0 bundles 0.17.0 |
| Harvester (SUSE Virtualization) | 1.9.1 | Ships RKE2 v1.36.6 |
| Longhorn (SUSE Storage) | 1.13.1 | |

| Rancher | Highest local-cluster Kubernetes (chart `kubeVersion`) | Bundled Fleet |
|---|---|---|
| 2.16 | 1.37 (supports 1.35-1.37; 1.34 removed) | 0.17 |
| 2.15 | 1.36 | 0.16 |
| 2.14 | 1.35 | 0.15 |

- Upstream Kubernetes 1.38 is not supported by Rancher 2.16.
- Check the exact certified versions in the SUSE support matrix before installing or upgrading. Later patches of older minors can be Prime-only.
- RKE1 reached end of life on 2025-07-31. Rancher 2.12+ cannot provision or manage RKE1 clusters; replatform to RKE2 first.
- NeuVector is sold as SUSE Security.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for management cluster, RKE2, K3s, Fleet, Harvester
   - **Cluster provisioning** -- RKE2/K3s provisioning via Rancher, imported clusters, cloud-hosted clusters
   - **GitOps** -- Fleet configuration, GitRepo, BundleDeployment, multi-cluster targeting
   - **Multi-cluster** -- RBAC, Projects, cluster grouping, centralized monitoring
   - **Troubleshooting** -- Agent connectivity, cluster import issues, Fleet sync failures

2. **Identify context** -- Which distribution (RKE2, K3s, imported EKS/AKS/GKE)? On-prem or cloud? How many clusters? Ask if unclear.

3. **Load context** -- Read the reference file for deep technical detail.

4. **Apply** -- Provide Rancher UI paths, kubectl/Fleet YAML, RKE2/K3s CLI commands as appropriate.

5. **Validate** -- Suggest Rancher UI cluster status, `kubectl get clusters.management.cattle.io`, Fleet bundle status.

## Rancher Architecture Overview

```
Rancher Management Cluster (RKE2 or K3s)
  ├── Rancher Server (Helm chart deployment)
  │     ├── Authentication (AD, LDAP, SAML, OIDC, GitHub, Google)
  │     ├── RBAC (global roles, cluster roles, project roles)
  │     ├── Cluster management (provision, import, monitor)
  │     └── App catalog (Helm charts, Fleet GitOps)
  ├── Fleet Controller
  │     ├── GitRepo watchers
  │     └── BundleDeployment reconcilers
  └── Agents (on each managed cluster)
        ├── cattle-cluster-agent (Deployment in cattle-system)
        └── rancher-system-agent (service on each node of Rancher-provisioned RKE2/K3s clusters)
```

**Communication model**: downstream clusters run a Rancher agent that connects outbound to the Rancher server via WebSocket. No inbound firewall rules needed on downstream clusters.

## Kubernetes Distributions

### RKE2

Enterprise-grade Kubernetes distribution, with FIPS 140-2 builds and hardened defaults:

```bash
# Install RKE2 server (control plane)
curl -sfL https://get.rke2.io | sh -
systemctl enable rke2-server
systemctl start rke2-server

# Get kubeconfig
export KUBECONFIG=/etc/rancher/rke2/rke2.yaml

# Install RKE2 agent (worker)
curl -sfL https://get.rke2.io | INSTALL_RKE2_TYPE="agent" sh -
# Configure /etc/rancher/rke2/config.yaml:
# server: https://<server-ip>:9345
# token: <node-token>
systemctl enable rke2-agent
systemctl start rke2-agent
```

**RKE2 features**:
- Built-in etcd (embedded, no external dependency)
- Hardened by default; `profile: cis` adds the remaining CIS controls (host changes are manual)
- FIPS 140-2 validated cryptographic modules
- Canal CNI (Flannel between nodes, Calico for policy) by default; Calico, Cilium, and Flannel also bundled
- Traefik ingress controller by default for new clusters from v1.36 (ingress-nginx is retired)
- containerd runtime
- API server audit logging configured by `profile: cis`
- Automatic certificate rotation

**Configuration** (`/etc/rancher/rke2/config.yaml`):
```yaml
token: my-shared-secret
tls-san:
  - my-cluster.example.com
  - 10.0.0.10
cni: cilium                          # canal (default), calico, cilium
profile: cis                         # CIS hardening profile
etcd-snapshot-schedule-cron: "0 */6 * * *"
etcd-snapshot-retention: 10
node-taint:
  - "CriticalAddonsOnly=true:NoExecute"   # for control plane nodes
```

### K3s

Lightweight Kubernetes for edge, IoT, and development:

```bash
# Install K3s server
curl -sfL https://get.k3s.io | sh -

# Install K3s agent
curl -sfL https://get.k3s.io | K3S_URL=https://<server>:6443 K3S_TOKEN=<token> sh -

# Get kubeconfig
export KUBECONFIG=/etc/rancher/k3s/k3s.yaml
```

**K3s features**:
- Single binary (<100 MB), runs on ARM and x86_64
- Embedded SQLite (single server) or embedded etcd (HA)
- External datastore support: MySQL, PostgreSQL, etcd
- Built-in: containerd, Flannel, CoreDNS, Traefik ingress, local-path-provisioner, metrics-server
- Fully CNCF conformant
- Suitable for Raspberry Pi to production edge

**HA K3s** (embedded etcd):
```bash
# First server
curl -sfL https://get.k3s.io | K3S_TOKEN=mysecret sh -s - server --cluster-init

# Additional servers
curl -sfL https://get.k3s.io | K3S_TOKEN=mysecret sh -s - server \
  --server https://<first-server>:6443
```

**K3s vs RKE2**:

| Aspect | K3s | RKE2 |
|--------|-----|------|
| Target | Edge, IoT, dev | Enterprise production |
| Default CNI | Flannel | Canal |
| CIS hardening | Manual | `profile: cis` |
| FIPS 140-2 build | No | Yes |
| Default storage | SQLite | etcd |
| Ingress | Traefik | Traefik (new clusters, v1.36+) |

### Ingress-nginx migration (RKE2)

Upstream ingress-nginx was retired in March 2026. Always migrate before upgrading:

| RKE2 | ingress-nginx | What to do |
|---|---|---|
| v1.36 | Deprecated; Traefik is the default for new clusters | Start the migration |
| v1.37 | Not available to new clusters; existing clusters run dual-ingress or Traefik only | Before upgrading, at minimum enable Traefik alongside nginx, or the cluster fails to start |
| v1.38 | Removed | Upgrade fails for clusters still on nginx |

Set `ingress-controller: traefik` (or `ingress-nginx,traefik` during migration; the first value is the default class). SUSE Rancher Prime LTS customers get ingress-nginx support through December 2027. See https://docs.rke2.io/reference/ingress_migration.

### Upgrade order

1. Back up Rancher (`rancher-backup`) and snapshot etcd.
2. Upgrade Rancher from the latest patch of the current minor to the latest patch of the next minor. Never skip minors.
3. Keep the local cluster's Kubernetes version inside the range of both the current and target Rancher.
4. Upgrade downstream clusters one Kubernetes minor at a time: server nodes first, one at a time, then agents.

## Fleet GitOps

Fleet is Rancher's built-in GitOps engine for deploying to multiple clusters simultaneously:

### GitRepo

```yaml
apiVersion: fleet.cattle.io/v1alpha1
kind: GitRepo
metadata:
  name: myapp-config
  namespace: fleet-default
spec:
  repo: https://github.com/myorg/fleet-config
  branch: main
  paths:
  - apps/myapp
  targets:
  - name: production
    clusterSelector:
      matchLabels:
        env: production
  - name: staging
    clusterSelector:
      matchLabels:
        env: staging
  pollingInterval: 30s
```

### fleet.yaml

Per-directory configuration for Fleet:

```yaml
# fleet.yaml in the Git repository
defaultNamespace: production
helm:
  chart: ./charts/myapp
  releaseName: myapp
  values:
    replicaCount: 3
    image:
      tag: v2.0
  valuesFiles:
  - values-common.yaml
targetCustomizations:
- name: production
  clusterSelector:
    matchLabels:
      env: production
  helm:
    values:
      replicaCount: 5
      resources:
        requests:
          cpu: "500m"
          memory: "512Mi"
- name: staging
  clusterSelector:
    matchLabels:
      env: staging
  helm:
    values:
      replicaCount: 1
```

### Fleet Concepts

| Resource | Purpose |
|----------|---------|
| GitRepo | Defines a Git repository Fleet monitors |
| Bundle | Generated by Fleet from GitRepo content |
| BundleDeployment | Bundle applied to a specific cluster |
| Cluster | Represents a managed cluster (auto-created by Rancher) |
| ClusterGroup | Logical grouping of clusters for targeting |
| HelmOp | Deploys a chart from a Helm repository or OCI registry without Git |

```yaml
apiVersion: fleet.cattle.io/v1alpha1
kind: HelmOp
metadata:
  name: myapp
  namespace: fleet-default
spec:
  helm:
    repo: https://charts.example.com
    chart: myapp
    version: "1.2.x"
  namespace: production
  targets:
  - clusterSelector:
      matchLabels:
        env: production
```

### Fleet at Scale

Fleet is designed for hundreds to thousands of clusters:
- Batch deployments with configurable parallelism
- Drift detection and auto-remediation
- Per-cluster customization via `targetCustomizations`
- Support for Helm charts, Kustomize, and raw YAML
- OCI registry support for chart sources

## Cluster Provisioning (v2)

Provisioning v2 uses Cluster API (CAPI) under the hood:

```yaml
apiVersion: provisioning.cattle.io/v1
kind: Cluster
metadata:
  name: prod-rke2
  namespace: fleet-default
spec:
  kubernetesVersion: v1.37.x+rke2r1
  cloudCredentialSecretName: cattle-global-data:cc-xxxxx
  rkeConfig:
    machineGlobalConfig:
      cni: cilium
      profile: cis
    machinePools:
    - name: control-plane
      controlPlaneRole: true
      etcdRole: true
      quantity: 3
      machineConfigRef:
        kind: VmwarevsphereConfig
        name: cp-config
    - name: workers
      workerRole: true
      quantity: 5
      machineConfigRef:
        kind: VmwarevsphereConfig
        name: worker-config
```

**Infrastructure providers**: vSphere, AWS, Azure, Google, DigitalOcean, Harvester, Linode (node driver disabled by default on new 2.16 installs).

## Multi-Cluster RBAC

### Role Hierarchy

```
Global Roles (cluster-independent)
  ├── Admin (full access to everything)
  ├── Standard User (create clusters, manage own resources)
  └── User-Base (login only)

Cluster Roles (per-cluster)
  ├── Cluster Owner
  ├── Cluster Member
  └── Custom roles

Project Roles (per-project within a cluster)
  ├── Project Owner
  ├── Project Member
  ├── Read Only
  └── Custom roles
```

**Projects**: Rancher's concept for grouping namespaces within a cluster. Projects provide:
- Shared RBAC (one role binding applies to all namespaces in the project)
- Resource quotas (project-level resource limits)
- Network isolation (project-level NetworkPolicy)

## Monitoring

Rancher deploys per-cluster monitoring stacks via the Monitoring app (`rancher-monitoring` Helm chart). Install it from **Apps > Charts** on each cluster.

Components deployed:
- Prometheus (metrics collection)
- Grafana (dashboards)
- Alertmanager (alert routing)
- Node Exporter (node metrics)
- kube-state-metrics (K8s object metrics)

Pre-built dashboards for: cluster overview, node metrics, workload metrics, etcd, API server.

## Harvester HCI

Hyperconverged infrastructure built on Kubernetes, sold by SUSE as SUSE Virtualization:

```
Harvester Cluster (RKE2 on SUSE Linux Micro)
  ├── KubeVirt (VM management as K8s resources)
  ├── Longhorn (distributed block storage)
  ├── Multus (multi-network support for VMs)
  └── Rancher integration (provision K8s clusters on Harvester VMs)
```

**Use case**: replace VMware vSphere with an open-source HCI platform that manages both VMs and containers from a single Kubernetes-based control plane.

```yaml
# VM in Harvester
apiVersion: kubevirt.io/v1
kind: VirtualMachine
metadata:
  name: ubuntu-vm
spec:
  runStrategy: RerunOnFailure
  template:
    spec:
      domain:
        resources:
          requests:
            memory: 4Gi
            cpu: "2"
        devices:
          disks:
          - name: rootdisk
            disk:
              bus: virtio
          interfaces:
          - name: default
            masquerade: {}
      networks:
      - name: default
        pod: {}
      volumes:
      - name: rootdisk
        persistentVolumeClaim:
          claimName: ubuntu-rootdisk
```

## Common Patterns

### Management Cluster Sizing

Per node of an HA RKE2 management cluster (vendor minimums):

| Size | Max clusters | Max nodes | vCPUs | RAM |
|---|---|---|---|---|
| Small | 150 | 1500 | 4 | 16 GB |
| Medium | 300 | 3000 | 8 | 32 GB |
| Large | 500 | 5000 | 16 | 64 GB |

**Recommendation**: run Rancher server on a dedicated RKE2 cluster with 3 server nodes for HA.

### Edge Deployment Pattern

```
Central Rancher Server
    ↓ (Fleet GitOps)
Edge K3s clusters (100s-1000s)
    ├── Connected mode: agent maintains WebSocket connection
    └── Disconnected periods: deployed workloads keep running; changes apply when the agent reconnects
```

## Official Vendor Sources
Cite and fetch only these domains for Rancher, RKE2 and K3s; anything else needs owner vetting.
- Vendor: SUSE (Rancher, RKE2, K3s, Fleet)
- Domains: `ranchermanager.docs.rancher.com`, `docs.rke2.io`, `docs.k3s.io`, `fleet.rancher.io`, `documentation.suse.com`, `suse.com`, `docs.harvesterhci.io`, `github.com/rancher`, `github.com/k3s-io`, `github.com/harvester`, `github.com/longhorn`
- Key pages: https://docs.rke2.io/security/secrets_encryption, https://docs.rke2.io/security/fips_support, https://docs.k3s.io/security/secrets-encryption

## Post-Quantum Cryptography (PQC)

As of 2026-12, SUSE has published no Rancher/RKE2/K3s PQC documentation. Non-FIPS RKE2/K3s v1.33+ inherit Kubernetes' Go 1.24 default of hybrid `X25519MLKEM768`. FIPS-mode RKE2 should be assumed classical-only [UNVERIFIED], and no ML-DSA certificates are supported.

- Always verify each hop (Rancher ingress, agent tunnel to the Rancher server, apiserver 6443, RKE2 supervisor 9345) with OpenSSL 3.5+ `s_client -groups X25519MLKEM768`. Why: each hop terminates TLS separately.
- Always enable Secrets encryption and encrypt etcd snapshots. Why: etcd links may still be classical, and backups are prime harvest-now-decrypt-later targets.
- Never assume FIPS mode and PQC coexist. Decide which compliance goal wins per cluster.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, TLS 1.3 config, verification, and CA rotation.

## Version-specific guidance

| Version | Read |
|---|---|
| Rancher 2.16 | `references/versions/2.16.md` |

## Reference Files

- `references/versions/2.16.md` -- Rancher 2.16 changes, removals, and upgrade notes. Read before upgrading to 2.16.

- `references/encryption.md` -- Storage (etcd/Secrets/registry) and transport (TLS/mTLS) encryption defaults, PQ status, actions, sources. Read for encryption-at-rest, TLS or key-management questions.
- `references/pqc-security.md` -- Post-quantum TLS status across Rancher, RKE2, K3s, and Fleet, FIPS caveat, verification. Read for PQC/quantum-safe questions.
- `references/architecture.md` -- Multi-cluster management internals, RKE2/K3s architecture, Fleet engine details, Harvester deep dive, authentication integration, compliance scanning. Read for architecture and design questions.
