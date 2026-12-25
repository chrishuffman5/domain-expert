---
name: aks
description: "Expert coverage of Azure Kubernetes Service (AKS): node pools, workload identity, Azure CNI options, AKS Automatic, NAP (Karpenter), add-ons, and hybrid scenarios. Use for \"AKS\", \"Azure Kubernetes\", \"Azure CNI\", \"AKS Automatic\", \"workload identity Azure\", \"az aks\", \"Node Auto Provisioning AKS\"."
license: MIT
---

# Azure AKS

This skill covers Azure Kubernetes Service (AKS), including:

- AKS managed control plane (free and paid tiers, SLA)
- Node pools (system vs user, VM sizes, autoscaling, taints)
- AKS Automatic (preconfigured, Azure-operated clusters)
- Node Auto Provisioning (Karpenter on AKS)
- Networking (Azure CNI, kubenet, Azure CNI Overlay, Cilium-powered CNI)
- Workload Identity (replacing AAD Pod Identity)
- AKS add-ons (monitoring, policy, Istio, secrets CSI, Defender)
- Storage (Azure Disk CSI, Azure Files CSI, Blob CSI)
- Security (Defender for Containers, Azure Policy, managed identity)
- Hybrid and multi-cloud (Azure Arc-enabled Kubernetes)

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for control plane, networking, compute, identity
   - **Node management** -- Node pool design, autoscaling, AKS Automatic, NAP
   - **Networking** -- CNI selection, ingress, load balancing, DNS
   - **Security** -- Workload identity, Defender, Azure Policy, managed identity
   - **Troubleshooting** -- Node issues, networking, identity errors, upgrade failures

2. **Identify context** -- Which tier (free/standard/premium)? Which CNI? AKS Automatic or standard? Ask if unclear.

3. **Load context** -- Read the reference file for deep technical detail.

4. **Apply** -- Provide Azure CLI (`az aks`), Bicep, Terraform, or kubectl examples as appropriate.

5. **Validate** -- Suggest `az aks show`, `kubectl get nodes`, Azure Monitor queries.

## AKS Control Plane

- Managed by Azure: API server and etcd run in Azure-managed infrastructure
- **Free tier**: all features, no financially backed SLA, up to 1,000 nodes; recommended for dev/test under 10 nodes
- **Standard tier**: API server SLA of 99.95% with Availability Zones, 99.9% without; up to 5,000 nodes
- **Premium tier**: Standard plus Long-Term Support (LTS). Enable both together: `--tier premium --k8s-support-plan AKSLongTermSupport`
- Upgrade: one minor version at a time; automatic upgrades available (patch, stable, rapid, node image channels)

### Kubernetes Versions (as of 2026-12)

| Version | AKS GA | End of community support | End of LTS (Premium) |
|---|---|---|---|
| 1.37 (latest) | Oct 2026 | Oct 2027 | Oct 2028 |
| 1.36 (default) | Jun 2026 | Jun 2027 | Jun 2028 |
| 1.35 | Mar 2026 | Mar 2027 | Mar 2028 |
| 1.34 | Nov 2025 | Nov 2026 (ended) | Nov 2027 |
| 1.33 | Jun 2025 | Jul 2026 (ended) | Jul 2027 |
| 1.32 | Apr 2025 | Mar 2026 (ended) | Mar 2027 |

Community support covers the latest three minors (N-2). N-3 gets platform support only. From 2027-06-01, AKS upgrades clusters that stay unsupported past a 60-day grace period, ignoring maintenance windows. Check regional availability with `az aks get-versions --location <region> -o table`.

```bash
# Create AKS cluster
az aks create \
  --resource-group myRG \
  --name myAKS \
  --node-count 3 \
  --node-vm-size Standard_D4s_v5 \
  --network-plugin azure \
  --network-plugin-mode overlay \
  --tier standard \
  --enable-managed-identity \
  --enable-oidc-issuer \
  --enable-workload-identity \
  --zones 1 2 3
```

## Node Pools

### System vs User Node Pools

```bash
# System pool (runs kube-system, CoreDNS, metrics-server)
az aks nodepool add \
  --resource-group myRG \
  --cluster-name myAKS \
  --name system \
  --node-count 3 \
  --node-vm-size Standard_D4s_v5 \
  --mode System \
  --node-taints CriticalAddonsOnly=true:NoSchedule

# User pool (application workloads)
az aks nodepool add \
  --resource-group myRG \
  --cluster-name myAKS \
  --name workers \
  --node-count 3 \
  --node-vm-size Standard_D8s_v5 \
  --mode User \
  --enable-cluster-autoscaler \
  --min-count 2 \
  --max-count 20 \
  --zones 1 2 3
```

**Best practice**: separate system and user node pools. Taint system pool with `CriticalAddonsOnly=true:NoSchedule` to prevent application pods from landing on system nodes.

### Specialized Node Pools

