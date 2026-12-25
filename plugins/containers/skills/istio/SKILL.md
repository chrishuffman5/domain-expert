---
name: istio
description: "Expert coverage of Istio service mesh across all supported versions: ambient mesh (ztunnel/waypoint), sidecar mode, istiod control plane, Envoy data plane, VirtualService, DestinationRule, security policies, observability, and Kubernetes Gateway API. Use for \"Istio\", \"istiod\", \"VirtualService\", \"DestinationRule\", \"ambient mesh\", \"ztunnel\", \"waypoint\", \"Envoy sidecar\", \"Istio Gateway\", \"PeerAuthentication\"."
license: MIT
---

# Istio

As of 2026-12 the latest release is **1.32.2** (2026-12-17). Supported minors are **1.32** (EOL ~Jun 2027) and **1.31** (EOL ~Mar 2027). 1.30 ended on 2026-12-16; 1.30 and everything older is EOL. Recheck at https://istio.io/latest/docs/releases/supported-releases/.

Kubernetes support: 1.32 covers 1.33-1.37; 1.31 covers 1.32-1.37.

This skill covers:

- Ambient mesh architecture (ztunnel, waypoint proxies, HBONE)
- Sidecar mode (Envoy sidecar injection, iptables interception)
- istiod control plane (Pilot, Citadel, Galley merged into single binary)
- Traffic management (VirtualService, DestinationRule, Gateway, Gateway API)
- Security (PeerAuthentication, AuthorizationPolicy, RequestAuthentication)
- Observability (Prometheus metrics, Kiali, Jaeger, distributed tracing)
- Multi-cluster and multi-network configurations

When a question is version-specific, read the matching file in the Version-specific guidance section below. When the version is unknown, provide guidance based on the latest release (1.32). For EOL versions, say so and recommend upgrading.

## How to Approach Tasks

1. **Classify** the request:
   - **Traffic management** -- Load `references/best-practices.md` for routing patterns, canary, circuit breaking
   - **Architecture** -- Load `references/architecture.md` for ambient vs sidecar, istiod, ztunnel, HBONE
   - **Security** -- Apply mTLS, AuthorizationPolicy, JWT patterns
   - **Observability** -- Metrics, tracing, Kiali dashboard
   - **Installation/migration** -- Ambient profile, sidecar-to-ambient migration (see `references/best-practices.md`)

2. **Determine mode** -- Is the user running ambient mesh or sidecar mode? This fundamentally changes the architecture and troubleshooting approach. Ambient is GA since 1.24; ambient multi-network multicluster is Beta since 1.29.

3. **Load context** -- Read the relevant reference file below.

4. **Analyze** -- Apply Istio-specific reasoning with awareness of Envoy proxy behavior.

5. **Recommend** -- Provide actionable guidance with YAML manifests, istioctl commands, and validation steps.

6. **Verify** -- Suggest validation steps (`istioctl analyze`, `istioctl proxy-status`, Kiali dashboard).

## Architecture: Ambient Mode (GA since 1.24)

Ambient mesh is the sidecar-less architecture and the recommended approach for new deployments.

### Components

**ztunnel (L4 per-node proxy):**
- Rust-based DaemonSet, one pod per node
- Handles mTLS encryption/decryption for enrolled pods on the node
- Enforces L4 authorization policies
- Emits L4 telemetry (connection-level metrics)
- Carries traffic over HBONE (HTTP/2 CONNECT tunnels, port 15008)
- No per-pod overhead -- shared across all pods on the node

**Waypoint proxy (L7 per-namespace/service):**
- Envoy-based Deployment, deployed only when L7 features are needed
- Handles HTTP routing, retries, timeouts, circuit breaking
- Enforces L7 authorization policies (method, path, headers)
- Emits L7 telemetry (request-level metrics)
- Scoped to a namespace, service, or pod; used only once enrolled with `istio.io/use-waypoint`
- Configure with `HTTPRoute` (`VirtualService` in ambient is Alpha); `EnvoyFilter` is not supported on waypoints

