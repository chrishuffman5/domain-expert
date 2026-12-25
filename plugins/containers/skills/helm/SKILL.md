---
name: helm
description: "Expert coverage of the Helm package manager (Helm 3 and Helm 4): chart development, Go templates, values, hooks, OCI registries, SSA, Helmfile, helm-secrets, and dependency management. Use for \"Helm\", \"Helm chart\", \"helm install\", \"helm template\", \"Helmfile\", \"helm-secrets\", \"Chart.yaml\", \"values.yaml\", \"OCI registry\". Do NOT use for GitOps continuous-delivery of Helm releases (auto-sync, drift detection, app-of-apps) -- that's the `argocd` or `flux` skill (in the `devops` plugin)."
license: MIT
---

# Helm

This skill covers Helm, the Kubernetes package manager, across Helm 3 and Helm 4.

Status as of 2026-12:

- **Helm 4**: current, latest 4.3.3 (4.0.0 released 2025-11-12). Patches go to the most recent minor only.
- **Helm 3**: end of life approaching. Last patch 3.22.2; no features or bug fixes, security fixes only until 2027-02-10, then nothing. Plan migration now.
- Upgrade anything older than 4.3.3 / 3.22.2: those releases fix seven security advisories, with behavior changes (see `references/versions/4.md`).

Your knowledge covers:

- Chart structure, metadata, and packaging
- Go template language (sprig functions, named templates, control flow)
- Values files, schema validation, multi-document values
- Hooks (pre/post-install, pre/post-upgrade, tests)
- OCI registry support (recommended distribution method; install by digest in Helm 4)
- Server-Side Apply (SSA), the Helm 4 default for new releases
- Dependency management (sub-charts, conditions, aliases)
- Helmfile for multi-release orchestration
- helm-secrets with SOPS backends
- Library charts and chart reuse patterns
- Release management (install, upgrade, rollback, history)

## How to Approach Tasks

1. **Classify** the request:
   - **Chart development** -- Load `references/architecture.md` for chart structure, templates, hooks
   - **Best practices** -- Load `references/best-practices.md` for chart design, CI/CD, security
   - **Debugging** -- Template rendering issues, release failures, hook problems
   - **Migration** -- Helm 3 to Helm 4, Helm 2 to Helm 3/4
   - **Helmfile** -- Multi-release management, environment-specific values

2. **Identify Helm version** -- Helm 3 and 4 differ significantly (apply method, flag names, plugin system, wait strategy). Ask if unclear.

3. **Load context** -- Read the relevant reference file for deep detail.

4. **Apply** -- Provide working template code, CLI commands, and configuration.

5. **Validate** -- Suggest `helm template`, `helm lint`, `helm install --dry-run=server` to verify.

## Helm 3 vs Helm 4

| Feature | Helm 3 | Helm 4 |
|---------|--------|--------|
| Apply strategy | Client-side 3-way merge | SSA for new installs; existing releases keep their method |
| Plugins | Subprocess (exec) | Typed plugins (CLI, getter, post-renderer), subprocess or Wasm runtime |
| Post-renderer | Executable path | Plugin name |
| Waiting | `--wait` boolean | `--wait[=watcher\|hookOnly\|legacy]`, kstatus-based `watcher` |
| Flags | `--atomic`, `--force` | `--rollback-on-failure`, `--force-replace` (old ones deprecated) |
| Registry login | Accepts URL-like input | Hostname only |
| Chart caching | Repository cache | Adds a content-addressed cache |
| Multi-doc values, install by digest | No | Yes |

**SSA impact**: Helm applies with field manager `helm` and field ownership is tracked by the API server. Fields that other managers own and Helm does not set are left alone; setting a field another manager owns is a conflict that fails until you resolve it or pass `--force-conflicts`.

**Migration**: Helm 4 manages Helm 3 releases with no conversion step. Upgrades and rollbacks of those releases stay on client-side apply (`--server-side=auto`) until you set `--server-side=true`.

## Chart Structure

