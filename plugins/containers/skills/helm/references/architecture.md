# Helm Architecture Reference

Deep technical detail on Helm internals, chart structure, template rendering, hooks, OCI registries, and SSA.

---

## Chart Metadata (Chart.yaml)

```yaml
apiVersion: v2                 # Required. v2 for Helm 3/4 charts. v1 is legacy Helm 2. v3 is experimental in Helm 4.
name: myapp                    # Required. Chart name.
description: My application    # Optional. One-line summary.
type: application              # application (default) or library
version: 1.5.0                 # Required. Chart version. Must be SemVer 2.
appVersion: "2.3.1"            # Optional. Application version (informational only).
kubeVersion: ">=1.28.0"        # Optional. Kubernetes version constraint.
keywords:                      # Optional. Search keywords.
  - web
  - api
home: https://example.com      # Optional. Project homepage.
sources:                       # Optional. Source code URLs.
  - https://github.com/myorg/myapp
maintainers:                   # Optional.
  - name: Team Alpha
    email: team@example.com
icon: https://example.com/icon.png  # Optional. Chart icon URL.
deprecated: false              # Optional. Mark chart as deprecated.
annotations:                   # Optional. Arbitrary metadata.
  category: Infrastructure
```

**`type: library`**: library charts cannot be installed directly. They provide named templates and helpers that other charts import as dependencies. No `templates/` directory resources are rendered from library charts.

---

## Template Rendering Pipeline

```
Chart.yaml + values.yaml + user values (-f, --set)
    ↓
Values merge (user values override chart defaults)
    ↓
Template engine (Go template + Sprig)
    ↓
YAML parse and validate
    ↓
Kubernetes manifests sent to cluster (SSA or client-side apply in Helm 4, 3-way merge in Helm 3)
```

### Values Merge Order

Values are merged in this order (later overrides earlier):
1. `values.yaml` in the chart
2. Parent chart's `values.yaml` (for sub-chart values)
3. `-f` / `--values` files (in order specified)
4. `--set-json`
5. `--set`, then `--set-string`
6. `--set-file`, then `--set-literal`

**Helm 4 multi-document values**: values files can contain multiple YAML documents separated by `---`. Later documents override earlier ones within the same file.

### Template Objects

| Object | Description |
|--------|-------------|
| `.Values` | Merged values from all sources |
| `.Release.Name` | Release name |
| `.Release.Namespace` | Target namespace |
| `.Release.IsInstall` | True if this is an install (not upgrade) |
| `.Release.IsUpgrade` | True if this is an upgrade |
| `.Release.Revision` | Release revision number |
| `.Release.Service` | Always "Helm" |
| `.Chart` | Contents of Chart.yaml |
| `.Capabilities` | Cluster capabilities (API versions, K8s version) |
| `.Template.Name` | Current template file path |
| `.Template.BasePath` | Templates directory path |
| `.Files` | Access non-template files in the chart |

### Named Templates (_helpers.tpl)

```yaml
{{- define "myapp.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end }}

{{- define "myapp.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{- define "myapp.labels" -}}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
app.kubernetes.io/name: {{ include "myapp.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "myapp.selectorLabels" -}}
app.kubernetes.io/name: {{ include "myapp.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
```

Use `include` (not `template`) to call named templates -- `include` captures output as a string that can be piped to functions like `nindent`.

---

## Hooks Lifecycle

### Execution Order

**Install**:
1. `helm install` invoked
2. Templates rendered
3. `pre-install` hooks executed (in weight order)
4. Release resources created (SSA by default in Helm 4)
5. Wait for readiness if `--wait` is set (Helm 4 default is `hookOnly`)
6. `post-install` hooks executed
7. Release marked as deployed

**Upgrade**:
1. `helm upgrade` invoked
2. Templates rendered with new values
3. `pre-upgrade` hooks executed
4. Release resources updated (SSA or client-side, following the previous release)
5. Wait for readiness if `--wait` is set
6. `post-upgrade` hooks executed
7. Release revision incremented

**Hook failure**: if a hook fails, the release is marked as failed. `pre-install` failure prevents resource creation. `pre-upgrade` failure prevents resource update.