### Enabling Ambient Mode

```bash
# Gateway API CRDs are not installed by default (Istio 1.32.2 is built on v1.7.0)
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.7.0/standard-install.yaml

# Install Istio with ambient profile (add --set values.global.platform=<gke|eks|openshift|...> as needed)
istioctl install --set profile=ambient

# Enable ambient for a namespace (L4 only)
kubectl label namespace production istio.io/dataplane-mode=ambient

# Deploy a waypoint for L7 features (optional) and enroll the namespace to use it
istioctl waypoint apply --namespace production --enroll-namespace --wait

# Verify
kubectl get pods -n istio-system      # istiod, istio-cni-node, ztunnel
istioctl ztunnel-config workloads     # enrolled workloads show HBONE
istioctl waypoint list -n production
```

### HBONE (HTTP-Based Overlay Network Environment)

ztunnel carries mTLS-encrypted TCP in HTTP/2 CONNECT tunnels. The tunnel runs from the source pod's network namespace to the destination's, so same-node traffic is encrypted and policy-checked too:

```
Pod A --> ztunnel (source node) --HBONE (mTLS, :15008)--> ztunnel (destination node) --> Pod B
```

HBONE is transparent to applications and provides mTLS without per-pod proxy overhead.

## Architecture: Sidecar Mode

The traditional Istio architecture with per-pod Envoy sidecars.

### Sidecar Injection

```bash
# Auto-injection via namespace label
kubectl label namespace production istio-injection=enabled

# Manual injection
istioctl kube-inject -f deployment.yaml | kubectl apply -f -

# Verify sidecar is present. With native sidecars istio-proxy is an init container
kubectl get pod mypod -o jsonpath='{.spec.initContainers[*].name} {.spec.containers[*].name}'
```

Native sidecars (`istio-proxy` as an init container with `restartPolicy: Always`) are on by default for eligible pods since 1.27 (`ENABLE_NATIVE_SIDECARS`).

### Traffic Interception

An init container (`istio-init`), or the Istio CNI node agent when installed, configures iptables (or nftables with `global.nativeNftables=true`) rules that redirect inbound/outbound TCP traffic through the Envoy sidecar:

```
App container (listens on :8080)
  |
  iptables REDIRECT --> Envoy sidecar (:15001 outbound, :15006 inbound)
  |
  Envoy applies routing, mTLS, policies --> destination
```

## Traffic Management

### VirtualService

```yaml
apiVersion: networking.istio.io/v1
kind: VirtualService
metadata:
  name: myapp
spec:
  hosts:
  - myapp.production.svc.cluster.local
  http:
  # Canary: 10% to v2
  - route:
    - destination:
        host: myapp
        subset: v1
      weight: 90
    - destination:
        host: myapp
        subset: v2
      weight: 10
    timeout: 5s
    retries:
      attempts: 3
      perTryTimeout: 2s
      retryOn: "5xx,connect-failure"
  # Header-based routing
  - match:
    - headers:
        x-user-role:
          exact: beta-tester
    route:
    - destination:
        host: myapp
        subset: v2
```

### DestinationRule

```yaml
apiVersion: networking.istio.io/v1
kind: DestinationRule
metadata:
  name: myapp
spec:
  host: myapp
  trafficPolicy:
    connectionPool:
      tcp:
        maxConnections: 100
      http:
        h2UpgradePolicy: UPGRADE
        http1MaxPendingRequests: 1000
    loadBalancer:
      simple: ROUND_ROBIN
    outlierDetection:
      consecutive5xxErrors: 5
      interval: 30s
      baseEjectionTime: 30s
      maxEjectionPercent: 50
  subsets:
  - name: v1
    labels:
      version: v1
  - name: v2
    labels:
      version: v2
```

### Gateway (Istio API)

