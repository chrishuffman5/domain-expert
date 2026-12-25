# Linkerd Architecture

## Control Plane

### Component Architecture

```
Linkerd Control Plane (namespace: linkerd)
  |
  |-- destination (Deployment)
  |     |-- Service discovery: watches Kubernetes API for Services, Endpoints, EndpointSlices
  |     |-- Policy distribution: pushes ServiceProfile, Server, AuthorizationPolicy to proxies
  |     |-- Endpoint selection: provides weighted endpoint lists to proxies
  |     |-- Protocol hint: tells proxies whether to use HTTP/2 for backend connections
  |     +-- Serves ServiceProfile and route configuration to proxies
  |
  |-- identity (Deployment)
  |     |-- Certificate Authority: issues X.509 workload certificates
  |     |-- Identity: <sa>.<ns>.serviceaccount.identity.linkerd.cluster.local
  |     |-- Certificate rotation: 24-hour default lifetime, auto-rotated
  |     |-- Trust anchor management: root CA that all proxies trust
  |     +-- CSR handling: proxies request certs via gRPC
  |
  +-- proxy-injector (Deployment)
        |-- Mutating admission webhook
        |-- Injects linkerd2-proxy (native sidecar by default since 2.20) + linkerd-init
        |-- Configures iptables for traffic interception
        +-- Applies annotations for proxy configuration
```

### Control Plane Sizing

Use HA mode in production (`linkerd install --ha`): replicas plus resource requests. Destination controller memory scales with cluster size and pod churn; 2.20 cut it by almost 85% in some cases.

## Data Plane: linkerd2-proxy

### Proxy Architecture

```
linkerd2-proxy (Rust, per pod)
  |
  |-- Inbound listener (:4143)
  |     |-- Accept mTLS connections from other proxies
  |     |-- Decrypt, verify client identity
  |     |-- Apply authorization policies
  |     |-- Route to application container on localhost
  |     +-- Emit inbound metrics
  |
  |-- Outbound listener (:4140)
  |     |-- Intercept outbound connections from application (via iptables)
  |     |-- Protocol detection (HTTP/1, HTTP/2, gRPC, TCP, opaque)
  |     |-- Service discovery lookup (via destination service)
  |     |-- Load balance across endpoints
  |     |-- Establish mTLS to destination proxy
  |     |-- Apply routing, retries, timeouts (HTTPRoute/annotations, or ServiceProfile)
  |     +-- Emit outbound metrics
  |
  |-- Admin listener (:4191)
  |     |-- /metrics (Prometheus scrape endpoint)
  |     |-- /ready (readiness probe)
  |     |-- /live (liveness probe)
  |     +-- /shutdown (graceful shutdown trigger)
  |
  +-- Identity client
        |-- Request workload certificate from identity service
        |-- Rotate certificate before expiry
        +-- Key kept in a tmpfs emptyDir; never leaves the pod
```

### Protocol Detection

linkerd2-proxy automatically detects the protocol of each connection:

1. **Read first bytes**: Proxy reads the first few bytes of the connection
2. **Match protocol**: HTTP/1.1 (starts with method), HTTP/2 (connection preface `PRI * HTTP/2.0`), TLS (ClientHello)
3. **Timeout**: If protocol cannot be detected within 10 seconds, fall back to TCP
4. **Opaque ports**: Ports annotated as opaque skip detection and are treated as raw TCP

```yaml
# Mark a port as opaque (skip protocol detection)
metadata:
  annotations:
    config.linkerd.io/opaque-ports: "3306,6379,5432"
```

Opaque ports are forwarded as raw TCP with mTLS. No L7 metrics, retries, or routing.

### Declaring Protocols

For server-speaks-first protocols declare the protocol (Service `appProtocol`) or mark the port opaque; otherwise detection waits up to 10 seconds. Default opaque ports: 25, 587, 3306, 4444, 5432, 6379, 9300, 11211.

## mTLS Implementation

### Certificate Chain

```
Trust Anchor (Root CA)
  |
  Issuer Certificate (Intermediate CA, managed by identity service)
  |
  Workload Certificate (per proxy, 24h lifetime)
    Identity: myapp.production.serviceaccount.identity.linkerd.cluster.local
    Not After: 24 hours from issuance
```

### mTLS Handshake Flow

```
Proxy A (client)                    Proxy B (server)
    |                                   |
    |--- ClientHello (with ALPN) ------>|
    |<-- ServerHello + Certificate -----|
    |    (verify against trust anchor)  |
    |--- Certificate (client cert) --->|
    |    (verify against trust anchor)  |
    |--- Finished ------------------->|
    |<-- Finished --------------------|
    |                                   |
    |=== mTLS session established =====|
    |    (application data flows)       |
```

### Post-Quantum Key Exchange (2.19+)

