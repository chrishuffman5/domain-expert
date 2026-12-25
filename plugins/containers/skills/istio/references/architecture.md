# Istio Architecture

## Control Plane: istiod

istiod is the single binary that encompasses all control plane functionality:

```
istiod
  |-- Pilot
  |     |-- Service discovery (watches Kubernetes API for Services, Endpoints, Pods)
  |     |-- Configuration distribution (translates Istio CRDs to Envoy xDS)
  |     |-- xDS server (pushes config to proxies via gRPC streaming)
  |     +-- Gateway API controller (reconciles Gateway/HTTPRoute resources)
  |
  |-- Citadel (Certificate Authority)
  |     |-- Issues workload certificates (SPIFFE X.509 SVIDs)
  |     |-- Certificate rotation (agent-driven)
  |     +-- Root CA management (self-signed, plug-in cacerts, external CA)
  |
  +-- Galley (Configuration Validation)
        |-- Validates Istio CRD syntax and semantics
        |-- Distributes validated config to Pilot
        +-- Webhook validation for user-facing API objects
```

### xDS Protocol

istiod pushes configuration to proxies using Envoy's xDS (discovery service) APIs:

| xDS API | Full Name | What It Configures |
|---|---|---|
| LDS | Listener Discovery | What ports/protocols to listen on |
| RDS | Route Discovery | HTTP routing rules (VirtualService -> routes) |
| CDS | Cluster Discovery | Upstream endpoints (DestinationRule -> clusters) |
| EDS | Endpoint Discovery | Individual pod IPs for each cluster |
| SDS | Secret Discovery | TLS certificates for mTLS |

```
istiod (xDS server)
  |
  gRPC streaming (ADS - Aggregated Discovery Service)
  |
  Envoy sidecar / waypoint / gateway
  (applies LDS, RDS, CDS, EDS, SDS configuration)
```

ztunnel also uses xDS, but receives purpose-built workload/service and authorization resources instead of Envoy's LDS/RDS/CDS/EDS.

### istiod Scaling

```yaml
# Production istiod deployment
apiVersion: apps/v1
kind: Deployment
metadata:
  name: istiod
  namespace: istio-system
spec:
  replicas: 2    # HA: at least 2 for production
  # istiod is stateless -- scales horizontally
  # Each proxy connects to one istiod instance
  # Leader election for singleton operations (CA root rotation)
```

Size istiod from observed load: CPU and memory scale with the amount of configuration and the number of connected proxies. Set requests from measurements and enable HPA.

## Data Plane: Ambient Mode

### ztunnel Architecture

```
ztunnel (DaemonSet, one per node)
  |-- Rust-based (not Envoy)
  |-- istio-cni node agent sets iptables/nftables redirection inside each pod's network namespace;
  |   ztunnel listens in that namespace (15008, 15006, 15001)
  |-- mTLS handshake using per-identity workload certificates from istiod
  |-- HBONE tunnel establishment (HTTP/2 CONNECT)
  |-- L4 authorization policy evaluation
  |-- L4 telemetry emission (connection metrics)
  |-- Transparent to applications
  |
  +-- Traffic flow (same node or cross node):
        Pod A --> ztunnel --HBONE (mTLS)--> ztunnel --> Pod B
```

Works with any Kubernetes CNI plugin (`istio-cni` chains after it).

### HBONE Protocol Details

HBONE combines HTTP/2, HTTP CONNECT and mTLS on TCP port 15008:

```
1. Source ztunnel opens an mTLS HTTP/2 connection for a source/destination identity pair
2. Sends a CONNECT request for the destination address
3. Destination side verifies the peer certificate and authorization
4. Tunnel established -- TCP traffic flows bidirectionally
5. Further application connections for the same identity pair are multiplexed onto it
```

### Waypoint Proxy Architecture