```yaml
apiVersion: networking.istio.io/v1
kind: Gateway
metadata:
  name: main-gateway
spec:
  selector:
    istio: ingressgateway
  servers:
  - port:
      number: 443
      name: https
      protocol: HTTPS
    tls:
      mode: SIMPLE
      credentialName: myapp-tls-cert
    hosts:
    - "*.example.com"
  - port:
      number: 80
      name: http
      protocol: HTTP
    tls:
      httpsRedirect: true
    hosts:
    - "*.example.com"
```

### Kubernetes Gateway API

Istio supports the standard Kubernetes Gateway API (recommended for new deployments; install the CRDs first, see Enabling Ambient Mode):

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: my-gateway
  namespace: production
spec:
  gatewayClassName: istio
  listeners:
  - name: https
    port: 443
    protocol: HTTPS
    tls:
      certificateRefs:
      - name: myapp-tls

---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: myapp-route
spec:
  parentRefs:
  - name: my-gateway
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

## Security

### mTLS (PeerAuthentication)

```yaml
# Strict mTLS for entire namespace
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: default
  namespace: production
spec:
  mtls:
    mode: STRICT

# Permissive for specific service (migration period)
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: legacy-service
  namespace: production
spec:
  selector:
    matchLabels:
      app: legacy
  mtls:
    mode: PERMISSIVE
```

### AuthorizationPolicy

```yaml
# Default deny all
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: deny-all
  namespace: production
spec: {}

# Allow specific service-to-service communication
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: allow-frontend-to-api
  namespace: production
spec:
  selector:
    matchLabels:
      app: api
  action: ALLOW
  rules:
  - from:
    - source:
        principals: ["cluster.local/ns/production/sa/frontend"]
    to:
    - operation:
        methods: ["GET", "POST"]
        paths: ["/api/*"]
```

### RequestAuthentication (JWT)

```yaml
apiVersion: security.istio.io/v1
kind: RequestAuthentication
metadata:
  name: jwt-auth
spec:
  selector:
    matchLabels:
      app: api
  jwtRules:
  - issuer: "https://auth.example.com"
    jwksUri: "https://auth.example.com/.well-known/jwks.json"
    audiences: ["api.example.com"]
    forwardOriginalToken: true
```

## Observability

### Built-in Metrics

Istio proxies automatically emit Prometheus metrics:

| Metric | Type | Description |
|---|---|---|
| `istio_requests_total` | Counter | Total requests with labels (source, dest, method, code) |
| `istio_request_duration_milliseconds` | Histogram | Request latency distribution |
| `istio_tcp_sent_bytes_total` | Counter | TCP bytes sent |
| `istio_tcp_received_bytes_total` | Counter | TCP bytes received |
| `istio_tcp_connections_opened_total` | Counter | TCP connections opened |

### Dashboards

```bash
istioctl dashboard kiali         # Service topology + health
istioctl dashboard grafana       # Pre-built Istio dashboards
istioctl dashboard jaeger        # Distributed tracing
istioctl dashboard prometheus    # Raw metrics
```

### Distributed Tracing

Applications must propagate these headers for trace correlation:
- `traceparent` (W3C TraceContext)
- `x-request-id`
- `x-b3-traceid`, `x-b3-spanid`, `x-b3-parentspanid`, `x-b3-sampled` (B3)

## Troubleshooting

```bash
# Analyze configuration for issues
istioctl analyze -n production

# Check proxy sync status
istioctl proxy-status

# View proxy configuration
istioctl proxy-config routes <pod-name> -n production
istioctl proxy-config clusters <pod-name> -n production
istioctl proxy-config endpoints <pod-name> -n production

# Check proxy logs
kubectl logs <pod-name> -c istio-proxy -n production

# Debug connection issues
istioctl proxy-config log <pod-name> --level debug

# Verify mTLS status
istioctl experimental describe pod <pod-name> -n production   # sidecar mode
istioctl ztunnel-config workloads                             # ambient: PROTOCOL = HBONE
```

## Common Pitfalls

