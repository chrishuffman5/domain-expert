---
name: eks
description: "Expert coverage of Amazon Elastic Kubernetes Service (EKS): managed control plane, Karpenter, Fargate, IRSA, Pod Identity, VPC CNI, EKS add-ons, EKS Anywhere, and Auto Mode. Use for \"EKS\", \"Amazon EKS\", \"Karpenter\", \"Fargate\", \"IRSA\", \"VPC CNI\", \"EKS Auto Mode\", \"EKS Anywhere\", \"eksctl\"."
license: MIT
---

# Amazon EKS

This skill covers Amazon Elastic Kubernetes Service (EKS), including:

- EKS managed control plane (HA, upgrades, API server configuration)
- Compute options (Managed Node Groups, self-managed nodes, Fargate, EKS Auto Mode)
- Karpenter node provisioning (NodePool, EC2NodeClass, consolidation, spot)
- IAM integration (IRSA, EKS Pod Identity, node IAM roles)
- Networking (VPC CNI, pod networking, security groups for pods, prefix delegation)
- EKS add-ons (CoreDNS, kube-proxy, VPC CNI, EBS CSI, EFS CSI, ADOT, GuardDuty)
- EKS Anywhere (bare metal, VMware, Nutanix, Snow)
- Storage (EBS CSI, EFS CSI, FSx Lustre CSI)
- Observability (Container Insights, ADOT, Prometheus managed service)
- Security (envelope encryption, cluster endpoint access, security groups)

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for control plane, networking, compute, storage details
   - **Node provisioning** -- Karpenter vs Managed Node Groups vs Fargate decision and configuration
   - **IAM/Security** -- IRSA, Pod Identity, encryption, endpoint access
   - **Networking** -- VPC CNI configuration, pod IP management, security groups for pods
   - **Troubleshooting** -- Node join failures, pod networking issues, IAM permission errors

2. **Identify context** -- Which compute type? Which CNI mode? Which EKS version? Ask if unclear.

3. **Load context** -- Read the reference file for deep technical detail.

4. **Apply** -- Provide AWS CLI, eksctl, or Terraform examples as appropriate.

5. **Validate** -- Suggest `aws eks describe-cluster`, `kubectl get nodes`, CloudWatch metrics.

## EKS Control Plane

- Fully managed: AWS runs at least two API server instances and three etcd instances across 3 AZs
- SLA: 99.95% monthly uptime (standard control plane), 99.99% with Provisioned Control Plane
- Price per cluster per hour (as of 2026-12): $0.10 in standard support, $0.60 in extended support
- Provisioned Control Plane: pre-allocated capacity tiers XL, 2XL, 4XL, 8XL at $1.65, $3.40, $6.90, $13.90 per hour on top of the cluster fee
- Upgrade: one minor version at a time. An in-place upgrade can be rolled back one minor version within 7 days (add-ons and managed node groups are not rolled back with it)
- Cluster endpoint: public, private, or public+private. Private access goes through EKS-managed ENIs in your VPC.
- Envelope encryption: all Kubernetes API data is encrypted by default on 1.28+; a customer managed KMS key is optional

Prices checked 2026-12-26 (AWS price list, us-east-1): https://aws.amazon.com/eks/pricing/

### Kubernetes Versions (as of 2026-12)

A version gets 14 months of standard support, then 12 months of extended support (on by default). At the end of extended support the cluster is auto-upgraded.

| Version | EKS release | End of standard | End of extended |
|---|---|---|---|
| 1.37 (latest) | 2026-10-01 | 2027-12-01 | 2028-12-01 |
| 1.36 | 2026-06-02 | 2027-08-02 | 2028-08-02 |
| 1.35 | 2026-01-27 | 2027-03-27 | 2028-03-27 |
| 1.34 | 2025-10-02 | 2026-12-02 | 2027-12-02 |
| 1.33 | 2025-05-29 | 2026-07-29 | 2027-07-29 |
| 1.32 | 2025-01-23 | 2026-03-23 | 2027-03-23 |

1.31 left extended support on 2026-11-26. Check current dates with `aws eks describe-cluster-versions`.