```bash
# GPU node pool
az aks nodepool add \
  --resource-group myRG \
  --cluster-name myAKS \
  --name gpu \
  --node-vm-size Standard_NC4as_T4_v3 \
  --node-count 1 \
  --node-taints sku=gpu:NoSchedule \
  --labels workload=gpu

# Spot VM pool (cost optimization)
az aks nodepool add \
  --resource-group myRG \
  --cluster-name myAKS \
  --name spot \
  --priority Spot \
  --spot-max-price -1 \
  --eviction-policy Delete \
  --node-vm-size Standard_D4s_v5 \
  --enable-cluster-autoscaler \
  --min-count 0 \
  --max-count 10
```

## AKS Automatic

Removes most infrastructure decisions: Azure manages system node pools, node provisioning, upgrades, and security defaults. Comparable to GKE Autopilot. Runs in the Standard tier with an API server uptime SLA and a pod readiness SLA (99.9% of qualifying operations within 5 minutes).

```bash
# Azure CLI 2.86.0+
az aks create \
  --resource-group myRG \
  --name myAKS-auto \
  --sku automatic \
  --enable-hosted-system
```

**What AKS Automatic manages**:
- Node pools through Node Auto Provisioning; system components on managed system node pools
- HPA, KEDA, and VPA enabled
- Upgrades on the `stable` channel plus node image upgrades; upgrades stop when deprecated API usage is detected
- Deployment Safeguards and baseline Pod Security Standards in enforce mode
- Azure RBAC for authorization, Workload ID, image cleaner, API server VNet integration
- On 1.36+, new clusters use Gateway API through the application routing add-on instead of managed NGINX

**When NOT to use AKS Automatic**:
- You need to change a preconfigured setting (for example, relax enforced safeguards cluster-wide)
- Windows containers in production (NAP Windows support is preview)
- Need for SSH access to system nodes or control over system components

## Node Auto Provisioning (NAP)

Karpenter-based node provisioning for AKS:

```bash
az aks update --resource-group myRG --name myAKS --node-provisioning-mode Auto
```

NAP creates nodes matching pending pod requirements, selects VM sizes, and consolidates underutilized nodes. It is configured with Karpenter `NodePool` and Azure `AKSNodeClass` resources. Needs Azure CLI 2.76.0+.

Limits (as of 2026-12): Windows node pools and dual-stack are preview, no service principals, no cluster stop, outbound type cannot change after creation. Prefer Azure CNI Overlay with Cilium.

## Networking

### CNI Options

| CNI | Pod IP Source | Status | Use Case |
|-----|-------------|--------|----------|
| Azure CNI Overlay | Overlay CIDR; nodes use VNet IPs | Recommended | Most clusters |
| Azure CNI Pod Subnet | VNet IPs from a pod subnet | Recommended | Pods must be directly reachable in the VNet |
| Azure CNI Node Subnet | VNet IPs from the node subnet | Legacy | Existing clusters |
| kubenet | Non-VNet IPs (NAT, route tables) | **Retires 2028-03-31** | Migrate to Overlay |

Cilium is a dataplane (`--network-dataplane cilium`), not a separate IPAM mode.

**Azure CNI Overlay**: pods get IPs from a private overlay CIDR (e.g., 10.244.0.0/16), nodes get VNet IPs. Eliminates IP exhaustion issues while maintaining VNet integration for node-level communication.

**Azure CNI powered by Cilium**: eBPF-based dataplane for service load balancing and NetworkPolicy enforcement. Replaces kube-proxy. FQDN filtering, L7 policies, and container network observability need Advanced Container Networking Services (ACNS). On 1.37+ (Cilium 1.20), Kafka-aware policies are no longer enforced.

```bash
az aks create \
  --resource-group myRG \
  --name myAKS \
  --network-plugin azure \
  --network-plugin-mode overlay \
  --network-dataplane cilium
```

### Ingress Options

| Option | Type | Managed By |
|--------|------|-----------|
| Application routing add-on, Gateway API | L7 | Azure (add-on) |
| Application Gateway for Containers | L7 | Azure |
| Istio service mesh add-on (Gateway API ingress) | L7 + mTLS | Azure (add-on) |
| Application routing add-on, managed NGINX | L7 | Security patches ended Nov 2026; migrate |
| Internal Load Balancer | L4 | Azure (annotation) |

Never build new ingress on ingress-nginx: upstream maintenance ended March 2026. Basic Load Balancer retired on 2025-09-30; use Standard.

```yaml
# Internal load balancer annotation
apiVersion: v1
kind: Service
metadata:
  annotations:
    service.beta.kubernetes.io/azure-load-balancer-internal: "true"
spec:
  type: LoadBalancer
```

## Workload Identity

Microsoft Entra Workload ID replaces pod-managed identity (deprecated 2022; add-on support ended September 2025). Federated credentials between Microsoft Entra ID and Kubernetes ServiceAccounts. When one managed identity must serve many clusters and hits federated credential limits, use identity bindings.

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: storage-reader
  namespace: production
  annotations:
    azure.workload.identity/client-id: "CLIENT_ID_GUID"
  labels:
    azure.workload.identity/use: "true"
