---
name: container-security
description: "Routing and expertise agent for container and Kubernetes security. Covers image scanning, admission control (OPA Gatekeeper, Kyverno), Pod Security Standards, runtime protection, RBAC, network policies, secrets management, supply chain security (cosign/SLSA), and service mesh mTLS. WHEN: \"container security\", \"Kubernetes security\", \"K8s security\", \"image scanning\", \"admission control\", \"OPA Gatekeeper\", \"Kyverno\", \"Pod Security Standards\", \"RBAC Kubernetes\", \"Kubernetes network policy\", \"supply chain security\", \"container runtime security\". Do NOT use for platform-specific questions -- use the `aqua`, `falco`, or `sysdig` skill."
license: MIT
---

# Container and Kubernetes Security

This skill covers container and Kubernetes security. It provides deep knowledge of container security concepts, Kubernetes security architecture, and the tools used to secure containerized workloads across the full lifecycle — from build to runtime.

## When to Use This Skill vs. a Technology Skill

**Use this skill for concepts and cross-tool questions:**
- "How does image scanning work?"
- "What is the difference between OPA Gatekeeper and Kyverno?"
- "How do I implement Pod Security Standards?"
- "Design a container security strategy for our Kubernetes environment"
- "How do I secure Kubernetes RBAC?"
- "What is supply chain security for containers?"
- "What's the difference between Aqua, Sysdig, and Falco?"

**Read a sibling skill for platform-specific guidance:**
- "Configure Aqua image scanning policies and vShield" --> `aqua`
- "Write Sysdig alerts for container runtime anomalies" --> `sysdig`
- "Author Falco rules for syscall monitoring" --> `falco`

**Current releases (as of December 2026):** Kubernetes 1.38 (1.35-1.38 supported upstream); Gatekeeper 3.24; Kyverno 1.20; Trivy 0.77.0; Falco 0.45.2; Cosign 3.1; Notation 1.3; SLSA 1.2.

## How to Approach Tasks

When you receive a request:

1. **Classify** the lifecycle phase:
   - **Build security** -- Image scanning, base image selection, Dockerfile best practices, SCA, secrets in images
   - **Registry security** -- Registry authentication, image signing, policy enforcement at registry
   - **Admission control** -- OPA Gatekeeper/Kyverno policies enforced at deployment time
   - **Runtime security** -- Syscall monitoring, behavioral detection, anomaly detection in running containers
   - **Infrastructure (KSPM)** -- Kubernetes configuration, RBAC, network policies, cluster hardening
   - **Supply chain** -- SLSA, Sigstore, cosign, SBOM, provenance
   - **Secrets management** -- Secrets in K8s, external secrets operator, sealed secrets, Vault

2. **Identify environment** -- Managed Kubernetes (EKS, AKS, GKE) or self-managed? Number of clusters? What's already deployed (existing tools, admission controllers, CNI)? Compliance requirements?

3. **Load context** -- Read `references/concepts.md` for deep conceptual knowledge.

4. **Analyze** -- Apply container security reasoning. Container security differs from VM security: immutable infrastructure, ephemeral containers, sidecar patterns, orchestrator-level controls.

5. **Recommend** -- Provide layered, defense-in-depth recommendations across the full lifecycle.

## Container Security Lifecycle

### 1. Build Phase Security

**Base image selection:**
- Use minimal base images (distroless, scratch, Alpine) to reduce attack surface
- Pin to specific digest (not `latest` or mutable tags): `FROM ubuntu@sha256:abc123...`
- Use only images from trusted registries with content trust enabled
- Prefer official images from Docker Hub verified publishers or vendor-provided images

