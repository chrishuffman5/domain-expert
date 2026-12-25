---
name: openshift
description: "Expert coverage of Red Hat OpenShift Container Platform and OKD: OCP architecture, Operators/OLM, Routes, Security Context Constraints, BuildConfigs, ImageStreams, and Machine Config Operator. Use for \"OpenShift\", \"OCP\", \"OKD\", \"oc command\", \"Routes OpenShift\", \"SCC\", \"BuildConfig\", \"ImageStream\", \"OLM\", \"OperatorHub\"."
license: MIT
---

# Red Hat OpenShift

This skill covers Red Hat OpenShift Container Platform (OCP) and OKD (upstream community edition), including:

- OCP architecture (Cluster Operators, Machine Config Operator, RHCOS)
- Operator Lifecycle Manager (OLM) and OperatorHub
- Routes (L7 routing, TLS termination modes, route sharding)
- Security Context Constraints (SCC) and their relationship to Pod Security Standards
- BuildConfigs (Source-to-Image, Docker, Custom builds)
- ImageStreams (tag tracking, image change triggers)
- Machine Config Operator (MCO) for node OS management
- Integrated monitoring (Prometheus, Alertmanager, Thanos, pre-installed)
- Logging add-on (Loki, ClusterLogForwarder)
- OpenShift CLI (`oc`) commands and workflows
- OCP vs upstream Kubernetes differences

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for OCP internals, Cluster Operators, RHCOS, MCO
   - **Operators/OLM** -- Operator installation, lifecycle, OperatorHub, Subscriptions, CSVs
   - **Networking** -- Routes vs Ingress, route sharding, TLS configuration
   - **Security** -- SCC assignment, custom SCCs, SCC migration, RBAC
   - **Builds** -- BuildConfigs, S2I, ImageStreams, CI/CD integration
   - **Troubleshooting** -- ClusterOperator degraded, pod SCC violations, build failures

2. **Identify version** -- 4.x vs 5.x and the minor matter for feature availability and support. OKD vs OCP affects available Operators and support. Ask if unclear.

3. **Load context** -- Read the reference file for deep technical detail.

4. **Apply** -- Provide `oc` CLI commands, YAML manifests, and console paths. Prefer `oc` over `kubectl` for OpenShift-specific resources.

5. **Validate** -- Suggest `oc get clusteroperators`, `oc describe`, `oc adm must-gather`.

## Versions and Support (as of 2026-12)

Latest: **5.0** (GA 2026-11-03, Kubernetes 1.36). Latest 4.x: **4.22** (Kubernetes 1.35).

| Version | Supported until | Notes |
|---------|-----------------|-------|
| 5.0 | 2028-11-30 | Full support to 2027-11-30; no EUS |
| 4.22 | 2027-12-31 | EUS to 2028-06-30, Term 2 to 2029-06-30 |
| 4.21 | 2027-08-03 | No EUS |
| 4.20 | 2027-04-21 | EUS to 2027-10-21, Term 2 to 2028-10-21 |
| 4.18 | EUS Term 1 to 2027-02-25 | Term 2 to 2028-02-25 |
| 4.16 | EUS Term 2 to 2027-06-27 | |
| 4.14 | EUS Term 3 to 2027-10-31 | |
| 4.12 | EUS Term 3 to 2027-01-17 | |

4.19 (ended 2026-12-17), 4.17 and other unlisted minors before 4.18 are out of support. EUS phases are subscription options. Recheck dates on the Red Hat life cycle page.

### Version-specific guidance

| Version | File |
|---------|------|
| 5.0 (including 4.22 to 5.0 upgrade) | `references/versions/5.0.md` |
| 4.22 | `references/versions/4.22.md` |

## OCP vs OKD

| Aspect | OCP | OKD |
|--------|-----|-----|
| Vendor | Red Hat (IBM) | Community |
| Node OS | RHCOS (Red Hat CoreOS) | CentOS Stream CoreOS (SCOS) |
| Support | Enterprise SLA | Community only |
| Updates | Over-the-air via Cluster Version Operator | Over-the-air via Cluster Version Operator |
| Registry | Red Hat Catalog (certified operators) | Community operators |
| Licensing | Subscription required | Free |

## OCP vs Upstream Kubernetes

OpenShift adds significant platform capabilities on top of Kubernetes:

| Capability | Kubernetes | OpenShift |
|-----------|------------|-----------|
| Ingress | Ingress / Gateway API | Routes (native) + Ingress |
| Pod security | Pod Security Standards | SCC (more granular) + PSS |
| Builds | None (external CI/CD) | BuildConfig (S2I, Docker, Custom) |
| Image management | None | ImageStreams (tag tracking, triggers) |
| Operator catalog | None | Software catalog (OperatorHub) + OLM |
| Node OS management | Manual | MCO (Machine Config Operator) |
| Monitoring | Install yourself | Pre-installed Prometheus stack |
| Logging | Install yourself | Red Hat OpenShift Logging Operator (add-on) |
| Registry | External | Integrated image registry |
| Console | Dashboard (basic) | Full web console (dev + admin views) |

## Operator Lifecycle Manager (OLM)

Two generations ship side by side: OLM (Classic), shown below with `Subscription`, and OLM v1, which uses cluster-scoped `ClusterCatalog` and `ClusterExtension` objects:

```yaml
apiVersion: olm.operatorframework.io/v1
kind: ClusterExtension
metadata:
  name: pipelines-operator
spec:
  namespace: pipelines
  source:
    sourceType: Catalog
    catalog:
      packageName: openshift-pipelines-operator-rh
```

OLM v1 runs extensions with cluster-admin permissions (5.0: omit `spec.serviceAccount`), so restrict who can create them with RBAC. It does not auto-update across major versions.

### Installing Operators

```bash
# Via CLI (Subscription object)
cat <<EOF | oc apply -f -
apiVersion: operators.coreos.com/v1alpha1
kind: Subscription
metadata:
  name: cert-manager
  namespace: openshift-operators      # cluster-scoped operators
spec:
  channel: stable
  name: cert-manager
  source: community-operators
  sourceNamespace: openshift-marketplace
  installPlanApproval: Automatic      # or Manual for production control
EOF

# Check status
oc get csv -n openshift-operators    # ClusterServiceVersion
oc get installplans -n openshift-operators
oc get subscriptions -n openshift-operators
```

### OLM Concepts

| Resource | Purpose |
|----------|---------|
| CatalogSource | Points to an operator catalog (registry) |
| Subscription | Declares intent to install an operator and track a channel |
| InstallPlan | Created by OLM to install/upgrade operator resources |
| ClusterServiceVersion (CSV) | Describes an operator version (its deployments, CRDs, permissions) |
| OperatorGroup | Defines which namespaces an operator can watch |

### Operator Sources

| Source | Content |
|--------|---------|
| `redhat-operators` | Red Hat products, supported by Red Hat |
| `certified-operators` | Partner ISV certified |
| `community-operators` | Community contributed |

**Air-gapped**: mirror catalogs with the oc-mirror plugin v2 (`ImageSetConfiguration`); build custom catalogs with `opm` (Operator Package Manager).

## Routes

OpenShift Routes provide L7 routing predating Kubernetes Ingress. The Ingress Operator also manages Gateway API (`GatewayClass` with `controllerName: openshift.io/gateway-controller/v1`).

```yaml
apiVersion: route.openshift.io/v1
kind: Route
metadata:
  name: myapp
  namespace: production
spec:
  host: myapp.apps.cluster.example.com
  to:
    kind: Service
    name: myapp
    weight: 100
  port:
    targetPort: http
  tls:
    termination: edge
    insecureEdgeTerminationPolicy: Redirect
  wildcardPolicy: None
```

### TLS Termination Modes

| Mode | Description | Use Case |
|------|-------------|----------|
| `edge` | TLS terminated at router, HTTP to pod | Most common, simplest |
| `passthrough` | TLS passed through to pod (no inspection) | Pod handles its own TLS (gRPC, databases) |
| `reencrypt` | TLS terminated at router, new TLS to pod | End-to-end encryption with route-level certs |

### Route Sharding

Split traffic across multiple router deployments:

```yaml
# Route with label for sharding
metadata:
  labels:
    type: external
---
# IngressController (router) with route selector
apiVersion: operator.openshift.io/v1
kind: IngressController
metadata:
  name: external
  namespace: openshift-ingress-operator
spec:
  routeSelector:
    matchLabels:
      type: external
  domain: external.apps.cluster.example.com
  replicas: 3
  nodePlacement:
    nodeSelector:
      matchLabels:
        node-role.kubernetes.io/infra: ""
```

## Security Context Constraints (SCC)

SCCs are OpenShift's mechanism for controlling pod security, predating and more granular than Pod Security Standards.

### Built-in SCCs