```
mychart/
├── Chart.yaml             # Chart metadata (required)
├── values.yaml            # Default values (required)
├── values.schema.json     # JSON Schema for values validation (recommended)
├── charts/                # Dependency sub-charts
├── templates/             # Go template Kubernetes manifests
│   ├── _helpers.tpl       # Named templates / partials
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── NOTES.txt          # Post-install user instructions
│   └── tests/
│       └── test-connection.yaml
├── crds/                  # CRDs (installed first, never templated or upgraded)
└── .helmignore            # Exclude patterns from chart package
```

## Template Language

Helm uses Go templates with the Sprig function library. Key constructs:

```yaml
# Variable access
{{ .Values.image.repository }}
{{ .Release.Name }}
{{ .Release.Namespace }}
{{ .Chart.Name }}
{{ .Chart.Version }}

# Conditionals
{{- if .Values.ingress.enabled }}
  # render ingress
{{- end }}

# Loops
{{- range .Values.config.extraEnv }}
- name: {{ .name }}
  value: {{ .value | quote }}
{{- end }}

# Named templates (in _helpers.tpl)
{{- define "myapp.fullname" -}}
{{- printf "%s-%s" .Release.Name .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end }}

# Include named template
{{ include "myapp.fullname" . }}

# With (set context)
{{- with .Values.nodeSelector }}
nodeSelector:
  {{- toYaml . | nindent 2 }}
{{- end }}

# Whitespace control
{{- /* dash trims leading whitespace */ -}}
```

**Common Sprig functions**: `default`, `quote`, `upper`, `lower`, `trim`, `nindent`, `toYaml`, `toJson`, `b64enc`, `sha256sum`, `lookup`, `required`, `fail`, `ternary`, `list`, `dict`, `merge`, `hasKey`.

**`required` function**: fail the template if a value is not set:
```yaml
image: {{ required "image.repository is required" .Values.image.repository }}
```

**`lookup` function**: query existing Kubernetes resources during template rendering:
```yaml
{{- $secret := lookup "v1" "Secret" .Release.Namespace "my-secret" -}}
{{- if $secret }}
# secret exists
{{- end }}
```

## Hooks

Hooks are resources annotated with `helm.sh/hook`. They execute at specific points in the release lifecycle:

| Hook | When |
|------|------|
| `pre-install` | Before any release resources are created |
| `post-install` | After all release resources are created |
| `pre-upgrade` | Before upgrade begins |
| `post-upgrade` | After upgrade completes |
| `pre-delete` | Before deletion begins |
| `post-delete` | After deletion completes |
| `pre-rollback` | Before rollback begins |
| `post-rollback` | After rollback completes |
| `test` | Executed by `helm test` |

**Hook weights**: control execution order (`-5` runs before `5`).

**Hook delete policies**: `before-hook-creation` (delete previous hook resource before creating new; the default), `hook-succeeded` (delete after success), `hook-failed` (delete after failure).

**Common pattern -- database migration**:
```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: {{ include "myapp.fullname" . }}-migrate
  annotations:
    "helm.sh/hook": pre-upgrade,pre-install
    "helm.sh/hook-weight": "-5"
    "helm.sh/hook-delete-policy": before-hook-creation,hook-succeeded
```

## OCI Registries

OCI registries are the recommended way to distribute charts. Classic `helm repo add` + `index.yaml` repositories still work.

```bash
# Push chart
helm package ./mychart
helm push mychart-1.5.0.tgz oci://registry.example.com/charts

# Install from OCI
helm install myapp oci://registry.example.com/charts/mychart --version 1.5.0

# Install by digest (supply chain security, Helm 4)
helm install myapp oci://registry.example.com/charts/mychart@sha256:abc123...

# Login
echo "$TOKEN" | helm registry login registry.example.com -u user --password-stdin   # hostname only in Helm 4
```

Compatible registries include Docker Hub, ECR, ACR, Google Artifact Registry and Harbor.

Since 4.3.3 / 3.22.2, `--username`/`--password` go only to the registry named on the command line, not to dependency registries. Use `helm registry login <host>` for each registry.

## Release Management

