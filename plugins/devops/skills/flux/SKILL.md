---
name: flux
description: "Covers Flux CD v2: GitRepository, Kustomization, HelmRelease, source controllers, image automation, notification controller, multi-tenancy, and Flagger integration. WHEN: \"Flux\", \"Flux CD\", \"flux bootstrap\", \"GitRepository\", \"Kustomization CRD\", \"HelmRelease\", \"HelmRepository\", \"source-controller\", \"flux reconcile\", \"Flagger\", \"flux image\"."
license: MIT
---

# Flux CD Expert

This skill covers Flux CD v2. Latest is 2.10.2 (10 December 2026); supported minors are 2.10, 2.9 and 2.8. Flux is a set of continuous delivery controllers for Kubernetes that reconcile the cluster state against desired state stored in Git repositories, Helm charts, OCI artifacts, and S3-compatible buckets.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for reconciliation failures, source errors, and connectivity issues
   - **Architecture** -- Load `references/architecture.md` for controller design, reconciliation loop, source types, and multi-tenancy model
   - **Best practices** -- Load `references/best-practices.md` for repository structure, Helm/Kustomize patterns, security, and scaling

2. **Load context** -- Read the relevant reference file.

3. **Analyze** -- Apply Flux-specific reasoning. Consider source type, reconciliation interval, dependency ordering, and namespace scoping.

4. **Recommend** -- Provide Flux CRD YAML examples and `flux` CLI commands.

5. **Verify** -- Suggest validation (`flux get all`, `flux reconcile`, `flux logs`).

## Core Concepts

### Flux Components

| Controller | CRDs | Purpose |
|---|---|---|
| **Source Controller** | GitRepository, HelmRepository, HelmChart, OCIRepository, Bucket | Fetch artifacts from external sources |
| **Kustomize Controller** | Kustomization | Apply Kustomize overlays and plain YAML |
| **Helm Controller** | HelmRelease | Manage Helm chart releases |
| **Notification Controller** | Provider, Alert, Receiver | Send/receive notifications and webhooks |
| **Image Reflector** | ImageRepository, ImagePolicy | Scan container registries for new tags |
| **Image Automation** | ImageUpdateAutomation | Automatically update image tags in Git |
| **Source Watcher** | ArtifactGenerator | Compose and split source artifacts (optional) |

### Bootstrap

```bash
# Bootstrap Flux with GitHub
flux bootstrap github \
  --owner=my-org \
  --repository=fleet-config \
  --branch=main \
  --path=clusters/production \
  --personal

# Bootstrap with GitLab
flux bootstrap gitlab \
  --owner=my-group \
  --repository=fleet-config \
  --branch=main \
  --path=clusters/production
```

The two image controllers and source-watcher are not installed by default. For image automation add `--components-extra=image-reflector-controller,image-automation-controller --read-write-key`. Bootstrap uses an SSH deploy key unless `--token-auth` is set.