### Hook Resource Management

Hooks are NOT managed as part of the release, and `helm uninstall` does not remove what they created. Without an annotation the delete policy is `before-hook-creation`, so a hook resource persists until the next run of that hook.

---

## Server-Side Apply (Helm 4)

Helm 4 uses Kubernetes Server-Side Apply (SSA) for new installs. `--server-side` controls it: `true`/`false` on install (default `true`), `true`/`false`/`auto` on upgrade and rollback (default `auto`, which follows the previous release). Releases created by Helm 3 therefore stay on client-side apply until you switch them.

**How SSA works**:
1. Each field in a resource has a field manager (owner)
2. The `helm` CLI applies with field manager `helm`
3. Fields Helm does not set can be owned and changed by other managers
4. A conflict occurs when Helm sets a different value for a field another manager owns

**Resolving conflicts**: remove the field from the chart (for example `replicas` when an HPA owns it), or pass `--force-conflicts` to take ownership. `--force-replace` (formerly `--force`) is a different operation that replaces objects, and cannot be combined with `--force-conflicts`.

**Adopting existing objects**: `--take-ownership` skips the check for Helm ownership annotations. It is unrelated to SSA field conflicts.

---

## OCI Registry Protocol

Helm charts stored in OCI registries use the OCI Distribution Specification:

```
registry.example.com/charts/myapp:1.5.0
  ├── Config blob (application/vnd.cncf.helm.config.v1+json)
  │     └── Chart.yaml contents
  └── Layer blob (application/vnd.cncf.helm.chart.content.v1.tar+gzip)
        └── Packaged chart (.tgz)
```

**OCI vs legacy repositories**:
- Legacy: `helm repo add` downloads an `index.yaml` listing all charts. Client-side index management.
- OCI: each chart version is an OCI artifact. No index file. Registry handles discovery.

**Authentication**: `helm registry login <host>` stores credentials in Helm's registry config; container-style credential helpers are supported.

---

## Release Storage

Helm stores release state as Kubernetes Secrets in the release namespace:

```
sh.helm.release.v1.<release-name>.v<revision>
```

Each Secret contains:
- Release metadata (name, namespace, version, status)
- Chart contents and metadata
- Rendered manifest (the whole record is gzipped and base64-encoded)
- Values used for the release
- Hook results

**Max history**: controlled by `--history-max` (default 10). Old revisions are garbage collected.

**Implications**:
- Release data is scoped to the namespace (two releases with the same name in different namespaces are independent)
- RBAC for Secrets in the namespace = RBAC for Helm releases
- Large charts can exceed the 1MiB Secret size limit

---

## Sub-Chart Behavior

### Values Scoping

```yaml
# Parent values.yaml
replicaCount: 3
postgresql:              # values for the postgresql sub-chart
  auth:
    username: myapp
    database: myappdb
  primary:
    persistence:
      size: 50Gi
global:                  # accessible to all sub-charts via .Values.global
  domain: example.com
  imageRegistry: registry.example.com
```

- Sub-chart values are namespaced under the dependency name (or alias)
- `global` values are shared across all charts and sub-charts
- Sub-charts cannot access parent chart values (only their own scope + globals)

### Condition and Tags

```yaml
# Chart.yaml dependency
dependencies:
- name: postgresql
  condition: postgresql.enabled    # single boolean value path
  tags:
    - database                     # enable/disable by tag group
```

```yaml
# values.yaml
postgresql:
  enabled: true           # condition check

tags:
  database: true           # tag group check
```

Condition takes precedence over tags. If condition is set and evaluates to false, the sub-chart is skipped regardless of tags.

---

## CRD Handling

Files in the `crds/` directory:
- Installed before any templates
- Not templated (no Go template processing)
- Not upgraded on `helm upgrade` (CRDs are install-only)
- Not deleted on `helm uninstall`

This is by design: CRDs are cluster-scoped and shared. Deleting them would destroy all custom resources across all namespaces.

**Workaround for CRD upgrades**: manage CRDs separately (kubectl apply, dedicated CRD chart, or operator-managed).