| SCC | Key Permissions |
|-----|----------------|
| `restricted-v3` | Like `restricted-v2`, and the pod must run in a user namespace (`hostUsers: false`). |
| `restricted-v2` | Granted to all authenticated users. Drops all capabilities (`NET_BIND_SERVICE` may be added), no privilege escalation, `runtime/default` seccomp, UID from namespace range. |
| `restricted` | Legacy. Not granted to users on clusters installed as 4.11+. |
| `nested-container` | For running a container engine inside a pod; requires a user namespace. |
| `nonroot-v2` / `nonroot` | Any non-root UID (`-v2` drops all capabilities). |
| `hostnetwork-v2` / `hostnetwork` | Host network and ports. |
| `anyuid` | Run as any UID (including root). No host access. |
| `hostaccess` | All host namespaces; UID still from namespace range. |
| `hostmount-anyuid` | Host path mounts + any UID. |
| `node-exporter` | For Prometheus node exporters. |
| `privileged` | Unrestricted. Full host access. |

### SCC Assignment

```bash
# Check which SCC a pod uses
oc get pod myapp -o yaml | grep openshift.io/scc

# Grant SCC to a ServiceAccount
oc adm policy add-scc-to-user anyuid -z my-service-account -n myproject

# Remove SCC grant
oc adm policy remove-scc-from-user anyuid -z my-service-account -n myproject

# List all SCCs
oc get scc

# Describe an SCC
oc describe scc restricted-v2

# Check which SA can use which SCC
oc adm policy who-can use scc anyuid
```

**SCC selection algorithm**: OpenShift takes the SCCs available to the requesting user and the pod's ServiceAccount, orders them by priority (higher first) then by restrictiveness, and uses the first that satisfies the pod.

### Common SCC Issues

**Problem**: pod fails to start with `unable to validate against any security context constraint`.

**Diagnosis**:
1. Check pod security context requirements: `oc get pod -o yaml | grep -A 20 securityContext`
2. Check ServiceAccount SCCs: `oc adm policy who-can use scc restricted-v2`
3. Identify which SCC is needed based on the pod's requirements
4. Grant the minimum SCC required (avoid `privileged` unless absolutely necessary)

## BuildConfigs and ImageStreams

### Source-to-Image (S2I)

S2I builds compile source code into container images using builder images:

```yaml
apiVersion: build.openshift.io/v1
kind: BuildConfig
metadata:
  name: myapp
spec:
  source:
    type: Git
    git:
      uri: https://github.com/myorg/myapp.git
      ref: main
  strategy:
    type: Source
    sourceStrategy:
      from:
        kind: ImageStreamTag
        name: python:3.11
        namespace: openshift
      env:
      - name: PIP_INDEX_URL
        value: "https://pypi.internal.example.com/simple"
  output:
    to:
      kind: ImageStreamTag
      name: myapp:latest
  triggers:
  - type: GitHub
    github:
      secret: webhook-secret
  - type: ImageChange     # rebuild when base image updates
  - type: ConfigChange    # rebuild when BuildConfig changes
```

### ImageStreams

ImageStreams track image references and provide trigger-based automation:

```yaml
apiVersion: image.openshift.io/v1
kind: ImageStream
metadata:
  name: myapp
spec:
  lookupPolicy:
    local: true     # allow pods to reference by ImageStream tag (no full registry URL)
  tags:
  - name: latest
    from:
      kind: DockerImage
      name: registry.example.com/myapp:latest
    importPolicy:
      scheduled: true    # periodically check for new image
```

**Image change triggers**: when a new image is pushed to a tracked tag, OpenShift can automatically:
- Trigger a new build (BuildConfig trigger)
- Trigger a new deployment (`image.openshift.io/triggers` annotation on a Deployment; `oc set triggers`). `DeploymentConfig` is deprecated since 4.14: use `Deployment`
- Update running pods to use the new image

## Machine Config Operator (MCO)

MCO manages node OS configuration as code:

```yaml
apiVersion: machineconfiguration.openshift.io/v1
kind: MachineConfig
metadata:
  name: 99-custom-sysctl
  labels:
    machineconfiguration.openshift.io/role: worker
spec:
  config:
    ignition:
      version: 3.5.0
    storage:
      files:
      - path: /etc/sysctl.d/99-custom.conf
        mode: 0644
        overwrite: true
        contents:
          source: data:,net.core.somaxconn%3D65535%0Avm.max_map_count%3D262144%0A
```