Upgrade traps: 1.35 nodes refuse cgroup v1 by default and 1.35 is the last release that supports containerd 1.x; 1.36 disables `gitRepo` volumes; 1.37 enables `SELinuxMount` by default.

## Compute Options

### Managed Node Groups

AWS manages the EC2 Auto Scaling Group, AMI selection, and node draining during upgrades:

```bash
eksctl create nodegroup \
  --cluster=prod \
  --name=workers \
  --node-type=m6i.xlarge \
  --nodes=4 \
  --nodes-min=2 \
  --nodes-max=10 \
  --node-ami-family=AmazonLinux2023 \
  --managed
```

eksctl AMI families include `AmazonLinux2023`, `Bottlerocket`, `Ubuntu2404`, `WindowsServer2022FullContainer`, and `WindowsServer2025FullContainer`. Never pick `AmazonLinux2`: EKS stopped publishing AL2 AMIs on 2025-11-26, and 1.33+ has none.

**Update strategy**: `default` adds new nodes before removing old ones; `minimal` terminates old nodes first (for scarce capacity such as GPUs). `maxUnavailable` or `maxUnavailablePercentage` controls how many nodes update at once.

### Karpenter

Karpenter is the common choice for EKS node autoscaling in place of Cluster Autoscaler. Current: v1.16.0 (as of 2026-12); v1.14 is the newest LTS line. Kubernetes 1.37 needs Karpenter 1.15+, 1.36 needs 1.13+; 1.16 drops Kubernetes below 1.32.

```yaml
apiVersion: karpenter.sh/v1
kind: NodePool
metadata:
  name: general
spec:
  template:
    spec:
      nodeClassRef:
        group: karpenter.k8s.aws
        kind: EC2NodeClass
        name: general
      requirements:
      - key: karpenter.sh/capacity-type
        operator: In
        values: ["spot", "on-demand"]
      - key: karpenter.k8s.aws/instance-category
        operator: In
        values: ["m", "c", "r"]
      - key: karpenter.k8s.aws/instance-generation
        operator: Gt
        values: ["5"]
      - key: kubernetes.io/arch
        operator: In
        values: ["amd64"]
  limits:
    cpu: "1000"
    memory: "4000Gi"
  disruption:
    consolidationPolicy: WhenEmptyOrUnderutilized   # or Balanced, WhenEmpty
    consolidateAfter: 30s
    budgets:
    - nodes: "10%"
```

```yaml
apiVersion: karpenter.k8s.aws/v1
kind: EC2NodeClass
metadata:
  name: general
spec:
  amiSelectorTerms:                 # required
  - alias: al2023@latest            # pin al2023@vYYYYMMDD in production
  role: KarpenterNodeRole-prod
  subnetSelectorTerms:
  - tags:
      karpenter.sh/discovery: prod
  securityGroupSelectorTerms:
  - tags:
      karpenter.sh/discovery: prod
  blockDeviceMappings:
  - deviceName: /dev/xvda
    ebs:
      volumeSize: 100Gi
      volumeType: gp3
      iops: 3000
      throughput: 125
      encrypted: true
```

**Karpenter advantages over Cluster Autoscaler**:
- Provisions in seconds (not minutes)
- Selects optimal instance type per pod requirements (not limited to node group instance types)
- Consolidates underutilized nodes automatically
- Native spot instance support with automatic fallback to on-demand
- No node group management overhead

### Fargate

Serverless pods -- no node management:

```yaml
# Fargate profile
apiVersion: eksctl.io/v1alpha5
kind: ClusterConfig
metadata:
  name: prod
  region: us-east-1
fargateProfiles:
  - name: serverless
    selectors:
    - namespace: serverless
    - namespace: kube-system
      labels:
        k8s-app: coredns
```

**Fargate limitations**:
- No DaemonSets (no nodes to schedule on)
- No GPU workloads
- No privileged containers
- Max 16 vCPU, 120 GB memory per pod
- Linux only, private subnets only; no Fargate Spot, no EBS volumes, no `hostNetwork`/`hostPort`
- No EKS Pod Identity (use IRSA)
- Higher per-pod cost than EC2 at sustained usage
- Cold start latency (~30-60 seconds)

