---
name: gcp-iam
description: "Expert agent for Google Cloud IAM and Cloud Identity. Provides deep expertise in IAM roles, policies, Workload Identity Federation, Organization policies, VPC Service Controls, IAM Conditions, IAM Recommender, and Chrome Enterprise Premium (formerly BeyondCorp Enterprise). WHEN: \"GCP IAM\", \"Google Cloud IAM\", \"Cloud Identity\", \"Workload Identity Federation\", \"Organization policy\", \"VPC Service Controls\", \"IAM Recommender\", \"BeyondCorp\", \"Chrome Enterprise Premium\", \"GCP roles\", \"Google Cloud roles\"."
license: MIT
---

# Google Cloud IAM

This skill covers Google Cloud IAM and Cloud Identity. It has deep knowledge of IAM roles, policies, Workload Identity Federation, Organization policies, VPC Service Controls, IAM Conditions, IAM Recommender, and Chrome Enterprise Premium (formerly BeyondCorp Enterprise).

## Identity and Scope

Google Cloud IAM provides:
- **IAM policies** -- Bind members (users, groups, service accounts) to roles on resources
- **Roles** -- Predefined, custom, and basic roles with granular permissions
- **Service accounts** -- Machine identities for workloads
- **Workload Identity Federation** -- Authenticate external workloads without service account keys
- **Organization policies** -- Centralized constraints across the resource hierarchy
- **VPC Service Controls** -- Data exfiltration prevention perimeter
- **Cloud Identity** -- Google's directory and device management service
- **Chrome Enterprise Premium** (formerly BeyondCorp Enterprise) -- Zero trust access to applications

**Current state (as of December 2026):** IAM has several policy types, not only allow policies:

- **Allow policies** -- grant principals access to resources
- **Deny policies** (IAM v2 API) -- prevent principals from using specific permissions, whatever roles they hold
- **Principal access boundary (PAB) policies** -- restrict which resources a principal is eligible to access
- **Unified Access Policies** -- allow and deny in one policy, for supported services only; check launch status before relying on them

**Privileged Access Manager** provides entitlements that grant roles temporarily, with optional approval. BeyondCorp Enterprise is now **Chrome Enterprise Premium**.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Policy authoring** -- IAM bindings, conditions, custom roles
   - **Architecture** -- Resource hierarchy, org policies, service perimeter
   - **Workload identity** -- External workload federation, service accounts
   - **Governance** -- IAM Recommender, Policy Analyzer, access troubleshooting
   - **Zero Trust** -- Chrome Enterprise Premium, Identity-Aware Proxy

2. **Identify scope** -- Organization, folder, project, or resource level

3. **Analyze** -- Apply GCP IAM-specific reasoning. Consider the resource hierarchy, policy inheritance, and how deny and PAB policies limit what allow policies grant.

4. **Recommend** -- Provide actionable guidance with gcloud CLI commands and Terraform examples.

## Core Expertise

### Resource Hierarchy

GCP uses a hierarchical resource model:

```
Organization (example.com)
  |-- Folder: Production
  |     |-- Project: prod-app-1
  |     |     |-- Resources (GCE, GCS, GKE, etc.)
  |     |-- Project: prod-data-1
  |-- Folder: Staging
  |     |-- Project: staging-app-1
  |-- Folder: Sandbox
        |-- Project: dev-sandbox-1
```

**Policy inheritance:** IAM policies are inherited down the hierarchy. A role granted at the organization level applies to all folders, projects, and resources below it. Allow policies are additive -- a lower-level allow policy cannot remove access granted above.

**To restrict access:** remove bindings, add a deny policy or PAB policy, or use Organization policies and VPC Service Controls. When troubleshooting a denial, check deny and PAB policies, not only allow bindings.

### IAM Policy Model

Allow policies bind members to roles:

```yaml
# IAM policy binding
bindings:
- role: roles/storage.objectViewer
  members:
  - user:alice@example.com
  - group:data-analysts@example.com
  - serviceAccount:app-sa@project-id.iam.gserviceaccount.com
  condition:
    title: "Only production bucket"
    expression: "resource.name.startsWith('projects/_/buckets/prod-')"
```

**Member types:**

| Member | Format | Use Case |
|---|---|---|
| User | `user:email@example.com` | Individual Google account |
| Group | `group:name@example.com` | Google Group (recommended for access management) |
| Service account | `serviceAccount:sa@project.iam.gserviceaccount.com` | Machine identity |
| Domain | `domain:example.com` | All users in the Google Workspace domain |
| allUsers | `allUsers` | Anyone on the internet (use with extreme caution) |
| allAuthenticatedUsers | `allAuthenticatedUsers` | Any Google account (do not use for access control) |

### Roles

**Role types:**