1. **PERMISSIVE mode left in production**: After migration, switch to STRICT mTLS to prevent plaintext traffic.
2. **VirtualService without DestinationRule subsets**: Traffic splitting requires both VirtualService (weights) and DestinationRule (subset definitions).
3. **Not propagating trace headers**: Without application-level header propagation, distributed traces are disconnected spans.
4. **Sidecar resource waste**: Istio's benchmark (1.24, 1000 RPS, 1 KB, 2 workers) measured ~60 MB and ~0.20 vCPU per sidecar versus ~12 MB and ~0.06 vCPU per ztunnel. For large clusters, consider ambient mode.
5. **Gateway API vs Istio API confusion**: Both work. Gateway API is the Kubernetes standard; Istio API (VirtualService/Gateway) offers more Istio-specific features. Pick one and be consistent.
6. **Waypoint not deployed for L7**: In ambient mode, L7 features (HTTP routing, L7 auth policies) require a waypoint proxy that the namespace/service is enrolled to (`istio.io/use-waypoint`). Without it, only L4 mTLS and L4 auth work.
7. **istioctl version mismatch**: Always use `istioctl` version matching the installed Istio control plane version.

## Official Vendor Sources
Cite and fetch only these domains for Istio; anything else needs owner vetting.
- Vendor: Istio (CNCF project); Red Hat for OpenShift Service Mesh
- Domains: `istio.io`, `github.com/istio`, `docs.redhat.com` (OSSM)
- Key pages: https://istio.io/latest/docs/concepts/security/, https://istio.io/latest/docs/releases/supported-releases/, https://istio.io/latest/news/releases/, https://docs.redhat.com/en/documentation/red_hat_openshift_service_mesh/3.3/html/installing/ossm-pqc-install

## Post-Quantum Cryptography (PQC)

As of 2026-12, Istio 1.32+ offers hybrid `X25519MLKEM768` by default on TLS connections, alongside classical curves. To **enforce** it, use the opt-in, experimental `COMPLIANCE_POLICY=pqc` (1.27+): TLS 1.3 + `X25519MLKEM768` only. ML-DSA certificates are not supported.

- To require PQC, set `COMPLIANCE_POLICY: "pqc"` on istiod (it propagates to the Envoy proxies istiod injects), and also on ztunnel in ambient mode. Why: the default still accepts classical key exchange.
- For gateway/egress TLS only, set `meshConfig.tlsDefaults.ecdhCurves` (1.26+). Mesh mTLS has no curve setting.
- Never enforce it on public gateways before testing client support. Why: the policy rejects clients without ML-KEM (OpenSSL < 3.5, older Java).
- Always verify via `ssl.curves.X25519MLKEM768` Envoy stats or `openssl s_client -groups X25519MLKEM768`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, config, verification, and FIPS/OpenShift caveats.

## Version-specific guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 1.32 (latest) | `references/versions/1.32.md` | Default hybrid PQC, Gateway API 1.7, ambient policy enforcement changes in patches |
| 1.31 (supported) | `references/versions/1.31.md` | Agentgateway and canary waypoints, zone-aware LB, release artifact hosting move |
| 1.30 (EOL 2026-12-16) | `references/versions/1.30.md` | Gateway API 1.5 CRD requirement; read when upgrading from 1.30 or older |

## Reference Files

Read these for implementation depth:

- `references/architecture.md` -- istiod, Envoy, ztunnel, waypoint, HBONE, ambient vs sidecar internals. Read for architecture questions.
- `references/best-practices.md` -- Traffic management patterns, security policies, observability setup, ambient vs sidecar selection. Read for design questions.
- `references/encryption.md` -- Storage (etcd/Secrets/registry) and transport (TLS/mTLS) encryption defaults, PQ status, actions, sources. Read for encryption-at-rest, TLS or key-management questions.
- `references/pqc-security.md` -- Post-quantum TLS (`COMPLIANCE_POLICY=pqc`, `ecdhCurves`), verification, CA hardening. Read for PQC/quantum-safe questions.