```
Standard TLS 1.3 key exchange:
  X25519 ECDH --> shared secret --> symmetric encryption

Linkerd 2.19+ hybrid key exchange:
  X25519 ECDH + ML-KEM-768 --> combined shared secret --> symmetric encryption

If quantum computer breaks X25519 --> ML-KEM-768 still protects
If ML-KEM-768 is broken         --> X25519 still protects
```

ML-KEM-768 key encapsulation (FIPS 203 sizes):
- Public key: 1184 bytes (vs X25519's 32 bytes)
- Ciphertext: 1088 bytes
- Shared secret: 32 bytes
- Performance: extra handshake bytes and CPU per new connection; no vendor-published latency figure [UNVERIFIED]. See `references/pqc-security.md`.

## Traffic Interception

### iptables Rules (linkerd-init)

The `linkerd-init` init container configures iptables:

```bash
# Outbound: redirect all outgoing TCP to proxy (port 4140)
iptables -t nat -A OUTPUT -p tcp -j REDIRECT --to-port 4140

# Inbound: redirect all incoming TCP to proxy (port 4143)
iptables -t nat -A PREROUTING -p tcp -j REDIRECT --to-port 4143

# Exceptions: skip proxy's own traffic, admin port, ignored ports
iptables -t nat -A OUTPUT -p tcp -m owner --uid-owner 2102 -j RETURN
```

### CNI Plugin (Alternative to init container)

Linkerd's CNI plugin can configure iptables instead of init containers:

```bash
linkerd install-cni | kubectl apply -f -
```

Benefits:
- No init container needed (faster pod startup)
- No `NET_ADMIN` capability required on init container
- Useful where policy forbids `NET_ADMIN` in init containers

The `linkerd-cni` DaemonSet must be installed first, then install the control plane with `linkerd install --linkerd-cni-enabled`. With Cilium set `cni.exclusive=false`.

## Multi-Cluster Architecture

### Gateway Mirroring Model

```
Cluster East:                          Cluster West:
  |-- myapp (Service)                    |-- myapp-east (mirrored Service)
  |-- gateway (LoadBalancer)             |     |-- endpoints: east gateway IP
  |                                      |
  |-- mirror controller                  |-- mirror controller
  |     |-- exports services             |     |-- watches east for exports
  |     |-- manages endpoints            |     |-- creates mirror services
  |                                      |
  +-- link secret (credentials           +-- link secret (credentials
       for west to connect)                    for connecting to east)
```

### Cross-Cluster Traffic Flow

```
Pod (west) --> linkerd-proxy --> myapp-east service
                                   |
                                   v
                              West gateway --> East gateway --> East myapp pod
                                    (mTLS over public internet)
```

### Service Export

```bash
# Export service for mirroring
kubectl --context=east label svc myapp mirror.linkerd.io/exported=true

# Service appears in west cluster
kubectl --context=west get svc myapp-east
```

Traffic can be split between `myapp` and `myapp-east` with weighted `HTTPRoute` backends. Flat-network (`exported=remote-discovery`) and federated (`mirror.linkerd.io/federated=member`) modes skip the gateway.

## Extension Architecture

### Viz Extension

```
linkerd-viz namespace:
  |-- metrics-api: aggregates Prometheus data for CLI/dashboard queries
  |-- tap: live request stream API
  |-- tap-injector: injects tap capability into proxies
  |-- web: dashboard UI
  +-- prometheus: scrapes proxy metrics (optional, can use external)
```

### Tracing

The `linkerd-jaeger` extension is deprecated since 2.19. Configure proxies to export traces to your own OpenTelemetry collector (see https://linkerd.io/2-edge/tasks/distributed-tracing/).

### Third-party Integrations

- Flagger and Argo Rollouts: progressive delivery using Linkerd metrics
- `linkerd-smi` (SMI TrafficSplit): deprecated

## Operational Commands

```bash
# Health check (comprehensive)
linkerd check

# Check specific category
linkerd check --proxy -n production

# Version info
linkerd version

# Inject sidecar
linkerd inject deployment.yaml | kubectl apply -f -

# Uninject sidecar
linkerd uninject deployment.yaml | kubectl apply -f -

# Debug proxy (dump internal state)
linkerd diagnostics proxy-metrics -n production deployment/myapp

# Edge view (who talks to whom with mTLS status)
linkerd viz edges deployment -n production

# Golden signals per deployment
linkerd viz stat deployment -n production

# Golden signals per route (ServiceProfile routes)
linkerd viz routes deployment/myapp -n production

# Live traffic tap
linkerd viz tap deployment/myapp -n production --to deployment/api

# Profile generation (auto-create ServiceProfile from Swagger/OpenAPI)
linkerd profile --open-api swagger.json myapp | kubectl apply -f -
```