```

```bash
# Enable on cluster
az aks update --resource-group myRG --name myAKS \
  --enable-oidc-issuer --enable-workload-identity

# Create federated credential
az identity federated-credential create \
  --name aks-fed-cred \
  --identity-name myManagedIdentity \
  --resource-group myRG \
  --issuer "$(az aks show -g myRG -n myAKS --query oidcIssuerProfile.issuerUrl -o tsv)" \
  --subject "system:serviceaccount:production:storage-reader"
```

**Pod must have the label**: `azure.workload.identity/use: "true"` on the pod (not just the ServiceAccount) for the webhook to inject the AZURE_CLIENT_ID, AZURE_TENANT_ID, and AZURE_FEDERATED_TOKEN_FILE environment variables.

## AKS Add-ons

| Add-on | Purpose |
|--------|---------|
| Azure Monitor (Container Insights) | Metrics, logs, Live View |
| Azure Policy | OPA/Gatekeeper-based policy enforcement |
| Istio Service Mesh | mTLS, traffic management (revisions up to `asm-1-31` as of 2026-12) |
| Secrets Store CSI (Key Vault) | Mount Key Vault secrets as volumes |
| Defender for Containers | Runtime threat detection |
| Blob CSI Driver | Azure Blob storage volumes |
| Application routing | Managed Gateway API (or legacy NGINX) ingress |

## Node OS and Retirements (as of 2026-12)

| Item | Status |
|---|---|
| Azure Linux 3.0; Azure Container Linux (1.34+) | Supported |
| Azure Linux 2.0 | Support ended 2025-11-30; node images removed from 2026-03-31 |
| Ubuntu 24.04 | Supported; `Ubuntu` SKU moves to 26.04 at 1.38 (26.04 is preview) |
| Ubuntu 22.04 | Support ends 2027-06-30 |
| Windows Server 2025 | Default for new Windows pools on 1.37+ |
| Windows Server 2022 | Retires 2028-06-30; not supported on 1.37+ |
| Windows Server 2019 | Retired 2026-03-01 |

## Deployment Safeguards

Policy-based guardrails that warn on or enforce Kubernetes best practices; enforce mode also mutates some workloads (for example, adds default resource requests). Enforced on AKS Automatic.

## Common Patterns

### Multi-Region HA

```bash
# Cluster per region
az aks create -g myRG-eastus -n aks-eastus --location eastus ...
az aks create -g myRG-westus -n aks-westus --location westus ...

# Azure Front Door for global load balancing
# Azure Traffic Manager for DNS-based failover
```

### Hybrid with Azure Arc

```bash
# Connect non-AKS cluster to Azure
az connectedk8s connect --name on-prem-cluster --resource-group myRG

# Deploy configurations via GitOps (Flux)
az k8s-configuration flux create \
  --name app-config \
  --cluster-name on-prem-cluster \
  --resource-group myRG \
  --cluster-type connectedClusters \
  --url https://github.com/myorg/k8s-config \
  --branch main
```

## Official Vendor Sources
Cite and fetch only these domains for AKS; anything else needs owner vetting.
- Vendor: Microsoft (Azure Kubernetes Service), plus the Kubernetes project for upstream components
- Domains: `learn.microsoft.com`, `azure.microsoft.com`, `kubernetes.io`, `github.com/kubernetes`
- Key pages: https://learn.microsoft.com/en-us/azure/aks/kms-data-encryption-concepts, https://learn.microsoft.com/en-us/azure/aks/concepts-security, https://learn.microsoft.com/en-us/azure/aks/enable-fips-nodes

## Post-Quantum Cryptography (PQC)

As of 2026-12, Microsoft has published no AKS-specific PQC documentation for the managed API server endpoint; AKS control planes run upstream Kubernetes, and v1.33+ Go builds negotiate hybrid `X25519MLKEM768` by default (inherited from Go `crypto/tls`), but confirm what the AKS front end negotiates yourself. ML-DSA certificates are not supported.

- Always run AKS 1.33+ and a matching Go 1.24+ kubectl/kubelogin. Why: older clients or servers silently fall back to classical key exchange.
- Always measure the API endpoint with `openssl s_client -connect <fqdn>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+). Never assume version numbers prove PQC, because the managed front end decides.
- Always check each ingress hop separately (Application Gateway, Azure Front Door, NGINX/Istio ingress). Why: the component that terminates TLS decides PQC, not AKS.
- Use FIPS node pools only after confirming their crypto module supports ML-KEM. FIPS modules often lag on PQC groups, and the AKS FIPS doc states nothing on ML-KEM as of 2026-12-05. [UNVERIFIED for AKS FIPS images]

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. See the `kubernetes` skill's PQC section for Go inheritance, etcd, and verification detail.

## Reference Files

- `references/architecture.md` -- Node pool internals, CNI deep dive, workload identity mechanics, AKS Automatic architecture, storage options, security model. Read for architecture and design questions.
- `references/encryption.md` -- Storage and transport encryption baseline, PQ status, actions, vendor sources. Read for encryption-at-rest, TLS/mTLS, or quantum-safe questions.