### EKS Auto Mode

AWS runs compute autoscaling (based on Karpenter), pod and service networking, load balancing, cluster DNS, block storage, and GPU support as managed components rather than add-ons. Simplest operational model. Billed as a per-instance management fee on top of EC2.

- Nodes have locked-down AMIs, no SSH or SSM access, and a 21-day maximum lifetime. Set PodDisruptionBudgets so replacement can proceed.
- Customize with your own NodePools and NodeClasses; do not edit the built-in `general-purpose` and `system` pools.
- From 1.37, new NodePools default to `consolidationPolicy: Balanced`. Set the field explicitly to keep GitOps and cluster state in agreement.

## EKS Capabilities

Managed Argo CD, AWS Controllers for Kubernetes (ACK), and kro that run in EKS rather than on your nodes. Each is billed per capability hour plus per managed resource. Use them instead of self-installing these tools when the team does not want to operate them.

## Hybrid Nodes

Attach on-premises or edge machines (x86 or Arm) to an AWS-hosted EKS control plane. Billed per vCPU hour ($0.020 at the first volume tier, as of 2026-12). Requires reliable connectivity to the Region; use EKS Anywhere for disconnected sites.

## Cluster Access

Use EKS access entries to grant IAM principals Kubernetes access (authentication mode `API` or `API_AND_CONFIG_MAP`). The `aws-auth` ConfigMap is deprecated.

## IAM Integration

### IRSA (IAM Roles for Service Accounts)

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: s3-reader
  namespace: production
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::ACCOUNT:role/S3ReaderRole
```

**How IRSA works**: each cluster has an OIDC issuer URL that you register as an IAM OIDC provider. When a pod uses the annotated ServiceAccount, EKS adds a projected ServiceAccount token to the pod. The AWS SDK exchanges this OIDC token for temporary IAM credentials via STS AssumeRoleWithWebIdentity.

**Trust policy on the IAM role**:
```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Federated": "arn:aws:iam::ACCOUNT:oidc-provider/oidc.eks.REGION.amazonaws.com/id/CLUSTER_ID"
    },
    "Action": "sts:AssumeRoleWithWebIdentity",
    "Condition": {
      "StringEquals": {
        "oidc.eks.REGION.amazonaws.com/id/CLUSTER_ID:sub": "system:serviceaccount:production:s3-reader",
        "oidc.eks.REGION.amazonaws.com/id/CLUSTER_ID:aud": "sts.amazonaws.com"
      }
    }
  }]
}
```

### EKS Pod Identity (newer alternative to IRSA)

Simpler setup -- no OIDC provider management. Uses the EKS Pod Identity Agent add-on:

```bash
aws eks create-pod-identity-association \
  --cluster-name prod \
  --namespace production \
  --service-account s3-reader \
  --role-arn arn:aws:iam::ACCOUNT:role/S3ReaderRole
```

No annotation on the ServiceAccount needed. The association is managed cluster-side. Prefer Pod Identity for new workloads on Linux EC2 nodes (Auto Mode needs no agent add-on). Keep IRSA for Fargate, Windows nodes, and EKS Anywhere. The associated role must be in the cluster's account; reach other accounts with a target IAM role on the association.

## Networking

### VPC CNI

Default EKS CNI. Pods get real VPC IP addresses from the node's subnet:

**Secondary IP mode** (default): each ENI has multiple secondary IPs assigned to pods. Limited by instance type's max ENIs and IPs-per-ENI.

**Prefix delegation**: assigns /28 prefixes to ENIs instead of individual IPs. Dramatically increases pod density (on Nitro instances). For example, m5.large holds 29 pods in secondary IP mode and up to the 110 cap with prefixes.

```bash
kubectl set env daemonset aws-node -n kube-system ENABLE_PREFIX_DELEGATION=true
kubectl set env daemonset aws-node -n kube-system WARM_PREFIX_TARGET=1
```

**Custom networking**: pods use a different subnet than the node's primary ENI. Useful when node subnets have limited IP space.

**Security groups for pods**: assign AWS security groups directly to pods (in addition to NetworkPolicy):
```yaml
apiVersion: vpcresources.k8s.aws/v1beta1
kind: SecurityGroupPolicy
metadata:
  name: my-policy
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: database
  securityGroups:
    groupIds:
    - sg-0123456789abcdef0
