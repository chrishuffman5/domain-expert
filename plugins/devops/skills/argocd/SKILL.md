---
name: argocd
description: "Covers Argo CD across all versions: Application and ApplicationSet CRDs, sync policies, app-of-apps pattern, RBAC, SSO integration, multi-cluster management, sync waves, and Argo Rollouts. WHEN: \"ArgoCD\", \"Argo CD\", \"argocd\", \"Application CRD\", \"ApplicationSet\", \"app-of-apps\", \"sync wave\", \"Argo Rollouts\", \"argocd sync\", \"argocd app\", \"ArgoCD RBAC\", \"ArgoCD SSO\"."
license: MIT
---

# Argo CD Expert

This skill covers Argo CD. Supported lines are 3.6, 3.5 and 3.4 (latest 3.6.7, 15 December 2026); 3.3 and older, including all 2.x, are end of life. Latest Argo Rollouts is 1.11.0. Argo CD is a declarative, GitOps continuous delivery tool for Kubernetes. It continuously monitors running applications and compares their live state against the desired state defined in Git. When a question is version-specific, read the matching file under `references/versions/`.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for sync failures, health issues, and connectivity problems
   - **Architecture** -- Load `references/architecture.md` for component internals, controller design, and multi-cluster patterns
   - **Best practices** -- Load `references/best-practices.md` for application design, RBAC, multi-tenancy, and performance

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Apply ArgoCD-specific reasoning. Consider sync policy, health status, resource hooks, and project restrictions.

4. **Recommend** -- Provide Application/ApplicationSet YAML examples and `argocd` CLI commands.

5. **Verify** -- Suggest validation (`argocd app diff`, `argocd app get`, sync status in UI).

## Core Concepts

### Application CRD

```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: myapp
  namespace: argocd
spec:
  project: default

  source:
    repoURL: https://github.com/org/config-repo.git
    targetRevision: main
    path: overlays/production

  destination:
    server: https://kubernetes.default.svc
    namespace: myapp

  syncPolicy:
    automated:
      prune: true           # Delete resources removed from Git
      selfHeal: true        # Revert manual changes
      allowEmpty: false     # Don't sync if source is empty
    syncOptions:
      - CreateNamespace=true
      - PrunePropagationPolicy=foreground
      - PruneLast=true
    retry:
      limit: 5
      backoff:
        duration: 5s
        factor: 2
        maxDuration: 3m
```

### Sync Status

| Status | Meaning |
|---|---|
| **Synced** | Live state matches desired state in Git |
| **OutOfSync** | Live state differs from Git (need to sync) |
| **Unknown** | ArgoCD cannot determine status |

### Health Status

| Status | Meaning |
|---|---|
| **Healthy** | Resource is functioning correctly |
| **Progressing** | Resource is not yet healthy but working toward it |
| **Degraded** | Resource has errors |
| **Suspended** | Resource is paused (e.g., a paused rollout or suspended Job) |
| **Missing** | Resource defined in Git but doesn't exist in cluster (at app level, only when all are missing, 3.4+) |
| **Unknown** | Health could not be assessed |

### Sync Waves and Phases

Control the order of resource application:

```yaml
# Lower wave numbers sync first
apiVersion: v1
kind: Namespace
metadata:
  name: myapp
  annotations:
    argocd.argoproj.io/sync-wave: "-1"    # Create namespace first
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
  annotations:
    argocd.argoproj.io/sync-wave: "0"     # Then deploy app
---
apiVersion: batch/v1
kind: Job
metadata:
  name: db-migrate
  annotations:
    argocd.argoproj.io/hook: PreSync      # Run before the sync
    argocd.argoproj.io/sync-wave: "-1"    # Order within the PreSync phase
    argocd.argoproj.io/hook-delete-policy: HookSucceeded
```

Waves order resources within a phase, so a PreSync hook cannot depend on a Sync-phase resource.

### Resource Hooks

| Hook | When |
|---|---|
| `PreSync` | Before the sync operation |
| `Sync` | During the sync (with other resources) |
| `PostSync` | After all resources are synced and healthy |
| `SyncFail` | When sync operation fails |
| `Skip` | Skip this resource during sync |
| `PreDelete` | Before the Application's resources are deleted (3.3+) |
| `PostDelete` | After all Application resources are deleted |

## ApplicationSet

ApplicationSet generates Application CRDs from templates and generators:

```yaml
apiVersion: argoproj.io/v1alpha1
kind: ApplicationSet
metadata:
  name: myapp
  namespace: argocd
spec:
  goTemplate: true
  goTemplateOptions: ["missingkey=error"]
  generators:
    - clusters:
        selector:
          matchLabels:
            env: production

  template:
    metadata:
      name: '{{.name}}-myapp'
    spec:
      project: default
      source:
        repoURL: https://github.com/org/config-repo.git
        targetRevision: main
        path: 'overlays/{{.metadata.labels.env}}'
      destination:
        server: '{{.server}}'
        namespace: myapp
```

### Generator Types

| Generator | Source | Use Case |
|---|---|---|
| **List** | Static list of key-value pairs | Known set of environments |
| **Clusters** | ArgoCD-registered clusters | Multi-cluster deployment |
| **Git Directory** | Directories in a Git repo | Monorepo with per-app directories |
| **Git File** | JSON/YAML files in Git | Config-driven application generation |
| **Matrix** | Cartesian product of 2 generators | Cluster × environment combinations |
| **Merge** | Merge results of multiple generators | Combine with overrides |
| **Pull Request** | Open PRs in a repo | Ephemeral preview environments |
| **SCM Provider** | Repositories in a GitHub org/GitLab group | Org-wide standardized deployment |
| **Cluster Decision Resource** | A custom resource that picks clusters | External placement logic |
| **Plugin** | Your own HTTP service | Custom discovery |
| **OCI** (3.6+) | Files or directories in an OCI artifact | Config shipped as OCI |

