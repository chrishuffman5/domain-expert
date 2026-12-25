---
name: gitops
description: "Routes GitOps requests to the correct technology skill and compares ArgoCD and Flux for Kubernetes continuous delivery. WHEN: \"GitOps\", \"GitOps comparison\", \"ArgoCD vs Flux\", \"pull-based deployment\", \"continuous reconciliation\", \"Kubernetes delivery\", \"which GitOps tool\", \"GitOps strategy\". Do NOT use for ArgoCD- or Flux-specific syntax or debugging — use the `argocd` or `flux` skill directly."
license: MIT
---

# GitOps Router

This skill routes GitOps requests to the right technology skill and covers cross-tool comparison. Determine which technology best matches the request, then read that skill's SKILL.md for implementation depth.

## Decision Matrix

| Signal | Skill |
|--------|----------|
| ArgoCD, Application, ApplicationSet, app-of-apps, sync waves, ArgoCD UI | `argocd` |
| Flux, GitRepository, Kustomization, HelmRelease, source-controller, Flagger | `flux` |
| GitOps comparison, "which tool", pull-based delivery strategy | Handle directly (below) |

## How to Route

1. **Extract technology signals** — product names, CRDs, CLI tools, UI references.
2. **Comparison requests** — handle directly using the framework below.
3. **Ambiguous requests** — if the user says "set up GitOps" without specifying a tool, gather context (existing stack, team preferences, multi-cluster needs) before routing.
4. **Generic GitOps** — questions about GitOps principles (not tool-specific) are handled here.

## GitOps Fundamentals

Load `references/concepts.md` when the user needs foundational understanding of GitOps patterns.

## ArgoCD vs Flux Comparison

As of December 2026: Argo CD 3.6.7 (supported 3.6, 3.5, 3.4); Flux 2.10.2 (supported 2.10, 2.9, 2.8).

### Architecture

| Dimension | ArgoCD | Flux |
|---|---|---|
| **Model** | App-centric (Application CRD) | Source-centric (GitRepository + Kustomization) |
| **UI** | Built-in web UI with app visualization | No UI in core Flux (Flux Operator Web UI, Headlamp plugin, Capacitor as add-ons) |
| **CLI** | `argocd` CLI | `flux` CLI |
| **Install** | Helm chart or `kubectl apply` manifests | `flux bootstrap` (self-manages) |
| **Multi-cluster** | ApplicationSet with cluster generator | Flux on each cluster, or remote apply via `.spec.kubeConfig` |
| **RBAC** | Built-in RBAC (projects, roles, SSO) | Kubernetes RBAC (native) |
| **Drift detection** | Real-time diff with auto-heal option | Continuous reconciliation (configurable interval) |
| **Notifications** | Built-in (Slack, webhook, email, GitHub) | Notification Controller (separate component) |

### Feature Comparison

| Feature | ArgoCD | Flux |
|---|---|---|
| **Helm support** | Native (renders Helm charts) | HelmRelease CRD (full lifecycle) |
| **Kustomize** | Native (renders kustomizations) | Kustomization CRD (native) |
| **Plain manifests** | Yes (directory of YAML) | Yes (via Kustomization) |
| **OCI sources** | OCI artifacts (3.1+) and Helm OCI | OCIRepository artifacts, including Helm charts |
| **Image automation** | Argo CD Image Updater (separate argoproj-labs project, 1.x) | Image Reflector + Automation controllers (GA since 2.7) |
| **Progressive delivery** | Argo Rollouts (separate project) | Flagger (separate project) |
| **Dependency ordering** | Sync waves + sync phases | `dependsOn` field in Kustomization |
| **Health checks** | Built-in health assessment | Built-in readiness checks |
| **Webhook receivers** | Webhook triggers | Receiver controller |
| **Multi-tenancy** | AppProject isolation | Namespace-scoped resources + RBAC |

### When to Choose

| Scenario | Recommended | Why |
|---|---|---|
| **Team needs a UI** | ArgoCD | Built-in web dashboard with app topology visualization |
| **Multi-cluster at scale** | ArgoCD | ApplicationSet generators for cluster/git/list/matrix |
| **Lightweight, composable** | Flux | Smaller footprint, modular controllers |
| **Helm-heavy workflows** | Flux | HelmRelease CRD with full lifecycle management (rollback, test) |
| **Enterprise RBAC/SSO** | ArgoCD | Built-in RBAC with SSO integration (OIDC, SAML, LDAP) |
| **Image auto-update** | Flux | Image automation is part of the Flux distribution (optional controllers) |
| **Already using Helm/Kustomize** | Either | Both support Helm and Kustomize natively |
| **Bootstrap from scratch** | Flux | `flux bootstrap` self-manages and creates its own Git repo structure |

## GitOps Principles

1. **Declarative** — The entire system described declaratively in version-controlled files
2. **Versioned and immutable** — Git is the single source of truth for desired state
3. **Pulled automatically** — Software agents pull desired state (not pushed by CI)
4. **Continuously reconciled** — Agents detect and correct drift automatically

### GitOps Workflow

```
Developer ──(commits YAML)──> Git Repository
                                    │
                              ┌─────▼─────┐
                              │  GitOps    │  (ArgoCD or Flux)
                              │  Agent     │
                              │  in cluster│
                              └─────┬─────┘
                                    │
                              ┌─────▼─────┐
                              │ Kubernetes │  Reconcile desired vs actual
                              │  Cluster   │
                              └───────────┘
```

### CI + GitOps (Hybrid Pattern)

```
Developer pushes code
        │
        ▼
┌──────────────┐
│   CI Pipeline │  Build, test, create image, push to registry
│  (GH Actions) │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  Update Git   │  CI updates image tag in deployment repo
│  (manifest    │  (or image automation does this)
│   repo)       │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  GitOps Agent │  Detects change, syncs to cluster
│  (ArgoCD/Flux)│
└──────────────┘
```

## Anti-Patterns

1. **CI-driven kubectl apply** — Push-based deployment bypasses GitOps benefits (audit trail, drift detection, declarative state).
2. **Storing secrets in Git** — Even with SealedSecrets or SOPS, consider external secret managers (ExternalSecrets Operator).
3. **Monorepo for app code + manifests** — Separate application code from deployment manifests. CI changes shouldn't trigger GitOps reconciliation.
4. **No progressive delivery** — Deploying everything at once is risky. Use Argo Rollouts or Flagger for canary/blue-green.
5. **Ignoring drift** — If you disable auto-heal/self-repair, manual changes will accumulate. Either commit them or auto-revert them.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

GitOps moves secrets and manifests through Git, registries, and the Kubernetes API, so quantum exposure is mostly harvest-now-decrypt-later on those links plus whatever ciphertext you commit.

- Argo CD and Flux are Go: TLS offers hybrid `X25519MLKEM768` only with Go 1.24+ builds (main module `go.mod` `go` >= 1.24) and Kubernetes v1.33+ peers. Keep all components on the same Go generation.
- Never treat secrets encrypted in Git to classical recipients (age X25519, PGP, Sealed Secrets controller keys [UNVERIFIED: algorithm], Azure Key Vault RSA wrapping) as long-term safe; prefer PQ age recipients (SOPS 3.12+) or symmetric cloud KMS, or keep secrets out of Git with External Secrets.
- Commit and artifact signatures (GPG, cosign, notation) are classical; use KMS-backed keys so the algorithm can change.
- Details: `argocd` and `flux` skills; SOPS specifics in the security plugin's `sops` skill.

## Reference Files

- `references/concepts.md` — GitOps theory, repository strategies (mono vs poly, app vs config), secret management patterns, multi-cluster strategies, progressive delivery
