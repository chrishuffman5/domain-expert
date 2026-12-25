---
name: service-mesh
description: "Compares service mesh technologies -- Istio, Linkerd, and Consul Connect -- and helps decide whether a mesh is needed at all. Use for \"service mesh\", \"Istio vs Linkerd\", \"which service mesh\", \"do I need a service mesh\", \"sidecar proxy\", \"ambient mesh\", \"mTLS\", \"service-to-service\", \"mesh comparison\", \"zero trust networking\". Do NOT use for implementation questions about a specific mesh -- use the `istio`, `linkerd`, or `consul` skill."
license: MIT
---

# Service Mesh Overview

This skill covers service mesh technology selection. Use it to decide if a mesh is needed and compare architectures, then read a technology-specific skill for deep implementation questions.

## When to Use This Skill vs. a Technology Skill

**Use this skill when:**
- Deciding whether a service mesh is needed
- Comparing Istio, Linkerd, and Consul Connect
- Architecture and design questions that span mesh technologies
- Understanding service mesh concepts (mTLS, sidecar, data plane, control plane)

**Read a technology skill when:**
- Istio-specific: VirtualService, ambient mesh, ztunnel, Envoy config --> the `istio` skill
- Linkerd-specific: linkerd2-proxy, ServiceProfile, multi-cluster --> the `linkerd` skill
- Consul-specific: Intentions, ServiceRouter, mesh gateways --> the `consul` skill

## How to Approach Tasks

1. **Determine need** -- Does this workload actually need a service mesh? Many applications do not.
2. **Gather context** -- Platform (Kubernetes-only? VMs? hybrid?), scale, team expertise, existing infrastructure, compliance requirements
3. **Load** `references/concepts.md` for service mesh fundamentals if the question involves core concepts
4. **Compare** -- Apply decision framework below with concrete trade-offs
5. **Recommend** -- Specific mesh with rationale, and point to the appropriate technology skill

## Current Versions (as of 2026-12)

| Mesh | Latest | Support notes |
|---|---|---|
| Istio | 1.32.2 | 1.32 and 1.31 are supported; 1.30 ended in December 2026. Kubernetes 1.33-1.37 for 1.32 |
| Linkerd | 2.20 (edge-26.12.5) | The open source project publishes edge releases only; stable builds come from vendors such as Buoyant. Documented for Kubernetes 1.31-1.35 |
| Consul | 2.1.1 (consul-k8s 2.1.1) | BUSL 1.1 license, not open source. Kubernetes 1.32-1.37, Envoy 1.37-1.39 |

## Do You Need a Service Mesh?

### Yes, Consider a Service Mesh When

- **mTLS everywhere**: Regulatory or compliance requirement for encrypted pod-to-pod traffic (PCI-DSS, HIPAA, SOC2)
- **Zero trust networking**: Need identity-based authorization between services, not just network-level controls
- **Complex traffic management**: Canary deployments, A/B testing, traffic mirroring, circuit breaking across many services
- **Observability gaps**: Need per-request metrics, distributed tracing, and service topology without instrumenting every service
- **Multi-cluster/multi-cloud**: Services span multiple clusters that need unified networking and security

### No, Skip the Service Mesh When

- **Small number of services** (< 10): Network policies + application-level TLS is simpler
- **Single cluster, trusted network**: If all services are in one cluster and you trust the network, a mesh adds overhead without clear benefit
- **Team lacks Kubernetes expertise**: A mesh adds significant operational complexity on top of Kubernetes
- **Performance-critical path**: Every mesh adds latency per hop. For ultra-low-latency requirements, benchmark with your own traffic
- **Batch/data processing**: Jobs that don't communicate service-to-service gain nothing from a mesh

### Alternatives to a Full Service Mesh

| Need | Alternative |
|---|---|
| mTLS only | cert-manager + application TLS, or SPIFFE/SPIRE |
| Traffic splitting | Kubernetes Gateway API + a conformant gateway controller |
| Observability | OpenTelemetry + instrumentation library |
| Network policy | Cilium NetworkPolicy (L3/L4/L7) |
| Service discovery | CoreDNS (built into Kubernetes) |