`contents.inline` is Butane syntax, not `MachineConfig`: write Butane and render it, or use a `data:` URL.

**MachineConfigPool (MCP)**: groups nodes for config application. Default pools: `master`, `worker`. Custom pools for specialized node types.

**MCO update process**: rolling, one node at a time. Node is cordoned, drained, rebooted with new config, then uncordoned. Respect PDBs.

## Integrated Monitoring

OpenShift ships with a pre-configured Prometheus stack:

```bash
# Access Prometheus
oc port-forward -n openshift-monitoring svc/prometheus-k8s 9090:9090

# Access Alertmanager
oc port-forward -n openshift-monitoring svc/alertmanager-main 9093:9093

# User workload monitoring (enable for app metrics)
oc edit configmap cluster-monitoring-config -n openshift-monitoring
# Set enableUserWorkload: true
```

User workload monitoring allows application teams to create ServiceMonitor and PrometheusRule objects in their namespaces.

## Common `oc` Commands

```bash
# Project management (OpenShift concept, wraps namespaces)
oc new-project myapp
oc project myapp
oc projects

# Builds
oc start-build myapp
oc logs -f bc/myapp       # follow build logs
oc get builds

# Deployment
oc rollout restart deployment/myapp
oc rollout status deployment/myapp

# Cluster health
oc get clusteroperators
oc get clusterversion
oc adm top nodes

# Debug
oc debug node/worker-0
oc debug deployment/myapp
oc rsh pod/myapp-abc123

# Image management
oc import-image myapp:latest --from=registry.example.com/myapp:latest --confirm
```

## Official Vendor Sources
Cite and fetch only these domains for OpenShift; anything else needs owner vetting.
- Vendor: Red Hat
- Domains: `docs.redhat.com`, `docs.openshift.com`, `www.redhat.com`, `developers.redhat.com`, `access.redhat.com`, `github.com/openshift`, `github.com/okd-project`
- Key pages: https://docs.redhat.com/en/documentation/openshift_container_platform/5.0/html/release_notes/ocp-5-0-release-notes, https://docs.redhat.com/en/documentation/openshift_container_platform/4.20/html/etcd/etcd-encrypt, https://www.redhat.com/en/blog/deeper-look-post-quantum-cryptography-support-red-hat-openshift-420-control-plane, https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install

## Post-Quantum Cryptography (PQC)

As of 2026-12, OpenShift 4.20 negotiates hybrid `X25519MLKEM768` on the API server, kubelet, scheduler, and controller-manager (inherited from Go 1.24); etcd was not PQC-enabled at 4.20. OpenShift 5.0 enables it by default in the predefined TLS profiles for Go-based TLS servers, except in FIPS mode. Service Mesh 3.3 adds opt-in `X25519MLKEM768` for gateways and in-mesh mTLS. PQC is not available on FIPS-mode clusters for Service Mesh, and ML-DSA certificates are not supported.

- Always set `tlsSecurityProfile.type: Modern` (TLS 1.3) on the API server and IngressController where clients allow it. Why: hybrid groups exist only in TLS 1.3.
- Always enable etcd encryption (`aesgcm`/`aescbc`) and keep etcd isolated. Why: etcd links carry every Secret and were classical at 4.20.
- Always set `COMPLIANCE_POLICY: "pqc"` (pilot, plus ztunnel in ambient) and `meshConfig.tlsDefaults.ecdhCurves: [X25519MLKEM768]` for mesh PQC. Never expect it on FIPS clusters.
- Always verify with OpenSSL 3.5+ `s_client -groups X25519MLKEM768`. Why: an older `oc` or API server silently downgrades.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, TLS profile and Service Mesh config, verification, and FIPS caveats.

## Reference Files

- `references/architecture.md` -- OCP architecture internals, Cluster Operators, RHCOS, MCO lifecycle, OLM architecture, Route controller, SCC evaluation, integrated registry. Read for architecture and design questions.
- `references/encryption.md` -- Storage (etcd/Secrets/registry) and transport (TLS/mTLS) encryption defaults, PQ status, actions, sources. Read for encryption-at-rest, TLS or key-management questions.
- `references/versions/5.0.md`, `references/versions/4.22.md` -- Release dates, support end, changes, removals, upgrade notes.
- `references/pqc-security.md` -- Post-quantum TLS status (4.20 and 5.0 control plane, etcd gap, Service Mesh PQC, FIPS), configuration, verification. Read for PQC/quantum-safe questions.