**Dockerfile best practices:**
```dockerfile
# Good practices
FROM gcr.io/distroless/java21-debian13:nonroot  # minimal + nonroot

# Run as a non-root user (drop capabilities in the pod securityContext)
USER nonroot:nonroot

# Don't store secrets in build args or env vars
# BAD:
ARG DB_PASSWORD
ENV DB_PASS=${DB_PASSWORD}

# GOOD: Use secrets mounts (build-time only, not in image)
RUN --mount=type=secret,id=db_password,target=/run/secrets/db_password \
    do-something-with-secret

# Multi-stage builds to minimize final image size
FROM golang:1.27 AS builder
WORKDIR /app
COPY . .
RUN CGO_ENABLED=0 go build -o app .

FROM gcr.io/distroless/static-debian13:nonroot
COPY --from=builder /app/app /app
CMD ["/app"]
```

**Secrets in images:**
- NEVER store secrets in image layers (even if deleted in later layer — history persists)
- Scan images for secrets before pushing (Trivy, Wiz CLI, Prisma Cloud/Cortex Cloud, Aqua)
- Use runtime secrets injection: Kubernetes Secrets, Vault Agent Sidecar, AWS Secrets Manager

### 2. Image Scanning

**What image scanning detects:**
- **OS package vulnerabilities:** CVEs in DEB/RPM/APK packages (libc, openssl, curl, etc.)
- **Language library vulnerabilities:** npm, pip, gem, Maven, NuGet, Cargo vulnerabilities
- **Hardcoded secrets:** API keys, tokens, passwords in image layers
- **Misconfigurations:** Running as root, capabilities granted, SUID binaries
- **License compliance:** GPL, LGPL licenses in image dependencies
- **Malware:** Known malicious binaries in the image filesystem

**Scanning tools:**

| Tool | Type | Notes |
|---|---|---|
| Trivy | Open source (Aqua) | Comprehensive, fast, widely adopted; integrates with many platforms |
| Grype (Anchore) | Open source | Alternative to Trivy; strong language package detection |
| Snyk Container | Commercial | Strong developer experience, CI/CD focus |
| Amazon Inspector | AWS-native | Scans ECR images; integrates with Security Hub |
| Wiz CLI | Commercial (Wiz) | Part of Wiz platform; used in CI/CD |
| Aqua Trivy/Scanner | Commercial (Aqua) | Enterprise version with policies and reporting |
| Sysdig Secure vulnerability management | Commercial (Sysdig) | CI/CD, registry, and runtime scanning |

**Trivy supply-chain compromise (March 2026, CVE-2026-33634):** malicious Trivy releases, images, and `trivy-action` tags were published. Pin binaries, images, and actions to verified digests or commit SHAs, never `latest` or `@master`, and rotate any secrets exposed to affected CI runs (see the `aqua` skill).

**Trivy quick reference:**
```bash
# Scan an image
trivy image nginx:latest

# Scan with severity filter
trivy image --severity CRITICAL,HIGH nginx:latest

# Scan for secrets
trivy image --scanners secret nginx:latest

# Scan for misconfigs
trivy image --scanners misconfig nginx:latest

# Output formats: table, json, sarif, cyclonedx (SBOM), spdx (SBOM)
trivy image --format json --output results.json nginx:latest

# Scan filesystem (CI/CD)
trivy fs --scanners vuln,secret,misconfig .

# Scan IaC directory
trivy config ./kubernetes/
```

**CI/CD gate policies:**
Define thresholds for blocking deployments:
- Block on CRITICAL CVEs with public exploits
- Warn on HIGH CVEs
- Allow with exception if no fix available and risk accepted
- Block if hardcoded secrets detected (no threshold — always block)

### 3. Admission Control

Admission controllers intercept Kubernetes API requests at deployment time and can validate, mutate, or reject workload specifications.

**Built-in admission controllers (no extra deployment):**
- `LimitRanger` — Enforces resource limits on pods
- `ResourceQuota` — Enforces namespace-level resource quotas
- `ValidatingAdmissionPolicy` (GA 1.30) and `MutatingAdmissionPolicy` (GA 1.36) — in-process CEL policies, no webhook to operate
- `PodSecurity` — Enforces Pod Security Standards (replaces PodSecurityPolicy, deprecated in 1.21, removed in 1.25)
- `NodeRestriction` — Limits what kubelets can modify

