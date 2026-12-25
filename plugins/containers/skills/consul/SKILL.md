---
name: consul
description: "Expert coverage of Consul Connect service mesh: Consul Dataplane, intentions, ServiceRouter, ServiceSplitter, mesh gateways, multi-datacenter federation, transparent proxy, and hybrid platform support (Kubernetes + VMs). Use for \"Consul Connect\", \"Consul mesh\", \"intentions\", \"ServiceRouter\", \"Consul Dataplane\", \"mesh gateway\", \"Consul service mesh\", \"Consul on Kubernetes\". Do NOT use for HashiCorp Vault secrets management, dynamic secrets, or PKI/certificate issuance -- that's the `vault` skill (in the `security` plugin), even though both are HashiCorp products often deployed together."
license: MIT
---

# Consul Connect

This skill covers Consul Connect, HashiCorp Consul's service mesh capability. Consul Connect is unique among service meshes: it works across Kubernetes, VMs, bare metal, and cloud-native services, making it the choice for hybrid and multi-platform environments. Covers:

- Consul Dataplane (lightweight sidecar, replaced client agent model)
- Intentions (service-to-service access control at L4 and L7)
- L7 traffic management (ServiceRouter, ServiceSplitter, ServiceResolver)
- Mesh gateways for multi-datacenter and multi-cluster communication
- Transparent proxy (automatic traffic interception on Kubernetes)
- Consul server cluster (Raft consensus, service catalog, KV store)
- Vault integration for CA and secrets management
- Kubernetes Helm deployment and CRD-based configuration

## Releases, License, and Support (as of 2026-12)

| Line | Status | Envoy | Kubernetes (consul-k8s) |
|---|---|---|---|
| 2.1 (latest: 2.1.1) | Current; 2.1.0 released 2026-10-21 | 1.39, 1.38, 1.37 | 1.32-1.37 (2.1.x) |
| 2.0 (latest: 2.0.4) | Enterprise: in support | 1.38, 1.37, 1.35 | 1.30-1.35 (2.0.x) |
| 1.22 | Planned end of support 2026-10-31 (passed) | 1.35, 1.34, 1.33 | 1.30-1.35 (1.9.x) |
| 1.21 LTS | Enterprise LTS until 2027-04-30; the last LTS release | 1.34-1.31 (CE row; LTS differs) | 1.30-1.37 (1.8.x) |

- consul-k8s 2.1.1 is the matching chart and CLI release. Since 2.0, consul-k8s and Consul share version numbers.
- Versioning is IBM `V.M.F`, not semver: `V` (April) starts a support lifecycle, `M` (October) adds features within it, `F` is a monthly fix. 2.1 is a modification release of 2, not a new lifecycle.
- Enterprise 2.x follows IBM Support Cycle-2; planned end of support for 2.y is 2028-04-30 (paid extended support to 2029-04-30, ongoing to 2032-04-30).
- Community Edition is under the Business Source License 1.1 (1.17.0 and later, licensor IBM; each version converts to MPL 2.0 after four years). The documented compatibility matrix covers only the latest major release for CE.
- Enterprise 2.x requires an IBM license: upgrade to 1.21.7+ent or later and switch licenses before moving to 2.0.
- Enterprise-only: namespaces, admin partitions, sameness groups, network areas, redundancy zones, audit logging, multi-port mesh routing, LTS.

## How to Approach Tasks

1. **Classify** the request:
   - **Access control** -- Intentions (L4/L7 service-to-service authorization)
   - **Traffic management** -- ServiceRouter, ServiceSplitter, ServiceResolver patterns
   - **Architecture** -- Load `references/architecture.md` for Dataplane, mesh gateways, multi-DC
   - **Installation** -- Helm chart configuration, Kubernetes CRDs
   - **Multi-platform** -- VM enrollment, catalog sync, hybrid mesh

2. **Determine platform** -- Is the user on Kubernetes, VMs, bare metal, or a mix? This changes the deployment model significantly.

3. **Load context** -- Read `references/architecture.md` for deep architectural knowledge.

4. **Analyze** -- Apply Consul-specific reasoning. Consul is not Kubernetes-only like Istio or Linkerd.

5. **Recommend** -- Provide actionable guidance with Helm values, CRD manifests, and CLI commands.

6. **Verify** -- Suggest validation steps (`consul intention check`, Consul UI, proxy status).

## Core Architecture