```
Waypoint Proxy (Envoy-based Deployment, GatewayClass istio-waypoint)
  |-- Created per namespace, service, or pod; used after istio.io/use-waypoint enrollment
  |-- Adds L7 processing (HTTP, gRPC)
  |-- Applies HTTPRoute rules (VirtualService in ambient is Alpha; TCPRoute/TLSRoute Alpha)
  |-- Enforces L7 AuthorizationPolicy (methods, paths, headers) attached via targetRefs
  |-- Generates L7 metrics (request count, latency, error rate)
  |-- Only deployed when L7 features are needed
  |
  Traffic flow with waypoint:
    ztunnel (source) --> waypoint proxy --> ztunnel (destination) --> Pod
```

`EnvoyFilter` is not supported on waypoints. Traffic from sidecars bypasses waypoints. Ingress gateways bypass them unless the Service or Namespace is labeled `istio.io/ingress-use-waypoint=true`.

Waypoint provisioning:
```bash
# Deploy a waypoint and enroll the namespace
istioctl waypoint apply --namespace production --enroll-namespace

# Deploy a waypoint for one service, then enroll that service
istioctl waypoint apply -n production --name myapp-waypoint --for service
kubectl label service myapp -n production istio.io/use-waypoint=myapp-waypoint

# List / check
istioctl waypoint list -n production
istioctl waypoint status -n production

# Delete (by name, or --all)
istioctl waypoint delete myapp-waypoint -n production
istioctl waypoint delete --all -n production
```

`--for` accepts `service` (default), `workload`, `all`, `none`. A missing or unready waypoint is bypassed, not fail-closed: if L7 policy is a security requirement, also add an L4 `AuthorizationPolicy` that allows only the waypoint's identity.

### Ambient vs Sidecar Resource Comparison

Istio's published benchmark (Istio 1.24; 1000 RPS, 1 KB payload; 2 worker threads for Envoy):

| Proxy | vCPU | Memory |
|---|---|---|
| Sidecar (one per pod) | ~0.20 | ~60 MB |
| Waypoint (shared) | ~0.25 | ~60 MB |
| ztunnel (one per node) | ~0.06 | ~12 MB |

Envoy memory grows with the configuration it holds. Sidecar injection requires a pod restart; ambient enrollment does not. L7 features are always available with sidecars and need a waypoint in ambient.

## Data Plane: Sidecar Mode

### Envoy Sidecar Injection

Istio uses a Kubernetes mutating admission webhook (`istio-sidecar-injector`) to inject the Envoy sidecar:

1. Pod creation request arrives at API server
2. Webhook intercepts and adds:
   - `istio-init` init container (configures iptables rules; not used with the Istio CNI node agent)
   - `istio-proxy` (Envoy), as a native sidecar (init container with `restartPolicy: Always`) by default for eligible pods since 1.27
3. iptables redirects:
   - Outbound: All TCP traffic from app redirected to Envoy port 15001
   - Inbound: All TCP traffic to pod redirected to Envoy port 15006
   - Excluded: Envoy's own traffic, configured exclusions

### Envoy Internal Architecture (per sidecar)

```
Envoy Proxy
  |-- Listeners (inbound :15006, outbound :15001)
  |-- Filter chains (per listener, selected by SNI/port)
  |     |-- Network filters (TCP proxy, HTTP connection manager)
  |     |-- HTTP filters (router, RBAC, JWT authn, fault injection)
  |-- Clusters (upstream endpoint groups)
  |-- Endpoints (individual pod IPs, from EDS)
  |-- Routes (HTTP routing rules, from RDS)
  |-- Secrets (mTLS certificates, from SDS)
  +-- Access log (structured log per request)
```

### Sidecar Resource Customization

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: myapp
spec:
  template:
    metadata:
      annotations:
        # Customize sidecar resources
        sidecar.istio.io/proxyMemory: "128Mi"
        sidecar.istio.io/proxyMemoryLimit: "256Mi"
        sidecar.istio.io/proxyCPU: "100m"
        sidecar.istio.io/proxyCPULimit: "500m"
        # Exclude ports from interception
        traffic.sidecar.istio.io/excludeOutboundPorts: "3306,6379"
        traffic.sidecar.istio.io/excludeInboundPorts: "9090"