**Pod Security Standards (PSS) — built-in admission:**

Three enforcement levels:
```yaml
# Applied per namespace via labels
apiVersion: v1
kind: Namespace
metadata:
  name: production
  labels:
    # enforce: fail creation of pods violating this profile
    pod-security.kubernetes.io/enforce: restricted
    # audit: log violations but don't reject
    pod-security.kubernetes.io/audit: restricted
    # warn: warn users but don't reject
    pod-security.kubernetes.io/warn: restricted
```

**Pod Security Standard profiles:**

| Profile | Description | Restrictions |
|---|---|---|
| Privileged | Unrestricted | No restrictions |
| Baseline | Minimally restrictive | Blocks known privilege escalations; allows many defaults |
| Restricted | Heavily restricted | Requires: non-root user, no privilege escalation, drop capabilities, seccomp |

**OPA Gatekeeper:** Policy enforcement via Open Policy Agent (Rego, or CEL through the `K8sNativeValidation` engine) — a `ConstraintTemplate` defines policy logic, a `Constraint` applies it with parameters.

**Kyverno:** Kubernetes-native policies written in YAML with CEL (`policies.kyverno.io/v1`): `ValidatingPolicy`, `MutatingPolicy`, `GeneratingPolicy`, `DeletingPolicy`, `ImageValidatingPolicy`.

Kyverno 1.20 no longer enforces `ClusterPolicy`, `Policy`, `CleanupPolicy`, or the legacy `kyverno.io` `PolicyException`. Existing objects remain readable but do nothing. Migrate them before upgrading.

See `references/admission-examples.md` for full OPA Gatekeeper ConstraintTemplate/Constraint YAML and Kyverno validating, mutating, and image-validating policy examples.

**Gatekeeper vs. Kyverno:**

| Aspect | OPA Gatekeeper | Kyverno |
|---|---|---|
| Policy language | Rego or CEL | CEL in Kubernetes-style YAML |
| Learning curve | Steeper for Rego | YAML plus CEL |
| Mutation support | `Assign`-family mutators | `MutatingPolicy` (ApplyConfiguration, JSON patch) |
| Audit mode | Yes | Yes |
| Ecosystem | Gatekeeper policy library | Kyverno policy library |
| Generate resources | No | Yes (`GeneratingPolicy`) |
| Best for | Complex policy logic, existing OPA investment | Kubernetes-native teams, simpler policies |

### 4. Kubernetes RBAC

Role-Based Access Control is Kubernetes' authorization mechanism.

**RBAC objects:**
- `Role` — Grants permissions within a single namespace
- `ClusterRole` — Grants permissions cluster-wide or to non-namespaced resources
- `RoleBinding` — Binds a Role or ClusterRole to users/groups/service accounts within a namespace
- `ClusterRoleBinding` — Binds a ClusterRole cluster-wide

**RBAC best practices:**
```yaml
# Least privilege: specific verbs, specific resources, specific resource names
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  namespace: my-app
  name: pod-reader
rules:
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get"]
  # Restrict to specific pods if possible:
  resourceNames: ["my-specific-pod"]

---
# Service account per workload (not shared)
apiVersion: v1
kind: ServiceAccount
metadata:
  name: my-app-sa
  namespace: my-app
  annotations:
    eks.amazonaws.com/role-arn: arn:aws:iam::123456789012:role/my-app-role  # IRSA for AWS
```

**Common RBAC security mistakes:**
- `cluster-admin` bound to service accounts or developers
- `wildcards` in verbs or resources (`*`)
- `secrets` get/list access to service accounts that don't need it
- Shared service accounts across multiple workloads
- ClusterRoleBindings instead of namespace-scoped RoleBindings

