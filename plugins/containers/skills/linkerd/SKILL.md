---
name: linkerd
description: "Expert coverage of Linkerd service mesh across all supported versions: linkerd2-proxy (Rust), zero-config mTLS, ServiceProfile, multi-cluster gateway mirroring, post-quantum cryptography, and minimal operational overhead. Use for \"Linkerd\", \"linkerd2-proxy\", \"Linkerd viz\", \"ServiceProfile\", \"Linkerd multi-cluster\", \"Linkerd mTLS\", \"post-quantum mesh\", \"Linkerd install\", \"TrafficSplit\"."
license: MIT
---

# Linkerd

This skill covers Linkerd, the original service mesh (CNCF graduated). Linkerd takes an opinionated, minimal approach: zero-config mTLS, ultra-lightweight Rust proxy, and simplicity over feature richness. Covers:

- linkerd2-proxy (Rust micro-proxy, purpose-built for service mesh)
- Zero-config mTLS with automatic certificate rotation
- Gateway API routing (HTTPRoute/GRPCRoute), retries, timeouts, authorization policy
- ServiceProfile (supplanted since 2.16, still supported)
- Multi-cluster: gateway, flat-network (pod-to-pod), and federated services
- Post-quantum key exchange (ML-KEM-768, Linkerd 2.19+)
- Linkerd Viz extension (dashboard and metrics)

## Releases (as of 2026-12)