```

## Installation Profiles

```bash
# Ambient (recommended for new deployments)
istioctl install --set profile=ambient

# Default (sidecar mode with ingress gateway)
istioctl install --set profile=default

# Minimal (istiod only, no gateways)
istioctl install --set profile=minimal

# Custom
istioctl install -f custom-istiooperator.yaml

# Verify installation
kubectl get pods -n istio-system
istioctl analyze --all-namespaces
```

Other built-in profiles: `demo`, `remote`, `empty`, `preview`. Platform settings are separate (`--set values.global.platform=...`).

### IstioOperator Custom Configuration

```yaml
apiVersion: install.istio.io/v1alpha1
kind: IstioOperator
metadata:
  name: istio-config
spec:
  profile: ambient
  meshConfig:
    accessLogFile: /dev/stdout
    accessLogFormat: |
      [%START_TIME%] "%REQ(:METHOD)% %REQ(X-ENVOY-ORIGINAL-PATH?:PATH)% %PROTOCOL%"
      %RESPONSE_CODE% %RESPONSE_FLAGS% %BYTES_RECEIVED% %BYTES_SENT%
      %DURATION% %RESP(X-ENVOY-UPSTREAM-SERVICE-TIME)%
      "%REQ(X-FORWARDED-FOR)%" "%REQ(USER-AGENT)%"
      "%REQ(X-REQUEST-ID)%" "%REQ(:AUTHORITY)%"
      "%UPSTREAM_HOST%" %UPSTREAM_CLUSTER%
    enableTracing: true
    defaultConfig:
      tracing:
        sampling: 10.0    # 10% sampling rate
  components:
    ingressGateways:
    - name: istio-ingressgateway
      enabled: true
      k8s:
        service:
          type: LoadBalancer
        resources:
          requests:
            cpu: 500m
            memory: 256Mi
          limits:
            cpu: 2000m
            memory: 1Gi
        hpaSpec:
          minReplicas: 2
          maxReplicas: 5
```

## Certificate Management

### Default CA (istiod)

istiod generates a self-signed root CA at startup and issues workload certificates:

```
Root CA (istiod self-signed or external)
  |
  Workload Certificate (per service account identity)
    SAN: spiffe://cluster.local/ns/<namespace>/sa/<service-account>
    Validity: 24h (default, configurable)
    Key type: sidecars RSA 2048 by default (ECDSA via ECC_SIGNATURE_ALGORITHM); ztunnel P-256
```

### External CA Integration

For production, plug in your own intermediate CA instead of the self-signed root:

```bash
kubectl create secret generic cacerts -n istio-system \
  --from-file=ca-cert.pem --from-file=ca-key.pem \
  --from-file=root-cert.pem --from-file=cert-chain.pem
```

cert-manager can be integrated through `istio-csr`. Set `PILOT_DISABLE_SELF_SIGNED_CA=true` (1.32+) to make istiod fail instead of falling back to a self-signed root.

### Certificate Rotation

Workload certificates are rotated automatically before expiry; the sidecar agent's default grace period ratio is 0.5 (`SECRET_GRACE_PERIOD_RATIO`). No application restart required.

## Multi-Cluster Topologies

### Primary-Remote

One cluster runs istiod (primary), others connect to it (remote):
```
Primary cluster:  istiod + workloads
Remote cluster:   workloads only (connect to primary istiod)
```

### Multi-Primary

Each cluster runs its own istiod, sharing a common root CA:
```
Cluster East:  istiod-east + workloads
Cluster West:  istiod-west + workloads
Both share root CA for cross-cluster mTLS
```

### Ambient Multi-Cluster (multi-network: Beta since 1.29)

Each cluster has its own istiod and ztunnel; cross-cluster traffic flows through east-west gateways over HBONE. Current limits (check the ambient multicluster install page):

- Multi-primary, multi-network only. Primary-remote does not work; single-network is untested.
- Waypoints must have identical names and configuration in all clusters.
- Service scope configuration must match across clusters.
- Mixing with sidecar multicluster in existing production deployments is not recommended.