## Service Mesh Comparison

### Architecture Comparison

```
Istio (Sidecar mode):
  istiod (control plane) --> Envoy sidecar per pod (data plane)
  All L4+L7 in every sidecar

Istio (Ambient mode, GA in 1.24):
  istiod --> ztunnel per node (L4: mTLS, auth) + waypoint per namespace (L7: routing, optional)
  Sidecar-less, lower overhead

Linkerd:
  Control plane (destination, identity, proxy-injector) --> linkerd2-proxy per pod (Rust, native sidecar by default since 2.20)
  Opinionated, zero-config mTLS

Consul Connect:
  Consul servers (raft cluster) --> Consul Dataplane + Envoy per service
  Multi-platform (K8s + VMs + bare metal)
```

### Decision Matrix

| Requirement | Istio | Linkerd | Consul Connect |
|---|---|---|---|
| Kubernetes-only | Best (ambient/sidecar) | Best (simplest) | Good |
| Multi-platform (K8s + VMs) | VMs in sidecar mode only | VMs via `ExternalWorkload` (2.15+) | Best |
| Simplicity / fast adoption | Medium | Best | Medium |
| Traffic management richness | Best | Basic | Good |
| Resource overhead | Medium (ambient: low) | Lowest | Medium |
| Proxy memory | ~60 MB per sidecar, ~12 MB per ztunnel (Istio 1.24 benchmark, 1000 RPS) | Small Rust proxy per pod | Envoy per service |
| mTLS setup complexity | PeerAuthentication CRD | Zero config (automatic) | Auto with ACLs |
| L7 routing | VirtualService + Gateway API | Gateway API (HTTPRoute, GRPCRoute); ServiceProfile is legacy | ServiceRouter / ServiceSplitter |
| Multi-cluster | Stable (sidecar); Beta (ambient multi-network, 1.29+) | Gateway, flat-network and federated services | Cluster peering or WAN federation (best) |
| JWT authentication | Built-in (RequestAuthentication) | External | JWT filter |
| Post-quantum key exchange | Default on (1.32+); enforce with `COMPLIANCE_POLICY=pqc` (1.27+) | Default on (2.19+, ML-KEM-768) | Opt-in/auto with TLS 1.3 min (2.1+, `X25519MLKEM768`) |
| Ecosystem / community | Largest (CNCF graduated) | Growing (CNCF graduated) | HashiCorp ecosystem (BUSL license) |
| OpenShift integration | Red Hat OSSM | Community support | Certified |
| UI dashboard | Kiali (topology, health) | Linkerd Viz (extension) | Consul UI |
| p99 latency overhead | Sidecar: higher; ambient: lower | Lowest in Linkerd's own 2025 benchmark (163 ms below sidecar Istio, 11 ms below ambient, at 2,000 RPS) | Benchmark it yourself |

### Selection Recommendations

| Your Situation | Recommended Mesh | Rationale |
|---|---|---|
| Kubernetes-only, want simplicity | **Linkerd** | Zero-config mTLS, lowest overhead, fastest adoption |
| Kubernetes-only, need rich traffic management | **Istio Ambient** | VirtualService, Gateway API, waypoint proxies for L7 |
| Migrating from Istio sidecar | **Istio Ambient** | Incremental namespace-by-namespace migration |
| Multi-platform (K8s + VMs + bare metal) | **Consul Connect** | Strongest non-Kubernetes support: the catalog and proxies treat VMs and pods alike |
| HashiCorp stack (Vault, Nomad, Terraform) | **Consul Connect** | Deep integration with HashiCorp ecosystem |
| OpenShift 4.x | **Istio** (via Red Hat OSSM) | Officially supported by Red Hat |
| Post-quantum security requirement | **Linkerd 2.19+** or **Istio 1.32+** (zero config), or Consul 2.1+ | Linkerd and Istio offer ML-KEM-768 by default; Istio needs `COMPLIANCE_POLICY=pqc` to refuse classical, Consul needs a TLS 1.3 minimum |
| Need largest ecosystem and tooling | **Istio** | Kiali, Jaeger, extensive documentation, large community |
| Performance-critical, minimal latency | **Linkerd** | Purpose-built Rust proxy; confirm with your own benchmark |