```
Consul Server Cluster (3 or 5 nodes, Raft consensus)
  |-- Service Catalog: registry of all services and their health
  |-- Intentions: access control rules (L4/L7)
  |-- Configuration: centralized KV store, ServiceRouter, ServiceSplitter
  |-- Certificate Authority: built-in CA or Vault integration
  |-- Service Discovery: DNS and HTTP API
  |
  Per Service Instance (Kubernetes or VM):
    Consul Dataplane (lightweight sidecar process)
    |-- Manages local Envoy proxy configuration
    |-- Receives xDS from Consul servers over one gRPC connection
    |-- No full Consul client agent needed (since 1.14)
    |
    Envoy Proxy (sidecar)
    |-- Enforces intentions (L4 and L7)
    |-- Handles mTLS (certificate exchange, encryption)
    |-- Reports telemetry (Prometheus metrics, access logs)
    |-- Applies L7 routing rules
```

### Consul Dataplane vs Legacy Client Agent

| Aspect | Client Agent (Legacy) | Consul Dataplane |
|---|---|---|
| Architecture | Full Consul agent per node | Sidecar per service instance, bundling Envoy |
| Resource usage | High (gossip, health checks, cache) | Low (gRPC to servers only) |
| Networking | Agent port exposure (8301, 8500, etc.) | gRPC only |
| Kubernetes | DaemonSet of agents | Sidecar per pod |
| Startup time | Slower (gossip join, sync) | Fast (direct gRPC) |
| Introduced | Original | Consul 1.14+ |

**Recommendation**: Always use Consul Dataplane for new deployments. Client agent model is legacy.

## Installation (Kubernetes)

```bash
helm repo add hashicorp https://helm.releases.hashicorp.com
helm install consul hashicorp/consul \
  --version 2.1.1 \
  --namespace consul \
  --create-namespace \
  --values consul-values.yaml
```

### Production Helm Values

```yaml
global:
  name: consul
  datacenter: dc1
  image: hashicorp/consul:2.1.1
  tls:
    enabled: true
    enableAutoEncrypt: true
  acls:
    manageSystemACLs: true
  metrics:
    enabled: true
    enableAgentMetrics: true
    enableGatewayMetrics: true

server:
  replicas: 3
  storage: 20Gi
  storageClass: fast-ssd
  resources:
    requests:
      cpu: 500m
      memory: 512Mi
    limits:
      cpu: 2000m
      memory: 2Gi

connectInject:
  enabled: true
  default: true              # auto-inject sidecars into all pods
  transparentProxy:
    defaultEnabled: true     # capture all traffic via iptables
  metrics:
    defaultEnabled: true
    defaultPrometheusScrapePort: 20200
  # Enterprise only (also set global.enableConsulNamespaces: true):
  # consulNamespaces:
  #   mirroringK8S: true     # mirror K8s namespaces to Consul

meshGateway:
  enabled: true
  replicas: 2
  service:
    type: LoadBalancer
  wanAddress:
    source: Service

terminatingGateways:
  enabled: true
  defaults:
    replicas: 1

ui:
  enabled: true
  service:
    type: ClusterIP

dns:
  enabled: true
```

## Intentions (Access Control)

Intentions are Consul's service-to-service authorization rules.

### L4 Intentions (Connection-Level)

```bash
# CLI (create is deprecated; prefer a service-intentions config entry)
consul intention create -allow frontend api

# CLI: Default deny all
consul intention create -deny '*' '*'

# List and check intentions
consul intention list
consul intention check frontend api
```

### L7 Intentions (Request-Level)

```yaml
# CRD: L7 intention with HTTP permissions
apiVersion: consul.hashicorp.com/v1alpha1
kind: ServiceIntentions
metadata:
  name: api
  namespace: production
spec:
  destination:
    name: api
  sources:
  - name: frontend
    permissions:
    - action: allow
      http:
        methods: ["GET"]
        pathPrefix: /api/v1/
    - action: allow
      http:
        methods: ["POST"]
        pathPrefix: /api/v1/orders
    - action: deny       # deny everything else from frontend
      http:
        pathPrefix: /

  - name: admin-service
    action: allow         # full access for admin

  - name: '*'
    action: deny          # deny all other services
```

**L4 vs L7**: L4 intentions evaluate per-connection (allow/deny the TCP connection). L7 intentions evaluate per-request (allow/deny based on HTTP method, path, headers). L7 requires `protocol: http` in ServiceDefaults.

### Intention Precedence

Destination specificity ranks above source specificity:

1. **Exact source + exact destination** (most specific)
2. **Wildcard source + exact destination**
3. **Exact source + wildcard destination**
4. **Wildcard source + wildcard destination** (least specific)

With no matching intention, the ACL default policy decides.

## L7 Traffic Management