| What | Latest | How to get it |
|---|---|---|
| Linkerd version | **2.20** (2026-06-23; code tag `version-2.20` = `edge-26.6.3`) | Stable builds come from vendors, e.g. Buoyant Enterprise for Linkerd 2.20 (https://docs.buoyant.io) |
| Open source edge release | **edge-26.12.5** | `run.linkerd.io/install-edge` or GitHub releases |

The open source project has published no stable release artifacts since February 2024: only edge releases (weekly or near-weekly, `edge-YY.M.N`, not semantically versioned; read the release notes for breaking changes and "not recommended" marks). Recheck at https://linkerd.io/releases/.

Linkerd 2.20 supports Kubernetes 1.31-1.35. See `references/versions/2.20.md`.

## How to Approach Tasks

1. **Classify** the request:
   - **Installation** -- Guide through CLI install, CRDs, control plane, extensions
   - **Traffic management** -- HTTPRoute/GRPCRoute, retries, timeouts, ServiceProfile (legacy)
   - **Security** -- mTLS verification, certificate management, post-quantum
   - **Observability** -- Linkerd Viz, tap, golden signals, Prometheus integration
   - **Multi-cluster** -- Gateway or flat-network mirroring, federated services

2. **Identify version** -- Edge or vendor stable build? Key boundaries: 2.14+ (Gateway API), 2.16+ (Gateway API types supplant ServiceProfile), 2.19+ (post-quantum key exchange), 2.20+ (native sidecars by default). If unclear, assume 2.20.

3. **Load context** -- Read `references/architecture.md` for deep architectural knowledge.

4. **Analyze** -- Apply Linkerd-specific reasoning. Linkerd is opinionated -- many features that require configuration in Istio are automatic in Linkerd.

5. **Recommend** -- Provide actionable guidance with CLI commands and YAML manifests.

6. **Verify** -- Suggest validation steps (`linkerd check`, `linkerd viz tap`, `linkerd viz edges`).

## Core Architecture

```
Control Plane:
  destination    -- Service discovery, policy distribution to proxies
  identity       -- Certificate authority, mTLS cert issuance and rotation (24h default)
  proxy-injector -- Mutating webhook, injects linkerd2-proxy sidecar

Data Plane:
  linkerd2-proxy (per pod, Rust; native sidecar by default since 2.20)
  - Purpose-built for service mesh (not a general-purpose proxy)
  - HTTP/1.1, HTTP/2, gRPC, WebSocket, TCP
  - Built-in mTLS, retries, timeouts, circuit breaking, L7 metrics
  - Protocol detection (no manual annotation for HTTP)
```

### Why linkerd2-proxy (Rust)

- **Footprint**: a small, single-purpose proxy; measure memory in your own cluster before quoting figures
- **Security**: Rust memory safety eliminates buffer overflow vulnerabilities
- **Focus**: Built only for service mesh, smaller codebase and attack surface

Benchmark (linkerd.io blog, 2025-04-24, by a Linkerd Ambassador; mesh versions not stated): at 2,000 RPS Linkerd's p99 was 163 ms lower than sidecar Istio and 11.2 ms lower than Istio ambient. Treat as project-side, workload-specific data.

## Installation

```bash
# Install the CLI (latest edge release). For stable builds follow the vendor's instructions.
curl --proto '=https' --tlsv1.2 -sSfL https://run.linkerd.io/install-edge | sh
export PATH=$HOME/.linkerd2/bin:$PATH

# Gateway API CRDs are required first; skip if the cluster already has them
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.1/standard-install.yaml

# Pre-flight check
linkerd check --pre

# Install CRDs, then control plane
linkerd install --crds | kubectl apply -f -
linkerd install | kubectl apply -f -

# Verify
linkerd check

# Install extensions
linkerd viz install | kubectl apply -f -          # dashboard + metrics
linkerd multicluster install | kubectl apply -f - # multi-cluster
```

Gateway API compatibility: 2.20 was announced with a maximum of 1.5.1 (current edge docs list 1.2.1-1.6.3); 2.18-2.19 support 1.1.1-1.2.1. Check an existing install before upgrading. The `linkerd-jaeger` extension is deprecated since 2.19: send traces to your own OpenTelemetry collector.

### Sidecar Injection

```bash
# Enable auto-injection for namespace
kubectl annotate namespace production linkerd.io/inject=enabled

# Manual injection
linkerd inject deployment.yaml | kubectl apply -f -

# Verify proxy is running
linkerd check --proxy -n production

# Check meshed pods
linkerd viz stat deployment -n production
```

## mTLS (Zero Configuration)

Linkerd automatically enables mTLS on every TCP connection between meshed workloads. No configuration required.

### How It Works

1. `identity` component issues X.509 certificates to each proxy at startup
2. Identity is tied to the ServiceAccount, in DNS form: `myapp.production.serviceaccount.identity.linkerd.cluster.local`
3. Workload certificates last 24 hours and rotate automatically
4. Both client and server proxies verify certificates -- mutual authentication

### Verify mTLS

```bash
# Check mTLS status for all edges in namespace
linkerd viz edges deployment -n production

# Live traffic stream showing mTLS status
linkerd viz tap deployment/myapp -n production

# Output shows TLS=true for encrypted connections
# req id=0:0 proxy=in  src=10.1.2.3:54321 dst=10.1.2.4:8080 tls=true :method=GET :path=/api/health
```

### Certificate Management

```bash
# Check trust anchor expiry
linkerd check --output json | jq '.categories[] | select(.categoryName == "linkerd-identity")'

# Rotate trust anchor (before expiry): deploy a bundle of old + new first
kubectl -n linkerd get cm linkerd-identity-trust-roots -o=jsonpath='{.data.ca-bundle\.crt}' > original-trust.crt
step certificate create root.linkerd.cluster.local ca-new.crt ca-new.key --profile root-ca --no-password --insecure
step certificate bundle ca-new.crt original-trust.crt bundle.crt
linkerd upgrade --identity-trust-anchors-file=./bundle.crt | kubectl apply -f -
# Then restart meshed workloads, rotate the issuer, and only then remove the old anchor
# https://linkerd.io/2-edge/tasks/manually-rotating-control-plane-tls-credentials/
```

**Critical**: Trust anchors have a default lifetime of 1 year. Set a calendar reminder to rotate before expiry, or use cert-manager for automatic rotation.

## Traffic Management

Configure with Gateway API types. Retries and timeouts are annotations on a `Service`, `HTTPRoute`, or `GRPCRoute`, applied by the client-side (meshed) proxy:

```yaml
apiVersion: v1
kind: Service
metadata:
  name: myapp
  namespace: production
  annotations:
    retry.linkerd.io/http: 5xx          # opt-in; only for idempotent requests
    retry.linkerd.io/limit: "2"         # default 1
    retry.linkerd.io/timeout: 300ms
    timeout.linkerd.io/request: 2s
spec:
  selector:
    app: myapp
  ports:
  - port: 8080
```

### ServiceProfile (legacy)

Supplanted by Gateway API types since 2.16; still supported, no new features. A ServiceProfile takes precedence: proxies then ignore retry annotations.

```yaml
apiVersion: linkerd.io/v1alpha2
kind: ServiceProfile
metadata:
  name: myapp.production.svc.cluster.local
  namespace: production
spec:
  routes:
  - name: GET /api/users
    condition:
      method: GET
      pathRegex: /api/users(/.*)?
    responseClasses:
    - condition:
        status:
          min: 500
          max: 599
      isFailure: true
    timeout: 5s
    isRetryable: true

  retryBudget:
    retryRatio: 0.2          # max 20% additional load from retries
    minRetriesPerSecond: 10
    ttl: 10s
```

### SMI TrafficSplit (deprecated)

`TrafficSplit` needs the separate `linkerd-smi` extension; both are deprecated and will be removed. Use weighted `HTTPRoute` backends (below) for canary and blue/green.

### Gateway API (Linkerd 2.14+)

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: myapp-route
  namespace: production
spec:
  parentRefs:
  - name: myapp
    kind: Service
    group: ""
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /api
    backendRefs:
    - name: myapp-v1
      port: 8080
      weight: 90
    - name: myapp-v2
      port: 8080
      weight: 10
```

### Authorization Policy

```yaml
# Server: define what the service accepts
apiVersion: policy.linkerd.io/v1beta3
kind: Server
metadata:
  name: myapp-http
  namespace: production
spec:
  podSelector:
    matchLabels:
      app: myapp
  port: 8080
  proxyProtocol: HTTP/1

---
# AuthorizationPolicy: who can call the server
apiVersion: policy.linkerd.io/v1alpha1
kind: AuthorizationPolicy
metadata:
  name: allow-frontend
  namespace: production
spec:
  targetRef:
    group: policy.linkerd.io
    kind: Server
    name: myapp-http
  requiredAuthenticationRefs:
  - name: frontend-mtls
    kind: MeshTLSAuthentication
    group: policy.linkerd.io

---
# MeshTLSAuthentication: identity of allowed callers
apiVersion: policy.linkerd.io/v1alpha1
kind: MeshTLSAuthentication
metadata:
  name: frontend-mtls
  namespace: production
spec:
  identities:
  - "frontend.production.serviceaccount.identity.linkerd.cluster.local"
```

## Observability

### Linkerd Viz Dashboard

```bash
# Open dashboard
linkerd viz dashboard

# CLI-based golden signals
linkerd viz stat deployment -n production
# NAME       MESHED   SUCCESS   RPS   LATENCY_P50   LATENCY_P95   LATENCY_P99
# frontend   1/1      100.00%   50    5ms           15ms          25ms
# api        1/1      99.80%    150   3ms           12ms          45ms
# db         1/1      99.99%    200   1ms           5ms           10ms

# Top endpoints by request volume
linkerd viz top deployment/myapp -n production

# Live request stream (tap)
linkerd viz tap deployment/myapp -n production
# Shows: source, destination, method, path, status, latency, TLS status

# Traffic edges (who talks to whom)
linkerd viz edges deployment -n production
```

### Prometheus Metrics

Linkerd automatically exports golden signal metrics:

| Metric | Description |
|---|---|
| `request_total` | Total requests with labels (direction, tls, status, route) |
| `response_total` | Total responses with status code classification |
| `response_latency_ms` | Response latency histogram |
| `tcp_open_total` | TCP connections opened |
| `tcp_close_total` | TCP connections closed |
| `tcp_open_connections` | Currently open TCP connections |

## Multi-Cluster

Clusters must share a trust anchor (the default `linkerd install` anchor will not work).

```bash
# Install the extension on both clusters
linkerd --context=east multicluster install | kubectl --context=east apply -f -

# In west (source), declare a mirror controller for east
printf 'controllers:\n- link:\n    ref:\n      name: east\n' > values.yaml
linkerd --context=west multicluster install -f values.yaml | kubectl --context=west apply -f -

# Generate credentials and Link from east, apply to west (`link` is deprecated)
linkerd --context=east multicluster link-gen --cluster-name east | kubectl --context=west apply -f -
linkerd --context=west multicluster check

# Export a service (a label, not an annotation)
kubectl --context=east label svc myapp mirror.linkerd.io/exported=true

# In west cluster, service appears as myapp-east
kubectl --context=west get svc myapp-east
```

### Modes

| Mode | Label on the Service | Path |
|---|---|---|
| Hierarchical | `mirror.linkerd.io/exported=true` | Via the target cluster's gateway; needs only a reachable gateway IP |
| Flat (pod-to-pod, 2.14+) | `mirror.linkerd.io/exported=remote-discovery` | Direct pod-to-pod; needs a flat network |
| Federated | `mirror.linkerd.io/federated=member` | One `<svc>-federated` service balancing across all member clusters; flat network, meshed clients |

For gateway-less modes use `--gateway=false` on `install` and `link-gen`. Split traffic between local and mirrored services with `HTTPRoute`.

## Common Pitfalls

1. **Trust anchor expiry**: Default 1-year lifetime. If trust anchors expire, all mTLS fails. Set calendar reminders or use cert-manager for auto-rotation.
2. **Protocol detection failure**: If Linkerd cannot detect HTTP, it falls back to TCP (no per-route metrics). Use `config.linkerd.io/opaque-ports` annotation for known-TCP ports.
3. **Retry storms**: Retries add load. Keep `retry.linkerd.io/limit` low (or set `retryBudget` in legacy ServiceProfiles) and retry only idempotent requests.
4. **No JWT authentication**: Unlike Istio, Linkerd does not have built-in JWT validation. Use an API gateway or application-level JWT handling.
5. **ServiceProfile naming**: ServiceProfile name must exactly match the fully qualified service DNS name (`myapp.production.svc.cluster.local`).
6. **Multi-cluster DNS**: Mirrored services use `<service>-<cluster>` naming (federated services use `<service>-federated`). Route to them explicitly.
7. **No ambient mode**: Linkerd uses sidecar injection only. There is no sidecar-less option like Istio's ambient mode.
8. **"Latest stable" confusion**: `run.linkerd.io/install` no longer installs stable releases; it installs edge.

## Official Vendor Sources
Cite and fetch only these domains for Linkerd; anything else needs owner vetting.
- Vendor: Linkerd (CNCF project, Buoyant-led); Buoyant for Buoyant Enterprise for Linkerd
- Domains: `linkerd.io`, `github.com/linkerd`, `buoyant.io`, `docs.buoyant.io`
- Key pages: https://linkerd.io/2-edge/features/automatic-mtls/, https://linkerd.io/releases/, https://linkerd.io/2025/10/31/announcing-linkerd-2.19

## Post-Quantum Cryptography (PQC)

As of 2026-12, Linkerd 2.19+ (October 2025) uses hybrid ML-KEM-768 + X25519 post-quantum key exchange by default for all meshed pod-to-pod mTLS (TLS 1.3), and adds the AES_256_GCM cipher suite (the mTLS feature page lists `AES_128_GCM`). The proxy's crypto module moved from `ring` to `aws-lc`. No configuration is needed, and ML-DSA certificates are not supported (trust anchor and issuer stay ECDSA).

- Always run the control plane and every data-plane proxy on 2.19+ (restart workloads after upgrading). Why: PQ key exchange needs 2.19+ proxies at both ends [UNVERIFIED that mixed pairs fall back to classical rather than fail].
- Always confirm with proxy metrics (`rustls_info` label `tls_kx_groups`, plus the TLS key exchange and cipher labels). Never infer PQC from the version number alone.
- Never assume ingress, egress, or the Kubernetes API path is covered. Why: 2.19 PQC applies to the mesh's internal TLS only, and the ingress controller decides its own.
- Always keep trust-anchor rotation automated (see Certificate Management above). Why: signatures stay classical, so CA agility is the future ML-DSA migration path.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, verification, FIPS notes, and gaps.

## Version-specific guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 2.20 (latest) | `references/versions/2.20.md` | Native sidecars default, 429-aware load balancing, inbound metrics, Kubernetes/Gateway API range |

## Reference Files

Read these for implementation depth:

- `references/architecture.md` -- linkerd2-proxy, control plane components, mTLS, multi-cluster gateway, post-quantum implementation. Read for architecture and internals questions.
- `references/encryption.md` -- Storage (etcd/Secrets/registry) and transport (TLS/mTLS) encryption defaults, PQ status, actions, sources. Read for encryption-at-rest, TLS or key-management questions.
- `references/pqc-security.md` -- Post-quantum mTLS in 2.19+ (ML-KEM-768, aws-lc), verification via metrics, FIPS notes, gaps. Read for PQC/quantum-safe questions.
