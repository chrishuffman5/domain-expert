---
name: orchestration
description: "Compares container orchestration platforms -- Kubernetes, managed Kubernetes (EKS, AKS, GKE), OpenShift, Rancher, and Helm -- to help pick or evaluate a platform. Use for \"orchestration\", \"Kubernetes vs\", \"which orchestrator\", \"managed Kubernetes\", \"container platform\", \"EKS or AKS or GKE\", \"cluster management\", \"orchestration comparison\", \"pick a platform\", \"container scheduling\". Do NOT use for implementation questions about a specific platform -- use the `kubernetes`, `helm`, `eks`, `aks`, `gke`, `openshift`, or `rancher` skill."
license: MIT
---

# Container Orchestration Overview

This skill covers container orchestration technology selection. Use it to determine which technology best matches a question, then read the matching skill below for implementation depth.

## Decision Matrix

| Signal | Skill |
|--------|----------|
| Kubernetes core (pods, deployments, services, RBAC, scheduling, networking) | `kubernetes` |
| Helm charts, templates, values, Helmfile, helm-secrets | `helm` |
| Amazon EKS, Karpenter on AWS, IRSA, Fargate, VPC CNI, EKS Anywhere | `eks` |
| Azure AKS, workload identity (Azure), Azure CNI, AKS Automatic | `aks` |
| Google GKE, Autopilot, Config Sync, ComputeClasses, fleets (formerly GKE Enterprise) | `gke` |
| OpenShift, OCP, OKD, Routes, SCC, BuildConfigs, OLM, ImageStreams | `openshift` |
| Rancher, RKE2, K3s, Fleet GitOps, Harvester, multi-cluster at scale | `rancher` |

## How to Route

1. **Extract technology signals** from the user's question -- product names, CLI tools, API resources, cloud provider context.
2. **Check for version specifics** -- if a Kubernetes version is mentioned (supported as of 2026-12: 1.35 through 1.38), read the `kubernetes` skill, which further points to the version-specific reference under its Version-specific guidance section.
3. **Comparison requests** -- if the user is comparing platforms, handle directly using the comparison framework below; no need to read a technology skill.
4. **Ambiguous requests** -- if the user says "Kubernetes" but the context is clearly EKS/AKS/GKE-specific (mentions AWS resources, Azure networking, GCP billing), read the matching managed-provider skill.

## Orchestration Fundamentals

Load `references/concepts.md` when the user needs foundational understanding of orchestration patterns that apply across all platforms.

## Platform Comparison Framework

Use this when users ask "which platform should I use" or "X vs Y":

### Self-Managed Kubernetes

**When to choose**: Full control over control plane. Air-gapped or highly regulated environments. Avoidance of cloud vendor lock-in. Custom control plane configurations (non-standard admission controllers, custom schedulers).

**Trade-offs**: You own upgrades, etcd backups, HA, certificate rotation. Significant operational burden. Requires dedicated platform team.

**Distributions**: kubeadm (upstream), RKE2 (CIS-hardened), K3s (lightweight/edge).

### Managed Kubernetes (EKS, AKS, GKE)

**When to choose**: Cloud-native workloads. Desire to offload control plane operations. Integration with cloud provider IAM, networking, storage, and observability. Team prefers to focus on applications over infrastructure.

Versions, prices and SLAs as of 2026-12; recheck in the provider skill before quoting.

| Dimension | EKS | AKS | GKE |
|-----------|-----|-----|-----|
| Kubernetes versions in standard support | 1.35-1.37 | 1.35-1.37 (default 1.36) | 1.34-1.37 (Regular channel default 1.36) |
| Longer support | Extended: 12 more months | LTS: 2 years total, Premium tier | Extended channel: up to 24 months total |
| Control plane SLA | 99.95% (99.99% with Provisioned Control Plane) | 99.95% with availability zones, 99.9% without; Free tier: none | 99.95% (regional, Autopilot), 99.5% (zonal) |
| Node autoscaling | Auto Mode, Karpenter or CA | NAP (Karpenter-based) or CA | Node pool auto-creation with ComputeClasses, or CA |
| Serverless pods | Fargate | Virtual Nodes (ACI) | Autopilot mode |
| IAM integration | Pod Identity / IRSA | Workload Identity | Workload Identity Federation |
| Default CNI | VPC CNI (pod IPs from VPC) | Azure CNI Overlay (kubenet retires 2028-03-31) | GKE CNI (VPC-native) |
| GitOps built-in | Managed Argo CD (EKS Capabilities) | Flux (extension) | Config Sync |
| Policy engine | OPA/Gatekeeper (add-on) | Azure Policy (add-on) | Built-in admission policies (Policy Controller is deprecated, support ends 2027-12-31) |
| Cost model | $0.10/hr per cluster ($0.60 in extended support) + nodes | Free tier, or paid Standard/Premium tier, + nodes | $0.10/hr per cluster ($0.60 in extended support) + nodes; Autopilot: per-pod |
| Best for | AWS-heavy orgs, Karpenter-first | Azure/hybrid orgs, .NET workloads | GCP orgs, ML/AI, Autopilot simplicity |