## Migration Between Meshes

### Common Migration Patterns

**Istio Sidecar to Istio Ambient:**
1. Install ambient profile alongside existing sidecar
2. Migrate namespace-by-namespace: `kubectl label namespace production istio.io/dataplane-mode=ambient`
3. Remove sidecar injection label
4. Deploy waypoint proxies where L7 features are needed
5. No application changes required

**No Mesh to Linkerd:**
1. Install the Gateway API CRDs, then the Linkerd CRDs and control plane
2. Annotate namespaces: `linkerd.io/inject=enabled`
3. Restart deployments to inject proxy
4. mTLS is automatic -- no additional configuration

**Docker Compose to Consul Connect:**
1. Deploy Consul servers (raft cluster)
2. Register services with Consul catalog
3. Install Consul Dataplane + Envoy sidecar per service
4. Define intentions for access control
5. Enable transparent proxy for automatic traffic capture

## Observability Stack Integration

All major meshes integrate with the same observability tools:

| Layer | Tools |
|---|---|
| Metrics | Prometheus + Grafana |
| Tracing | Jaeger, Zipkin, Tempo (via OpenTelemetry) |
| Logging | Fluentd/Fluent Bit, Loki |
| Topology | Kiali (Istio), Linkerd Viz, Consul UI |

**Important**: Applications must propagate trace context headers for distributed tracing to work. The mesh proxies generate their own spans but cannot correlate them without application-level header propagation.

## Common Pitfalls

1. **Adopting a mesh too early**: Adding a mesh to a small number of services creates operational overhead with minimal benefit. Start with network policies and application-level TLS.
2. **Ignoring resource overhead**: Every sidecar proxy consumes CPU and memory. At scale (1000+ pods), the aggregate overhead is significant. Evaluate ambient/sidecar-less options.
3. **mTLS PERMISSIVE mode in production**: Permissive mode accepts both encrypted and plaintext traffic. Use STRICT mode after migration is complete.
4. **Not propagating trace headers**: The mesh generates proxy-level spans, but without application header propagation, traces are disconnected fragments.
5. **Multi-cluster without planning**: Cross-cluster mesh networking is complex. Start with single-cluster and expand deliberately.
6. **Mixing meshes**: Running multiple meshes in the same cluster causes conflicts (traffic redirection rules, port conflicts). Choose one.

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

As of 2026-12, all three meshes offer hybrid ML-KEM key exchange for mesh mTLS: Linkerd 2.19+ and Istio 1.32+ by default (Istio 1.27+ can enforce it via `COMPLIANCE_POLICY=pqc`), and Consul 2.1+ via `ECDHCurves`/TLS 1.3 minimums. None offers ML-DSA workload or CA certificates.

- Always treat east-west mTLS as a harvest-now-decrypt-later target. Enable PQ key exchange mesh-wide before tackling signatures.
- Always upgrade every data-plane proxy, not just the control plane, and verify negotiated groups on fresh handshakes (Envoy `ssl.curves.*` stats, Linkerd proxy TLS metrics). Why: mixed versions silently fall back to classical X25519.
- Never assume the mesh covers the edge. Ingress/API gateways and external load balancers each decide their own TLS groups.
- Keep CA rotation automated (cert-manager, Vault, istio-csr). Why: it is the path to a future ML-DSA root.

See the PQC sections of the `istio`, `linkerd`, and `consul` skills for config and verification, and the security plugin's `pki` skill for standards detail.

## Related Skills

Read these for deep implementation expertise:

- `istio` -- Istio (sidecar and ambient mode, VirtualService, Gateway, security policies; version-specific guidance for 1.30, 1.31 and 1.32 in its `references/versions/`)
- `linkerd` -- Linkerd (linkerd2-proxy, Gateway API routes, multi-cluster, post-quantum)
- `consul` -- Consul Connect (Dataplane, intentions, ServiceRouter, mesh gateways)

## Reference Files

- `references/concepts.md` -- Service mesh fundamentals (sidecar pattern, data plane, control plane, mTLS, traffic management, observability). Read for "what is X" conceptual questions.