Bootstrap:
1. Creates the Git repository (if it doesn't exist)
2. Installs Flux controllers in the cluster
3. Configures Flux to manage itself from the repository
4. Creates the initial Kustomization pointing to `--path`

### Source: GitRepository

```yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: app-config
  namespace: flux-system
spec:
  interval: 5m
  url: https://github.com/org/config-repo.git
  ref:
    branch: main
  secretRef:
    name: git-credentials    # HTTPS token (SSH needs an ssh:// URL)
  ignore: |
    # Ignore files not relevant to deployment
    /*.md
    /docs/
```

### Kustomization (Flux CRD)

```yaml
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: myapp
  namespace: flux-system
spec:
  interval: 10m
  targetNamespace: myapp
  sourceRef:
    kind: GitRepository
    name: app-config
  path: ./overlays/production
  prune: true                    # Delete resources removed from Git
  timeout: 5m
  retryInterval: 2m
  wait: true                     # Health-check everything applied
  force: false                   # true replaces resources on immutable field changes
  # healthChecks: list specific objects instead; ignored when wait is true
  dependsOn:
    - name: cert-manager         # Wait for cert-manager to be ready
    - name: database             # Wait for database to be ready
  postBuild:
    substitute:
      ENVIRONMENT: production
    substituteFrom:
      - kind: ConfigMap
        name: cluster-config
```

**Important**: Flux's `Kustomization` CRD is different from Kubernetes' `Kustomization` (`kustomize.config.k8s.io/v1beta1`). Flux's version wraps Kustomize and adds reconciliation, health checks, and dependency management.

### HelmRelease

```yaml
apiVersion: helm.toolkit.fluxcd.io/v2
kind: HelmRelease
metadata:
  name: ingress-nginx
  namespace: flux-system
spec:
  interval: 30m
  chart:
    spec:
      chart: ingress-nginx
      version: '4.x'              # Semver range
      sourceRef:
        kind: HelmRepository
        name: ingress-nginx
      interval: 12h               # How often to check for new chart versions
  values:
    controller:
      replicaCount: 3
      resources:
        requests:
          cpu: 200m
          memory: 256Mi
  valuesFrom:
    - kind: ConfigMap
      name: ingress-values
      valuesKey: overrides.yaml
  upgrade:
    remediation:
      retries: 3
      remediateLastFailure: true
  rollback:
    cleanupOnFail: true
  test:
    enable: true                  # Run Helm tests after install/upgrade
  install:
    createNamespace: true
  uninstall:
    keepHistory: false
```

### HelmRepository

```yaml
apiVersion: source.toolkit.fluxcd.io/v1
kind: HelmRepository
metadata:
  name: ingress-nginx
  namespace: flux-system
spec:
  interval: 24h
  url: https://kubernetes.github.io/ingress-nginx
  type: default    # 'oci' is in maintenance mode; prefer OCIRepository for OCI charts
```

## Image Automation

Automatically update container image tags in Git when new images are pushed:

```yaml
# 1. Scan registry for tags
apiVersion: image.toolkit.fluxcd.io/v1
kind: ImageRepository
metadata:
  name: myapp
  namespace: flux-system
spec:
  image: ghcr.io/org/myapp
  interval: 5m
---
# 2. Define policy for selecting tags
apiVersion: image.toolkit.fluxcd.io/v1
kind: ImagePolicy
metadata:
  name: myapp
  namespace: flux-system
spec:
  imageRepositoryRef:
    name: myapp
  policy:
    semver:
      range: '>=1.0.0'
---
# 3. Automate Git updates
apiVersion: image.toolkit.fluxcd.io/v1
kind: ImageUpdateAutomation
metadata:
  name: app-config
  namespace: flux-system
spec:
  interval: 30m
  sourceRef:
    kind: GitRepository
    name: app-config
  git:
    checkout:
      ref:
        branch: main
    commit:
      author:
        name: fluxcdbot
        email: flux@example.com
      messageTemplate: 'Update image {{ range .Changed.Changes }}{{ .OldValue }} -> {{ .NewValue }}{{ end }}'
    push:
      branch: main
  update:
    path: ./overlays/production
    strategy: Setters
```

Mark fields in YAML for auto-update:

```yaml
spec:
  containers:
    - name: myapp
      image: ghcr.io/org/myapp:1.2.3  # {"$imagepolicy": "flux-system:myapp"}
```

## Dependency Ordering

```yaml
# cert-manager must be ready before apps
apiVersion: kustomize.toolkit.fluxcd.io/v1
kind: Kustomization
metadata:
  name: myapp
  namespace: flux-system
spec:            # interval, sourceRef, path and prune omitted
  dependsOn:
    - name: cert-manager
    - name: database
  # myapp won't reconcile until cert-manager and database are Ready
```

## Notifications

```yaml
# Provider: where to send notifications
apiVersion: notification.toolkit.fluxcd.io/v1
kind: Provider
metadata:
  name: slack
  namespace: flux-system
spec:
  type: slack
  channel: deployments
  secretRef:
    name: slack-webhook-url
---
# Alert: what events to notify about
apiVersion: notification.toolkit.fluxcd.io/v1
kind: Alert
metadata:
  name: deployments
  namespace: flux-system
spec:
  providerRef:
    name: slack
  eventSeverity: info
  eventSources:
    - kind: Kustomization
      name: '*'
    - kind: HelmRelease
      name: '*'
```

## CLI Reference

```bash
# Status
flux get all                          # All resources
flux get kustomizations               # Kustomizations
flux get helmreleases                 # HelmReleases
flux get sources git                  # Git sources

# Reconciliation
flux reconcile source git app-config  # Force Git pull
flux reconcile kustomization myapp    # Force Kustomize apply
flux reconcile helmrelease nginx      # Force Helm upgrade

# Debugging
flux logs                             # All controller logs
flux logs --kind=Kustomization        # Filtered by kind
flux events                           # Recent events

# Suspend/Resume
flux suspend kustomization myapp      # Pause reconciliation
flux resume kustomization myapp       # Resume

# Export (backup)
flux export source git --all > sources.yaml
flux export kustomization --all > kustomizations.yaml

# Health check
flux check                            # Verify Flux installation
flux check --pre                      # Pre-flight checks

# API upgrades
flux migrate                          # Objects in the cluster
flux migrate -f ./clusters            # Manifests in Git
```

## Official Vendor Sources
Cite and fetch only these domains for Flux; anything else needs owner vetting.
- Vendor: Flux project (CNCF); embedded components: SOPS (CNCF), Go
- Domains: `fluxcd.io`, `github.com/fluxcd`, `github.com/getsops`, `go.dev`
- Key pages: https://github.com/getsops/sops/blob/main/CHANGELOG.md, https://go.dev/doc/godebug

## Post-Quantum Cryptography (PQC)

As of 2026-12, Flux has no PQC setting; its controllers are Go clients, so TLS to Git hosts, registries, buckets, and the Kubernetes API offers hybrid `X25519MLKEM768` by default only when built with Go 1.24+ (main module `go.mod` `go` >= 1.24) and when the remote side supports it. SOPS decryption is the biggest exposure: secrets encrypted in Git to classical age/PGP/RSA recipients are harvest-now-decrypt-later targets.

- Always move SOPS recipients to PQ age keys (`age1pq1...`, SOPS 3.12+, age 1.3+) or symmetric cloud KMS, after confirming your kustomize-controller release decrypts them; rotate secrets that sat in Git under classical recipients.
- Prefer HTTPS Git over SSH deploy keys until the source-controller SSH KEX is confirmed PQ.
- Keep Flux, kubectl, and clusters on the same Go generation (Kubernetes v1.33+); mixed versions fall back to classical silently.
- Verify OCI artifacts with cosign/notation using KMS-backed keys so the signature algorithm can change later; signatures are classical today.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the exposure inventory, SOPS migration steps, and verification commands.

## Versions and APIs

| Version | Latest | Tested Kubernetes at GA | Reference |
|---|---|---|---|
| 2.10 | 2.10.2 | 1.35 - 1.37 | `references/versions/2.10.md` |
| 2.9 | 2.9.6 | 1.34 - 1.36 | `references/versions/2.9.md` |
| 2.8 | 2.8.8 | 1.33 - 1.35 | `references/versions/2.8.md` |
| 2.7 and older | End of life | | |

Always use GA APIs: `source` `kustomize` `image` `notification` at `v1`, `helm` at `v2`. Removed: `v1beta1`/`v2beta1` (2.7), source and kustomize `v1beta2` and helm `v2beta2` (2.8), image and notification `v1beta2` (2.9). `notification/v1beta3` is deprecated (2.10).

## Reference Files

- `references/architecture.md` — Controller design, reconciliation loop, source types, artifact storage, multi-tenancy model
- `references/best-practices.md` — Repository structure, Kustomize/Helm patterns, multi-cluster, security, dependency management
- `references/diagnostics.md` — Reconciliation failures, source errors, Helm release issues, image automation problems
- `references/pqc-security.md` — Post-quantum exposure inventory, inherited PQC status, configuration, verification, interim hardening
- `references/encryption.md` — Storage (secrets at rest) and transport encryption, post-quantum status, actions, vendor sources