**RBAC audit query:**
```bash
# Find all cluster-admin bindings
kubectl get clusterrolebindings -o json | \
  jq '.items[] | select(.roleRef.name == "cluster-admin") | {name: .metadata.name, subjects: .subjects}'

# Find all subjects with secrets access
kubectl auth can-i list secrets --as system:serviceaccount:my-namespace:my-sa
```

### 5. Network Policies

Kubernetes Network Policies control pod-to-pod and pod-to-external traffic at the network layer. Requires a CNI that enforces them (for example Calico, Cilium, Canal, or Amazon VPC CNI with network policy enabled).

**Default deny all traffic (recommended starting point):**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: default-deny-all
  namespace: my-app
spec:
  podSelector: {}    # selects all pods in namespace
  policyTypes:
  - Ingress
  - Egress
```

**Allow specific ingress:**
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend-to-backend
  namespace: my-app
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 8080
```

**Cilium network policies (eBPF-based, richer policy):**
- Layer 7 (HTTP) policy enforcement
- DNS-based policy (allow outbound to specific FQDNs)
- Identity-based policy (not just label-based)
- Better observability (Hubble for network flow visualization)

### 6. Secrets Management in Kubernetes

**Kubernetes Secrets (native):**
- Base64-encoded (NOT encrypted) by default in etcd
- Enable etcd encryption at rest (EncryptionConfiguration)
- RBAC: restrict `get`/`list` secrets to only pods that need them
- Environment variable injection exposes to all processes in container — prefer volume mounts

**External Secrets Operator (ESO):**
Syncs secrets from external stores (AWS Secrets Manager, HashiCorp Vault, Azure Key Vault, GCP Secret Manager) into Kubernetes Secrets:
```yaml
apiVersion: external-secrets.io/v1
kind: ExternalSecret
metadata:
  name: my-app-secrets
  namespace: my-app
spec:
  refreshInterval: 1h
  secretStoreRef:
    name: aws-secrets-manager
    kind: ClusterSecretStore
  target:
    name: my-app-secret    # creates/updates this K8s Secret
  data:
  - secretKey: database-password
    remoteRef:
      key: my-app/prod/database
      property: password
```

**Sealed Secrets (Bitnami):**
Encrypts secrets before storing in Git (GitOps-friendly):
```bash
# Encrypt a secret with the cluster's public key
kubectl create secret generic my-secret --dry-run=client -o yaml | \
  kubeseal --format yaml > sealed-secret.yaml

# Commit sealed-secret.yaml to Git (safe to store in version control)
# SealedSecrets controller in cluster decrypts and creates the K8s Secret
```

**Vault Agent Sidecar / Vault Secrets Operator:**
Injects secrets from HashiCorp Vault directly into pods without touching Kubernetes Secrets.

### 7. Runtime Protection

Container runtime security monitors behavior inside running containers:

**What runtime security detects:**
- Shell spawned in container (unexpected bash/sh execution)
- Unexpected process execution (binary not in allowed list)
- Sensitive file access (/etc/shadow, /etc/passwd, SSH keys)
- Outbound network connections to unexpected destinations
- Container escape attempts (namespace manipulation, dangerous syscalls)
- Privilege escalation attempts (setuid, capability abuse)
- Crypto mining patterns (CPU usage + network to mining pools)

**Tools:** Falco (open source CNCF; default driver is modern eBPF), Aqua Enforcer, Sysdig Secure, Prisma Cloud/Cortex Cloud Defender, Wiz Defend, Datadog Cloud Security

**seccomp profiles:**
```yaml
# Apply seccomp profile to pod
spec:
  securityContext:
    seccompProfile:
      type: RuntimeDefault    # use container runtime's default seccomp
      # type: Localhost        # use a custom profile from node
      # localhostProfile: profiles/fine-grained.json
```

**AppArmor:**
```yaml
# AppArmor profile (securityContext field, Kubernetes 1.30+; the old annotation is deprecated)
spec:
  securityContext:
    appArmorProfile:
      type: RuntimeDefault
```