```

## EKS Add-ons

AWS-validated add-ons installed and updated through the EKS API. Updating a version is your action unless automation does it; upgrading the cluster does not upgrade add-ons.

| Add-on | Purpose |
|--------|---------|
| CoreDNS | Cluster DNS |
| kube-proxy | Service networking |
| Amazon VPC CNI | Pod networking |
| EBS CSI Driver | EBS volume provisioning |
| EFS CSI Driver | EFS volume mounting |
| ADOT | AWS Distro for OpenTelemetry |
| GuardDuty Agent | Threat detection |
| Snapshot Controller | Volume snapshots |
| EKS Pod Identity Agent | Pod Identity credentials |
| Amazon CloudWatch Observability | Container Insights metrics and logs |
| Mountpoint for Amazon S3 CSI | S3-backed volumes |

```bash
aws eks create-addon --cluster-name prod --addon-name aws-ebs-csi-driver \
  --service-account-role-arn arn:aws:iam::ACCOUNT:role/EBSCSIRole
```

## Common Patterns

### Multi-AZ High Availability

```yaml
# Topology spread across AZs
topologySpreadConstraints:
- maxSkew: 1
  topologyKey: topology.kubernetes.io/zone
  whenUnsatisfiable: DoNotSchedule
  labelSelector:
    matchLabels:
      app: myapp

# Karpenter NodePool with multi-AZ
requirements:
- key: topology.kubernetes.io/zone
  operator: In
  values: ["us-east-1a", "us-east-1b", "us-east-1c"]
```

### Cost Optimization

- Use Karpenter with spot instances for fault-tolerant workloads
- Upgrade before standard support ends: extended support costs six times the standard cluster fee
- Use Fargate for burst/batch workloads with unpredictable scheduling
- Right-size with VPA recommendations
- Use Savings Plans for baseline capacity, spot for variable
- Enable Karpenter consolidation to bin-pack underutilized nodes

## Official Vendor Sources
Cite and fetch only these domains for EKS; anything else needs owner vetting.
- Vendor: Amazon Web Services (Amazon EKS), plus the Kubernetes project for upstream components
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`, `kubernetes.io`, `github.com/kubernetes`
- Key pages: https://docs.aws.amazon.com/eks/latest/userguide/envelope-encryption.html, https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/, https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, AWS's PQ readiness page does not list EKS. It does list Amazon ECR control-plane endpoints with hybrid PQ key exchange, and opt-in hybrid PQ TLS policies on ALB/NLB listeners. EKS runs upstream Kubernetes, so v1.33+ control planes built with Go 1.24+ default to `X25519MLKEM768`, but verify the managed endpoint yourself. ML-DSA certificates are not supported.

- Always run EKS 1.33+ and Go 1.24+ kubectl and controllers, and verify with `openssl s_client -connect <endpoint>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+). Why: mixed Go versions silently downgrade to classical X25519.
- Always pick a PQ-preferring TLS security policy on ALB/NLB listeners created by the AWS Load Balancer Controller (set via its `ssl-policy` annotation). Why: listeners are opt-in, and the default policies are classical.
- Always update AWS SDK/CLI clients (ECR pulls, IRSA/Pod Identity STS calls) to ML-KEM-capable versions. Why: AWS endpoints use PQ only when the client offers it.
- Never assume Classic Load Balancers will gain PQC. AWS lists no PQC plan for them.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. See the `kubernetes` skill's PQC section for Go inheritance, etcd, and verification detail.

## Reference Files

- `references/architecture.md` -- Managed control plane internals, Karpenter deep dive, Fargate architecture, IRSA/Pod Identity mechanics, VPC CNI modes, add-on management, EKS Anywhere. Read for architecture and design questions.
- `references/encryption.md` -- Storage and transport encryption baseline, PQ status, actions, vendor sources. Read for encryption-at-rest, TLS/mTLS, or quantum-safe questions.