## App-of-Apps Pattern

```yaml
# Root Application that manages other Applications
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: root
  namespace: argocd
spec:
  project: default
  source:
    repoURL: https://github.com/org/config-repo.git
    path: argocd-apps/    # Directory containing Application YAMLs
  destination:
    server: https://kubernetes.default.svc
    namespace: argocd
```

```
argocd-apps/
├── monitoring.yaml      # Application CRD for monitoring stack
├── logging.yaml         # Application CRD for logging stack
├── myapp.yaml           # Application CRD for business app
└── cert-manager.yaml    # Application CRD for cert-manager
```

## Projects (Multi-Tenancy)

```yaml
apiVersion: argoproj.io/v1alpha1
kind: AppProject
metadata:
  name: team-frontend
  namespace: argocd
spec:
  description: "Frontend team applications"

  sourceRepos:
    - 'https://github.com/org/frontend-*'

  destinations:
    - namespace: 'frontend-*'
      server: https://kubernetes.default.svc

  clusterResourceWhitelist:
    - group: ''
      kind: Namespace

  namespaceResourceBlacklist:
    - group: ''
      kind: ResourceQuota

  roles:
    - name: developer
      policies:
        - p, proj:team-frontend:developer, applications, get, team-frontend/*, allow
        - p, proj:team-frontend:developer, applications, sync, team-frontend/*, allow
      groups:
        - frontend-developers    # OIDC group mapping
```

## CLI Reference

```bash
# Application management
argocd app create myapp --repo https://github.com/org/repo.git --path overlays/prod --dest-server https://kubernetes.default.svc --dest-namespace myapp
argocd app list
argocd app get myapp
argocd app sync myapp
argocd app diff myapp
argocd app delete myapp

# Sync with specific revision
argocd app sync myapp --revision v1.2.3

# Sync with prune
argocd app sync myapp --prune

# Rollback
argocd app rollback myapp <history-id>
argocd app history myapp

# Cluster management
argocd cluster add my-context --name production
argocd cluster list

# Repository management
argocd repo add git@github.com:org/repo.git --ssh-private-key-path ~/.ssh/id_ed25519
argocd repo list
```

## Official Vendor Sources
Cite and fetch only these domains for Argo CD; anything else needs owner vetting.
- Vendor: Argo Project (CNCF)
- Domains: `argo-cd.readthedocs.io`, `github.com/argoproj`
- Embedded runtime: `go.dev` (Go `crypto/tls`)
- Key pages: https://argo-cd.readthedocs.io/en/stable/operator-manual/tls/, https://argo-cd.readthedocs.io/en/stable/operator-manual/security/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Argo CD has no PQC setting; its components are Go, so TLS (API/UI, cluster API calls, HTTPS Git, registries) offers hybrid `X25519MLKEM768` by default only when built with Go 1.24+ and a `go.mod` `go` line >= 1.24, and only if the peer supports it. SSO tokens, GPG commit verification, and SSH deploy keys remain classical.

- Always run Argo CD and the `argocd` CLI on a Go 1.24+ build (`argocd version` shows `GoVersion`) and manage clusters on Kubernetes v1.33+; mixed Go generations silently fall back to classical.
- Never pin argocd-server or repo-server to TLS 1.2; hybrid groups exist only in TLS 1.3. If an Ingress or load balancer terminates TLS, configure its PQ policy there.
- Prefer HTTPS Git (Go TLS) until the repo-server SSH path is confirmed PQ; generate deploy keys as Ed25519, not RSA.
- Keep secret values out of manifests (External Secrets, SOPS with PQ age recipients or symmetric cloud KMS); Git and API traffic are harvest-now-decrypt-later targets.

Read `references/pqc-security.md` for the exposure inventory, configuration, and verification commands. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Status (December 2026) | Reference | Highlights |
|---|---|---|---|
| 3.6 | Latest 3.6.7 | `references/versions/3.6.md` | OCI generator, `rollback` RBAC action, Server-Side Diff with SSA, Helm 4.3 |
| 3.5 | Supported, 3.5.13 | `references/versions/3.5.md` | Helm 4, Source Integrity, repo-server mTLS, `syncOverrun` |
| 3.4 | Supported, 3.4.19 | `references/versions/3.4.md` | Cluster version format, `Missing` health change, app-level prune/delete options |
| 3.1 - 3.3 | End of life | `references/versions/3.1-3.3.md` | OCI sources, `PreDelete` hooks, server-side upgrade requirement, 2.x to 3.0 checks |

Upgrade with `kubectl apply --server-side --force-conflicts` (required since 3.3).

## Reference Files

- `references/architecture.md` — ArgoCD components (API server, repo server, application controller, Redis, Dex), reconciliation loop, manifest generation, caching
- `references/best-practices.md` — Application design patterns, RBAC configuration, SSO integration, performance tuning, multi-cluster strategies, secret management
- `references/diagnostics.md` — Sync failures, health check issues, connectivity problems, performance debugging, common error messages
- `references/pqc-security.md` — Post-quantum exposure inventory, inherited PQC status, configuration, verification, interim hardening
- `references/encryption.md` — Secrets at rest, TLS flags and inter-component TLS, Redis, PQ status, actions, sources

## Diagnostic Scripts

Ready-made argocd CLI triage scripts (read-only) in `scripts/`.

- `scripts/01-app-health.sh` -- Fleet-wide not-Healthy/not-Synced triage with state decoding
- `scripts/02-sync-failures.sh` -- One app's operation state, failing resources, sync history