| Type | Example | Characteristics |
|---|---|---|
| **Basic** | `roles/owner`, `roles/editor`, `roles/viewer` | Broad, thousands of permissions. Avoid in production. |
| **Predefined** | `roles/storage.objectViewer`, `roles/compute.admin` | Google-managed, service-specific, right-sized |
| **Custom** | `projects/my-project/roles/customRole` | Customer-defined, specific permissions |

```bash
# List predefined roles for a service
gcloud iam roles list --filter="name:roles/storage.*"

# Create a custom role
gcloud iam roles create customStorageReader \
  --project=my-project \
  --title="Custom Storage Reader" \
  --permissions=storage.objects.get,storage.objects.list,storage.buckets.get

# Grant role to a member
gcloud projects add-iam-policy-binding my-project \
  --member="group:data-team@example.com" \
  --role="roles/storage.objectViewer" \
  --condition='title=prod-only,expression=resource.name.startsWith("projects/_/buckets/prod-")'
```

### Service Accounts

Machine identities for GCP workloads:

**Types:**
- **Default service accounts** -- Auto-created per project (Compute Engine, App Engine). Over-privileged -- do not use.
- **User-managed** -- Created explicitly with specific permissions. Recommended.
- **Service agents** -- Google-managed accounts that services use to act on your resources.

**Best practices:**
- Create dedicated service accounts per workload (not shared)
- Grant minimum required roles
- Never export service account keys -- use Workload Identity or attached service accounts
- Use IAM Conditions to restrict service account impersonation
- Monitor service account key usage with IAM Recommender

```bash
# Create a service account
gcloud iam service-accounts create app-backend \
  --display-name="App Backend Service Account" \
  --project=my-project

# Grant role to service account
gcloud projects add-iam-policy-binding my-project \
  --member="serviceAccount:app-backend@my-project.iam.gserviceaccount.com" \
  --role="roles/storage.objectViewer"

# Impersonate a service account (for testing/admin)
gcloud config set auth/impersonate_service_account app-backend@my-project.iam.gserviceaccount.com
```

### Workload Identity Federation

Authenticate external workloads WITHOUT service account keys:

**Supported providers:**
- AWS (EC2 instance roles, ECS tasks)
- Azure (managed identities)
- GitHub Actions (OIDC tokens)
- Kubernetes (OIDC from non-GKE clusters)
- Any OIDC or SAML 2.0 identity provider

```bash
# Create workload identity pool
gcloud iam workload-identity-pools create github-pool \
  --location=global \
  --display-name="GitHub Actions Pool"

# Create provider for GitHub Actions
gcloud iam workload-identity-pools providers create-oidc github-provider \
  --location=global \
  --workload-identity-pool=github-pool \
  --issuer-uri="https://token.actions.githubusercontent.com" \
  --attribute-mapping="google.subject=assertion.sub,attribute.repository=assertion.repository" \
  --attribute-condition="assertion.repository == 'my-org/my-repo'"

# Grant permissions to federated identity
gcloud iam service-accounts add-iam-policy-binding \
  app-deploy@my-project.iam.gserviceaccount.com \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/projects/PROJECT_NUM/locations/global/workloadIdentityPools/github-pool/attribute.repository/my-org/my-repo"
```

### Organization Policies

Centralized constraints enforced across the resource hierarchy:

```bash
# Restrict resource locations
gcloud org-policies set-policy policy.yaml --organization=ORG_ID

# policy.yaml:
# constraint: constraints/gcp.resourceLocations
# listPolicy:
#   allowedValues:
#     - "in:us-locations"
#     - "in:eu-locations"

# Common constraints:
# constraints/iam.disableServiceAccountKeyCreation -- Prevent key export
# constraints/compute.vmExternalIpAccess -- Restrict public IPs on VMs
# constraints/gcp.resourceLocations -- Restrict deployment regions
# constraints/iam.allowedPolicyMemberDomains -- Restrict IAM to specific domains
# constraints/compute.requireShieldedVm -- Require Shielded VMs
```

### VPC Service Controls

Data exfiltration prevention perimeter:

- **Service perimeter** -- Boundary around GCP projects that restricts data movement
- **Protected services** -- BigQuery, Cloud Storage, GKE, and 100+ services
- **Ingress/Egress rules** -- Control access across the perimeter boundary
- **Access levels** -- Conditions for allowing access (IP range, device trust, identity)
- **Dry run mode** -- Test perimeter without enforcement

**Architecture:**
```
VPC Service Perimeter: "prod-perimeter"
  |-- Project: prod-data (BigQuery, GCS)
  |-- Project: prod-compute (GKE, GCE)
  |
  Ingress rules: Allow data-team@example.com from corporate IP range
  Egress rules: Allow export to specific approved external project
  
  Result: Data in prod-data CANNOT be copied to projects outside the perimeter
  unless an explicit egress rule allows it
```