Prices checked 2026-12-26 (AWS price list, us-east-1): https://aws.amazon.com/eks/pricing/; 2026-12-26: https://cloud.google.com/kubernetes-engine/pricing

### OpenShift

**When to choose**: Enterprise requiring integrated CI/CD (S2I builds), operator marketplace, hardened-by-default security (SCC), integrated monitoring/logging stack, and Red Hat enterprise support. Common in financial services, government, and regulated industries.

**Trade-offs**: Higher licensing cost. Opinionated platform -- some upstream K8s patterns work differently (Routes vs Ingress, SCC vs PSS). Slower version adoption (as of 2026-12, OpenShift 5.0 ships Kubernetes 1.36 while upstream is at 1.38).

### Rancher

**When to choose**: Multi-cluster management across clouds and on-prem. Centralized RBAC and policy for dozens to hundreds of clusters. Edge deployments (K3s). Need to manage heterogeneous cluster types (EKS + AKS + on-prem RKE2) from a single pane. Rancher 2.16 manages Kubernetes 1.35-1.37 (as of 2026-12); RKE1 is end of life.

**Trade-offs**: Rancher is a management layer, not a distribution itself (uses RKE2/K3s underneath). Fleet GitOps is powerful but adds complexity. Rancher server is a single point of management failure (deploy HA).

### Lightweight / Edge

**When to choose**: Edge locations, IoT gateways, CI/CD runners, development environments. Resource-constrained nodes (ARM, <2GB RAM).

| Distribution | Packaging | Default Store | Target |
|-------------|-------------|---------------|--------|
| K3s | Single binary, <100 MB | SQLite (embedded etcd for HA) | Edge, IoT, dev |
| MicroK8s | Snap | dqlite | Dev, single-node |
| Kind | Nodes run as containers | etcd | CI/CD testing |
| Minikube | VM or container | etcd | Local dev |

## Disambiguation Patterns

- "I need to deploy containers" -- ask whether they have an existing cluster or need to choose a platform.
- "Kubernetes help" with no cloud context -- read the `kubernetes` skill.
- "Kubernetes on AWS" -- read the `eks` skill.
- "Deploy to my cluster" with Helm chart context -- read the `helm` skill.
- "Manage multiple clusters" -- explore Rancher vs cloud-native multi-cluster (GKE fleets, EKS with managed Argo CD).
- "OpenShift or Kubernetes" -- handle as comparison using the framework above.

## Cross-Cutting Concerns

These topics span multiple orchestration technologies:

| Concern | Where Covered |
|---------|---------------|
| Service mesh (Istio, Linkerd, Consul) | the `service-mesh` skill |
| GitOps (ArgoCD, Flux) | devops domain; Fleet covered in the `rancher` skill |
| Container security scanning | security domain |
| Monitoring and observability | monitoring domain |
| Container images and registries | the `runtimes` skill |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, orchestrators inherit PQC from the Go TLS stack they are built with: Kubernetes v1.33+ (Go 1.24) negotiates hybrid `X25519MLKEM768` by default and etcd lags. ML-DSA certificates and ServiceAccount token signing first arrive in Kubernetes 1.38, which no managed service offers yet.

- Always treat API-server, kubelet, and etcd links as harvest-now-decrypt-later targets, and keep every component and client on the same Go generation. Why: version skew silently falls back to classical key exchange.
- Always check the hop that terminates TLS (managed endpoint, load balancer, ingress, mesh), because that hop decides PQC.
- Distribution specifics are in the PQC sections of the `kubernetes`, `openshift` (control plane, Service Mesh), `rancher`, `eks`, `aks`, `gke`, and `helm` skills. Standards detail is in the security plugin's `pki` skill.

## Reference Files

- `references/concepts.md` -- Orchestration fundamentals: desired state, reconciliation loops, operators, CRDs, admission control. Load when user needs conceptual understanding.

## Related Skills

- `kubernetes` -- Core Kubernetes (all versions). Architecture, workloads, networking, storage, security, scheduling.
- `helm` -- Helm package manager. Charts, templates, OCI registries, Helmfile, helm-secrets.
- `eks` -- Amazon EKS. Managed control plane, Auto Mode, Karpenter, Fargate, Pod Identity/IRSA, VPC CNI.
- `aks` -- Azure AKS. Node pools, workload identity, Azure CNI, AKS Automatic.
- `gke` -- Google GKE. Autopilot, Config Sync, ComputeClasses, fleets, Policy Controller migration.
- `openshift` -- Red Hat OpenShift. OLM, Routes, SCC, BuildConfigs, ImageStreams.
- `rancher` -- SUSE Rancher. Multi-cluster, RKE2, K3s, Fleet GitOps, Harvester.