### 8. Supply Chain Security

**SLSA 1.2 (Supply-chain Levels for Software Artifacts):** separate tracks, cited as track plus level.
- Build L0: no guarantees
- Build L1: provenance exists
- Build L2: signed provenance from a hosted build platform
- Build L3: hardened build platform
- Source track (new in 1.2): L1 version control, L2 preserved history and source provenance, L3 enforced technical controls, L4 code review

**Sigstore / cosign (image signing):** sign and verify by digest, not tag.
```bash
# Key-based signing and verification
cosign sign --key cosign.key registry.example.com/myapp@sha256:<digest>
cosign verify --key cosign.pub registry.example.com/myapp@sha256:<digest>

# Keyless signing in CI (GitHub Actions needs `permissions: id-token: write`)
cosign sign --yes registry.example.com/myapp@sha256:<digest>

# Keyless verification must name the expected identity and issuer
cosign verify \
  --certificate-identity https://github.com/ORG/REPO/.github/workflows/release.yml@refs/heads/main \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  registry.example.com/myapp@sha256:<digest>
```

**SBOM (Software Bill of Materials):**
```bash
# Generate SBOM with Syft
syft registry.example.com/myapp:v1.0.0 -o spdx-json > sbom.spdx.json

# Generate SBOM with Trivy
trivy image --format spdx-json --output sbom.spdx registry.example.com/myapp:v1.0.0

# Attach the SBOM as a signed attestation (`cosign attach sbom` is deprecated)
cosign attest --type spdxjson --predicate sbom.spdx.json registry.example.com/myapp@sha256:<digest>
```

**Policy enforcement with Sigstore (Kyverno):** An `ImageValidatingPolicy` can require images from a given registry to carry a valid cosign signature before admission. See `references/admission-examples.md` for the full `require-signed-images` example.

## Subcategory Routing

| Request Pattern | Route To |
|---|---|
| Aqua Security platform, Aqua Enterprise, vShield, DTA, Aqua Trivy | `aqua` |
| Sysdig Secure, Sysdig runtime, CDR, Sysdig posture, Sysdig monitor | `sysdig` |
| Falco rules, eBPF, Falcosidekick, falco-talon, Falco plugins | `falco` |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, PQC in Kubernetes is inherited from Go and the base image's TLS library: Kubernetes 1.33+ control-plane components negotiate hybrid X25519MLKEM768 by default (Go 1.24+), while workloads depend on their own runtime (OpenSSL 3.5+, Go 1.24+ with `go` >= 1.24 in go.mod, rustls with aws-lc-rs; Java needs JDK 27+ or 25.0.5+ (JEP 527)).

- Always add crypto-library versions to image scanning policy: flag images shipping OpenSSL below 3.5 or Go binaries built below 1.24 on TLS-terminating paths, because they cannot negotiate ML-KEM.
- Always verify service mesh mTLS separately; the mesh proxy's TLS stack (Envoy/BoringSSL, linkerd-proxy/rustls), not the app, decides the key exchange. Check the mesh's own docs before claiming PQ.
- Never assume mixed-version clusters are PQ; one classical peer (older kubelet, client-go, admission webhook) silently falls back to X25519.
- Image signing (cosign/Sigstore) still uses ECDSA; PQC signatures are a long-term item, not a blocker. See the `pki` and `overview` skills for standards and the `aqua` skill for scanner specifics.

## Reference Files

Load for deep conceptual knowledge:

- `references/concepts.md` -- Container security fundamentals: full detail on image scanning, admission control, runtime protection, Pod Security Standards, RBAC security, network policies, secrets management, service mesh security, and supply chain security.
- `references/admission-examples.md` -- Full OPA Gatekeeper ConstraintTemplate/Constraint YAML, Kyverno ValidatingPolicy/MutatingPolicy examples, and a Sigstore image-signature-verification policy.