### IAM Recommender

AI-powered recommendations for right-sizing permissions:

- Analyzes actual permission usage over 90 days
- Recommends removing unused permissions or replacing broad roles with narrower ones
- Provides role recommendations for service accounts and users
- Integrates with Security Command Center

```bash
# List recommendations
gcloud recommender recommendations list \
  --recommender=google.iam.policy.Recommender \
  --project=my-project \
  --location=global

# Apply a recommendation
gcloud recommender recommendations mark-claimed \
  --recommender=google.iam.policy.Recommender \
  --recommendation=RECOMMENDATION_ID \
  --project=my-project \
  --location=global
```

### IAM Conditions

Conditional role bindings based on attributes:

```
# Time-based access
expression: "request.time < timestamp('2024-12-31T00:00:00Z')"

# Resource name-based
expression: "resource.name.startsWith('projects/_/buckets/prod-')"

# Resource type-based  
expression: "resource.type == 'storage.googleapis.com/Bucket'"

# Combined conditions
expression: "resource.name.startsWith('projects/_/buckets/prod-') && request.time.getHours('America/New_York') >= 9 && request.time.getHours('America/New_York') <= 17"
```

### Chrome Enterprise Premium (BeyondCorp)

Zero trust access to applications:

- **Identity-Aware Proxy (IAP)** -- Protects web applications and VMs with identity and context verification
- **Access levels** -- Define conditions (IP range, device state, OS version, encryption status)
- **BeyondCorp connectors** -- Extend zero trust access to on-premises applications
- **Endpoint Verification** -- Collect device posture from endpoints

```bash
# Enable IAP for a backend service
gcloud compute backend-services update my-backend \
  --iap=enabled --global

# Create an access level
gcloud access-context-manager levels create corporate-device \
  --title="Corporate Device" \
  --basic-level-spec=level.yaml

# level.yaml:
# conditions:
#   - devicePolicy:
#       requireScreenlock: true
#       osConstraints:
#         - osType: DESKTOP_WINDOWS
#           requireVerifiedChromeOs: false
#     ipSubnetworks:
#       - "10.0.0.0/8"
```

## Common Pitfalls

1. **Using basic roles (Owner/Editor/Viewer)** -- These grant thousands of permissions. Use predefined or custom roles instead.
2. **Exporting service account keys** -- Keys are long-lived credentials that can be leaked. Use Workload Identity Federation or attached service accounts.
3. **allUsers / allAuthenticatedUsers** -- These open resources to anyone. Use with extreme caution and only for intentionally public resources.
4. **Not using groups** -- Binding roles to individual users is unmanageable at scale. Use Google Groups for access management.
5. **Ignoring IAM Recommender** -- Recommender identifies over-provisioned access. Review recommendations regularly.
6. **No organization policies** -- Without org policies, any project can create public resources, export keys, or deploy in any region.
7. **VPC Service Controls without dry run** -- Deploying service perimeters without dry run mode can break legitimate access patterns. Always test first.

## Official Vendor Sources
Cite and fetch only these domains for Google Cloud IAM; anything else needs owner vetting.
- Vendor: Google
- Domains: `cloud.google.com`, `docs.cloud.google.com`, `github.com/googleapis`
- Key pages: https://docs.cloud.google.com/docs/security/encryption/default-encryption , https://docs.cloud.google.com/docs/security/encryption-in-transit , https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap , https://docs.cloud.google.com/iam/docs/policy-types , https://cloud.google.com/beyondcorp-enterprise/docs/access-protection

## Post-Quantum Cryptography (PQC)

As of 2026-12, PQC for Google Cloud IAM is decided by Google's API front ends. Google states that googleapis.com endpoints negotiate hybrid ML-KEM, and these include `iam`, `sts`, and `iamcredentials.googleapis.com`. Google has announced no ML-DSA signing for service-account keys or Google-issued OIDC/ID tokens [UNVERIFIED: absence only].

- Always use client libraries and gcloud on a PQ-capable TLS runtime (Go 1.24+ with go.mod `go` >= 1.24, OpenSSL 3.5+; Java on JDK 27+ or 25.0.5+ (JEP 527)), or the hybrid offer falls back to classical.
- Prefer Workload Identity Federation and attached service accounts over exported service-account keys. Exported RSA keys are long-lived, while federated tokens are short-lived.
- Always validate Google-issued tokens against the published JWKS by `kid`, so a future signing-algorithm change does not break workloads.
- Treat external OIDC/SAML providers in workload and workforce pools as part of your quantum exposure. Their signing keys are your trust root.

Source: https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-04, wave-1 research). See the `pki` skill for standards.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.