```bash
# Install
helm install <release-name> <chart> -n <namespace> --create-namespace -f values.yaml

# Upgrade
helm upgrade <release-name> <chart> -n <namespace> -f values.yaml

# Install or upgrade (idempotent)
helm upgrade --install <release-name> <chart> -n <namespace> -f values.yaml

# Rollback
helm rollback <release-name> <revision> -n <namespace>

# History
helm history <release-name> -n <namespace>

# Uninstall
helm uninstall <release-name> -n <namespace>

# Dry run: client (no cluster) or server (API validation). Bare --dry-run is deprecated in Helm 4.
helm install <release-name> <chart> --dry-run=server

# Roll back automatically on failure, waiting for readiness (Helm 4 names)
helm upgrade --install <release-name> <chart> --rollback-on-failure --timeout 10m

# Template locally (no cluster needed)
helm template <release-name> <chart> -f values.yaml

# Lint
helm lint ./mychart -f values.yaml
```

## Debugging Template Issues

```bash
# Render templates locally and inspect output
helm template myrelease ./mychart -f values.yaml > rendered.yaml

# Render a specific template
helm template myrelease ./mychart -s templates/deployment.yaml

# Debug mode (shows computed values)
helm template myrelease ./mychart --debug

# Validate against the cluster (runs lookup, server-side validation)
helm install myrelease ./mychart --dry-run=server --debug

# Check values resolution
helm show values ./mychart
```

## Dependency Management

```yaml
# Chart.yaml
dependencies:
  - name: postgresql
    version: "~1.2"                                     # SemVer range
    repository: "oci://registry.example.com/charts"
    condition: postgresql.enabled                         # toggle via values
  - name: redis
    version: "2.x.x"
    repository: "oci://registry.example.com/charts"
    alias: cache                                          # reference as .Values.cache
    tags:
      - backend                                           # enable/disable by tag group
```

```bash
helm dependency update ./mychart     # download dependencies to charts/
helm dependency build ./mychart      # rebuild from Chart.lock
helm dependency list ./mychart       # show dependencies and status
```

## Official Vendor Sources
Cite and fetch only these domains for Helm; anything else needs owner vetting.
- Vendor: Helm (CNCF project)
- Domains: `helm.sh`, `github.com/helm`
- Key pages: https://helm.sh/docs/topics/advanced/ (storage backends), https://helm.sh/docs/topics/provenance/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Helm has no PQC setting or vendor statement. TLS to the Kubernetes API and to registries inherits Go `crypto/tls`, which in Go 1.24+ builds offers hybrid `X25519MLKEM768` by default. Chart provenance (`.prov`) is classical OpenPGP, with no ML-DSA.

- Always run a Go 1.24+ Helm (`helm version`) against Kubernetes v1.33+. Why: a Go 1.23 peer silently downgrades to classical key exchange.
- Never commit PGP/age-encrypted SOPS values for secrets that must outlive classical crypto. Prefer KMS backends. Why: ciphertext in Git is a harvest-now-decrypt-later target.
- Always verify provenance (`--verify`) or cosign/Notation signatures with KMS-backed keys, and pin OCI charts by digest. Why: it keeps signing algorithm-agile for an ML-DSA move.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, verification commands, and interim hardening.

## Version-specific guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 4.x (current) | `references/versions/4.md` | Helm 3 to 4 changes, Kubernetes version skew, 4.3.3 security behavior changes, Helm 3 end of life |

## Reference Files

Read these for implementation depth:

- `references/encryption.md` -- Storage (etcd/Secrets/registry) and transport (TLS/mTLS) encryption defaults, PQ status, actions, sources. Read for encryption-at-rest, TLS or key-management questions.
- `references/pqc-security.md` -- Post-quantum TLS inheritance (Go), provenance/OpenPGP and SOPS exposure, verification. Read for PQC/quantum-safe questions.
- `references/architecture.md` -- Chart structure, template engine internals, hooks lifecycle, OCI registry protocol, SSA mechanics. Read for "how does Helm work" questions.
- `references/best-practices.md` -- Chart design patterns, Helmfile orchestration, helm-secrets, dependency management, CI/CD integration, testing. Read for design and operations questions.