### ServiceDefaults (Protocol Configuration)

```yaml
# Required: set protocol for L7 features
apiVersion: consul.hashicorp.com/v1alpha1
kind: ServiceDefaults
metadata:
  name: api
spec:
  protocol: http          # http | grpc | tcp | http2
  meshGateway:
    mode: local           # local | remote | none
  expose:
    checks: true          # expose health check endpoints
  maxInboundConnections: 1000
```

### ServiceRouter (Path-Based Routing)

```yaml
apiVersion: consul.hashicorp.com/v1alpha1
kind: ServiceRouter
metadata:
  name: api
spec:
  routes:
  - match:
      http:
        pathPrefix: /api/v2
    destination:
      service: api-v2
      requestTimeout: 10s
      numRetries: 3
      retryOnStatusCodes: [503]

  - match:
      http:
        header:
        - name: x-canary
          exact: "true"
    destination:
      service: api-canary

  # Default route (no match = catch-all)
  - destination:
      service: api
```

### ServiceSplitter (Traffic Splitting)

```yaml
apiVersion: consul.hashicorp.com/v1alpha1
kind: ServiceSplitter
metadata:
  name: api
spec:
  splits:
  - weight: 90
    service: api
    serviceSubset: v1
  - weight: 10
    service: api
    serviceSubset: v2
```

### ServiceResolver (Subsets and Failover)

```yaml
apiVersion: consul.hashicorp.com/v1alpha1
kind: ServiceResolver
metadata:
  name: api
spec:
  defaultSubset: v1
  subsets:
    v1:
      filter: "Service.Meta.version == v1"
    v2:
      filter: "Service.Meta.version == v2"
  failover:
    '*':
      datacenters: ["dc2", "dc3"]
  connectTimeout: 5s
  requestTimeout: 10s
```

Order of evaluation: ServiceRouter, then ServiceSplitter, then ServiceResolver.

## Multi-Datacenter / Multi-Cluster

Two strategies link datacenters:

| Strategy | Model | Use when |
|---|---|---|
| Cluster peering | Independent clusters exchange a peering token; services are shared with `exported-services` | Separate teams or lifecycles; on Kubernetes use the `PeeringAcceptor` and `PeeringDialer` CRDs |
| WAN federation | Secondary datacenters join a primary and share its CA, ACLs, and intentions | One operator runs all datacenters as one unit |

Community Edition covers basic peering and federation. Network areas and peering between multiple admin partitions require Enterprise.

Enable `global.peering.enabled` (peering) or `global.federation.enabled` (WAN federation) in Helm. See `references/architecture.md` for WAN federation values.

### Mesh Gateways

Mesh gateways route mTLS traffic between datacenters:

```
DC1:  Service A --> Envoy sidecar --> Mesh Gateway (DC1)
                                          |
                                    (mTLS over WAN)
                                          |
DC2:                                 Mesh Gateway (DC2) --> Envoy sidecar --> Service B
```

Gateway modes:
- **local**: Sidecar connects to a mesh gateway in its own datacenter, which forwards to the destination
- **remote**: Sidecar connects directly to a gateway in the destination datacenter (default for peered clusters)
- **none**: Sidecar connects directly to the destination (default for WAN federation; treated as `remote` for peers)

### Service Discovery Across DCs

```bash
# DNS query for service in another datacenter
dig @consul-dns api.service.dc2.consul

# HTTP API
curl http://consul:8500/v1/health/service/api?dc=dc2
```

## Gateway Types

| Gateway | Purpose | Use Case |
|---|---|---|
| Mesh Gateway | Cross-datacenter service mesh traffic | Multi-DC communication |
| API Gateway | Expose mesh services to external clients | North-south traffic; use for all new ingress |
| Ingress Gateway (deprecated) | Older ingress mechanism | Existing deployments only; migrate to API Gateway |
| Terminating Gateway | Allow meshed services to reach external services | Database, API outside mesh |

On Kubernetes, API Gateway uses Gateway API resources with `gatewayClassName: consul`. In 2.1, the Standard API gateway uses Gateway API v1.6 CRDs; check the upgrade steps before changing `global.crds` values.

### Terminating Gateway

```yaml
apiVersion: consul.hashicorp.com/v1alpha1
kind: TerminatingGateway
metadata:
  name: terminating-gateway
spec:
  services:
  - name: external-db
    caFile: /consul/tls/ca.pem
  - name: external-api
```

## Transparent Proxy (Kubernetes)

Transparent proxy captures all TCP traffic from pods via nftables (iptables before 2.1), routing it through the Envoy sidecar without application changes:

```yaml
connectInject:
  transparentProxy:
    defaultEnabled: true
```

Benefits:
- No service URL changes (applications use Kubernetes DNS as normal)
- All traffic is automatically encrypted with mTLS
- Intentions are enforced on all connections, not just explicitly configured ones

## Vault Integration

```yaml
# Use Vault as CA instead of built-in
global:
  secretsBackend:
    vault:
      enabled: true
      consulServerRole: consul-server
      consulClientRole: consul-client
      consulCARole: consul-ca
      connectCA:
        address: https://vault.example.com
        rootPKIPath: connect-root
        intermediatePKIPath: connect-intermediate
        authMethodPath: kubernetes
```

## Common Pitfalls

1. **Forgetting ServiceDefaults protocol**: L7 intentions and routing require `protocol: http` in ServiceDefaults. Without it, everything is L4 TCP.
2. **ACL token management**: Production requires ACLs. Ensure `manageSystemACLs: true` for automatic bootstrap.
3. **Mesh gateway sizing**: Mesh gateways handle all cross-DC traffic. Under-provisioning causes bottlenecks.
4. **Transparent proxy + external services**: Outbound traffic to non-mesh destinations passes through unencrypted by default; route external services through a terminating gateway to apply intentions, and set `TransparentProxy.MeshDestinationsOnly` in the `mesh` entry to block the rest.
5. **Consul server resource limits**: Raft consensus requires consistent performance. Use SSDs and adequate CPU/memory for server pods.
6. **Namespace mirroring**: Enterprise only: enable `connectInject.consulNamespaces.mirroringK8S` to keep Kubernetes and Consul namespaces aligned.
7. **Health check ports**: On Kubernetes, the injector rewrites HTTP probes by default (`connectInject.transparentProxy.defaultOverwriteProbes`). Elsewhere, expose health check endpoints with `expose.checks: true` in ServiceDefaults.

## Official Vendor Sources
Cite and fetch only these domains for Consul; anything else needs owner vetting.
- Vendor: HashiCorp (an IBM company)
- Domains: `developer.hashicorp.com`, `github.com/hashicorp`, `helm.releases.hashicorp.com`
- Key pages: https://developer.hashicorp.com/consul/docs/secure/security-model/core, https://developer.hashicorp.com/consul/docs/secure/encryption, https://developer.hashicorp.com/consul/docs/secure/encryption/post-quantum

## Post-Quantum Cryptography (PQC)

As of 2026-12, Consul 2.1+ supports hybrid `X25519MLKEM768` key exchange for agent TLS (`tls_ecdh_curves`) and mesh TLS (`ECDHCurves` in the `mesh` entry). It auto-selects `["X25519MLKEM768","X25519"]` when the TLS 1.3 minimum is set with no explicit groups. Certificates stay classical (no ML-DSA). Consul 1.x has no documented PQC setting.

- Always set both `TLSMinVersion` and `TLSMaxVersion = "TLSv1_3"` on mesh directions. Why: the max is not raised automatically, and Envoy upstreams may stay on TLS 1.2 without ML-KEM.
- Always upgrade Envoy/Consul Dataplane, the Helm chart, and the Mesh CRD before writing `ECDHCurves`. Why: Envoy rejects unknown group names at TLS-context init.
- Always verify fresh handshakes via Envoy `ssl.curves.X25519MLKEM768` stats. Never treat accepted config or the `X25519` fallback as PQ-protected.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for config (CLI, agent HCL, Kubernetes Mesh CRD), verification, FIPS caveats, and uncovered paths.

## Version-specific guidance

| Version | Read | Headline |
|---|---|---|
| 2.1 | `references/versions/2.1.md` | nftables transparent proxy, API gateway TLS behavior change, hybrid PQ TLS, request limits |
| 2.0 | `references/versions/2.0.md` | IBM `V.M.F` versioning and license, Enterprise multi-port routing |

## Reference Files

Read these for implementation depth:

- `references/versions/2.1.md`, `references/versions/2.0.md` -- Changes, breaking changes, and upgrade notes. Read before any upgrade.

- `references/pqc-security.md` -- Post-quantum TLS for agents and mesh (Consul 2.1+), migration order, verification, gaps. Read for PQC/quantum-safe questions.

- `references/architecture.md` -- Consul Dataplane, intentions, ServiceRouter/Splitter/Resolver, mesh gateways, multi-DC federation. Read for architecture questions.
- `references/encryption.md` -- Storage and transport encryption baseline, PQ status, actions, vendor sources. Read for encryption-at-rest, TLS/mTLS, or quantum-safe questions.
