---
name: coredns
description: "Expert coverage of CoreDNS cloud-native DNS server: Corefile plugin-chain configuration, Kubernetes DNS (cluster.local, services, pods, headless, ExternalName), NodeLocal DNSCache, custom Go plugins, forward/cache/rewrite/prometheus plugins, ConfigMap management, and DNS performance in large clusters. Use for \"CoreDNS\", \"Corefile\", \"Kubernetes DNS\", \"kube-dns\", \"NodeLocal DNSCache\", \"CoreDNS plugin\", \"cluster.local\", \"CoreDNS ConfigMap\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill."
license: MIT
---

# CoreDNS

This skill covers CoreDNS, the cloud-native DNS server written in Go that serves as the default DNS service for Kubernetes (since 1.13). Areas of expertise include:

- Plugin-chain architecture with Corefile configuration
- Kubernetes DNS specification: service/pod resolution, headless services, ExternalName, SRV records
- NodeLocal DNSCache for high-performance per-node caching in large clusters
- Core plugins: kubernetes, forward, cache, loop, loadbalance, rewrite, prometheus, errors, health, ready
- ConfigMap-based hot-reload for Kubernetes deployments
- Custom Go plugin development (plugin.Handler interface)
- Conditional forwarding for hybrid DNS (Kubernetes + corporate DNS)
- DNS performance optimization in microservices architectures

## Versions (as of December 2026)

The latest release is **CoreDNS 1.15.0** (2026-10-20, built with Go 1.27.3). Kubernetes ships its own pinned version in the cluster add-on, so check the running image before citing a feature. The `kubernetes/kubernetes` add-on manifest (`https://raw.githubusercontent.com/kubernetes/kubernetes/v1.37.0/cluster/addons/dns/coredns/coredns.yaml.base`) pins:

| Kubernetes (.0 release) | CoreDNS |
|---|---|
| 1.34 | 1.12.1 |
| 1.35 | 1.13.1 |
| 1.36 | 1.14.2 |
| 1.37 | 1.14.6 |

## How to Approach Tasks

1. **Classify** the request:
   - **Kubernetes DNS** -- Service discovery, pod resolution, ConfigMap configuration
   - **Plugin configuration** -- Corefile syntax, plugin chaining, conditional forwarding
   - **Performance** -- NodeLocal DNSCache, cache tuning, conntrack issues
   - **Custom development** -- Go plugin development, build system, plugin.cfg
   - **Architecture** -- Load `references/architecture.md` for plugin chain, Kubernetes integration, NodeLocal DNSCache

2. **Identify deployment** -- Kubernetes CoreDNS (most common), standalone CoreDNS, or NodeLocal DNSCache DaemonSet.

3. **Identify cluster scale** -- Small (< 100 pods) vs large (1000+ pods). Scale determines whether NodeLocal DNSCache is needed and cache sizing.

4. **Recommend** -- Provide Corefile configuration blocks. For Kubernetes, show ConfigMap edits with `kubectl edit configmap coredns -n kube-system`.

## Core Architecture

### Plugin Chain

CoreDNS processes queries through an ordered chain of plugins:
- Each `server block` in the Corefile binds to an address:port and chains plugins
- Plugins execute in the order specified in `plugin.cfg` (compile-time), not Corefile order
- First plugin to handle a query responds; remaining plugins are skipped
- Plugin writes a response OR calls `plugin.NextOrFailure()` to pass to next plugin

### Corefile Structure

```
.:53 {
    errors
    health {
       lameduck 5s
    }
    ready
    kubernetes cluster.local in-addr.arpa ip6.arpa {
       pods insecure
       fallthrough in-addr.arpa ip6.arpa
       ttl 30
    }
    prometheus :9153
    forward . /etc/resolv.conf {
       max_concurrent 1000
    }
    cache 30
    loop
    reload
    loadbalance
}
```

Multiple server blocks for different zones:
```
cluster.local:53 {
    kubernetes cluster.local
    cache 30
}

corp.internal:53 {
    forward . 10.0.0.53
    cache 60
}

.:53 {
    forward . 8.8.8.8 1.1.1.1
    cache 30
}
```

## Kubernetes DNS

### Record Types

| Query Pattern | Record Type | Resolution |
|---|---|---|
| `<svc>.<ns>.svc.cluster.local` | A/AAAA | ClusterIP |
| `<pod-ip-dashes>.<ns>.pod.cluster.local` | A | Pod IP |
| `_<port>._<proto>.<svc>.<ns>.svc.cluster.local` | SRV | Named port endpoints |
| Headless service | A | All pod IPs (multiple records) |
| ExternalName service | CNAME | External FQDN |

### Kubernetes Plugin Configuration

```
kubernetes cluster.local in-addr.arpa ip6.arpa {
    pods insecure                          # pod record mode: disabled (default)|insecure|verified
    fallthrough in-addr.arpa ip6.arpa      # pass unresolved reverse to next plugin
    ttl 30                                 # TTL for DNS records (default 5s, max 3600)
    endpoint_pod_names                     # use pod names in A record responses
    namespaces <ns1> <ns2>                 # restrict to specific namespaces
}
```

Pod modes:
- `disabled`: no pod records, always NXDOMAIN (default)
- `insecure`: return the IP embedded in the name without checking the API (kube-dns compatibility; can be abused with wildcard TLS certificates)
- `verified`: return the record only if a pod with that IP exists in the namespace (watches all pods: more memory and API load)

### ConfigMap Hot-Reload

The `reload` plugin watches for ConfigMap changes and hot-reloads without pod restart:

```bash
kubectl edit configmap coredns -n kube-system
```

CoreDNS checks for a changed Corefile every 30s (plus or minus 15s jitter by default), after the kubelet has synced the mounted ConfigMap. An invalid new Corefile is rejected and the old one keeps serving.

### Conditional Forwarding (Hybrid DNS)

Add stub domains for corporate/internal DNS resolution:

```
corp.internal:53 {
    errors
    cache 30
    forward . 10.0.0.53 10.0.0.54
}

consul.local:53 {
    errors
    cache 15
    forward . 10.0.0.53:8600
}
```

## NodeLocal DNSCache

Improves DNS performance in large Kubernetes clusters:

```
Pod ──► NodeLocal DNSCache (169.254.20.10) ──► kube-dns ClusterIP ──► CoreDNS
        (per-node DaemonSet)                    (on cache miss)
```

- Runs CoreDNS as DaemonSet on every node
- Each node has local cache at link-local IP `169.254.20.10`
- **Eliminates iptables DNAT and conntrack for DNS** -- critical at scale
- Conntrack table exhaustion is a common DNS failure mode in large clusters
- Cache misses for cluster names are forwarded to CoreDNS over TCP
- Reduces DNS latency for DNS-heavy workloads

### Deployment

The sample manifest (`cluster/addons/dns/nodelocaldns/nodelocaldns.yaml` in `kubernetes/kubernetes`) contains `__PILLAR__` placeholders. Never apply it unmodified. Download it, substitute, then create it (kube-proxy iptables mode shown):

```bash
kubedns=$(kubectl get svc kube-dns -n kube-system -o jsonpath={.spec.clusterIP})
sed -i "s/__PILLAR__LOCAL__DNS__/169.254.20.10/g; s/__PILLAR__DNS__DOMAIN__/cluster.local/g; s/__PILLAR__DNS__SERVER__/$kubedns/g" nodelocaldns.yaml
kubectl create -f nodelocaldns.yaml
```

- **iptables mode**: node-local-dns listens on both the kube-dns ClusterIP and the local address; no kubelet change is needed.
- **IPVS mode**: it listens only on the local address, so set kubelet `--cluster-dns=169.254.20.10`; the `sed` expression also differs (see the Kubernetes NodeLocal DNSCache task page).

## Core Plugins

| Plugin | Purpose | Key Config |
|---|---|---|
| `kubernetes` | Kubernetes service/pod resolution | Zone, pod mode, fallthrough |
| `forward` | Upstream forwarding | Servers, max_concurrent, policy |
| `cache` | Response caching | TTL, max size, denial caching |
| `loop` | Loop detection (prevent forwarding loops) | Auto-detection |
| `loadbalance` | Round-robin A/AAAA records | Automatic |
| `health` | Health probe endpoint (:8080/health) | lameduck duration |
| `ready` | Readiness probe endpoint (:8181/ready) | Per-plugin readiness |
| `prometheus` | Metrics endpoint (:9153/metrics) | Automatic |
| `errors` | Error logging | Consolidation period |
| `log` | Query logging | Response class filter |
| `rewrite` | Name/type/class rewriting | Pattern, answer rewriting |
| `hosts` | Zone from hosts file format | Inline entries, fallthrough |
| `dnssec` | Inline DNSSEC signing | Key file, zones |
| `transfer` | AXFR zone transfer | To/from configuration |
| `etcd` | SkyDNS service discovery from etcd (not general zone data) | etcd endpoints |
| `grpc` | gRPC DNS backend | Server address |

### Forward Plugin Options

```
forward . 8.8.8.8 1.1.1.1 {
    max_concurrent 1000                    # total concurrent queries; excess gets REFUSED
    policy round_robin                     # random (default) | round_robin | sequential
    health_check 5s                        # health check interval (default 0.5s)
    force_tcp                              # use TCP for plain-DNS upstreams
    expire 10s                             # cached connection expiry (default 10s)
}
```

Upstreams may be plain DNS, `tls://` (DoT), `https://` (DoH, 1.14.5+) or `quic://` (DoQ, 1.15.0+). Set `tls_servername` (or `tls://9.9.9.9%dns.quad9.net`) for encrypted upstreams addressed by IP.

### Rewrite Plugin

```
rewrite name exact old.example.com new.example.com
rewrite name suffix .old.example.com .new.example.com answer auto
rewrite type AAAA A                        # rewrite query type
```

## Recent Releases

- **1.15.0**: DoQ upstreams in `forward`; opt-in JSON query logging; authenticated RFC 2136 dynamic updates (`dynupdate`, experimental); new `siit` plugin; expr-lang support in `template`; PROXY protocol v2 metadata; `cache` no longer sets AA on cached answers.
- **1.14.x**: `proxyproto` plugin (1.14.2); DoH upstreams (1.14.5); ACME-managed TLS in `tls`, topology-aware (`zonal`) headless names, connection limits for DoQ and DoH3 (1.14.7).
- **1.13.2**: basic DoH3 support.

## Custom Go Plugins

Extend CoreDNS by implementing `plugin.Handler`:

```go
package myplugin

import (
    "github.com/coredns/coredns/plugin"
    "github.com/miekg/dns"
)

type MyPlugin struct {
    Next plugin.Handler
}

func (m MyPlugin) ServeDNS(ctx context.Context, w dns.ResponseWriter, r *dns.Msg) (int, error) {
    // Custom logic here
    return plugin.NextOrFailure(m.Name(), m.Next, ctx, w, r)
}

func (m MyPlugin) Name() string { return "myplugin" }
```

Build with custom `plugin.cfg`:
```
# Add custom plugin to plugin chain
myplugin:github.com/myorg/coredns-myplugin
```

Compile: `go generate && go build`

## Common Pitfalls

1. **Forwarding loop halts CoreDNS** -- The `loop` plugin detects forwarding loops by sending a random HINFO query and halts the process when it sees it come back repeatedly. This happens when CoreDNS forwards to itself (e.g., /etc/resolv.conf pointing to localhost). Fix: ensure `forward . <upstream>` does not point back to CoreDNS.
2. **Conntrack exhaustion without NodeLocal DNSCache** -- In large clusters, DNS queries through kube-proxy iptables consume conntrack entries. At scale, conntrack table exhaustion causes DNS failures. Deploy NodeLocal DNSCache.
3. **ConfigMap edit syntax errors** -- A broken Corefile is ignored on reload but makes the next pod restart crash-loop. Use `kubectl logs -n kube-system -l k8s-app=kube-dns` to check for errors.
4. **Stub domain ordering** -- More specific zones must have separate server blocks. Zone matching is longest-suffix-first, but plugin chain order within a block matters.
5. **Cache TTL too high for dynamic environments** -- `cache` with no TTL caps at 3600s (1800s for denial); `cache 30`, as in Kubernetes Corefiles, is fine for stable services. For rapidly changing endpoints (canary, blue-green), reduce or disable cache for specific zones.
6. **Missing `fallthrough` on kubernetes plugin** -- Without `fallthrough`, reverse DNS queries for non-Kubernetes IPs return NXDOMAIN instead of forwarding to upstream. Add `fallthrough in-addr.arpa ip6.arpa`.

## Official Vendor Sources
Cite and fetch only these domains for CoreDNS; anything else needs owner vetting.
- Vendor: CoreDNS project (CNCF); Go project for the embedded `crypto/tls`; Kubernetes project for the NodeLocal DNSCache addon
- Domains: `coredns.io`, `github.com/coredns`, `go.dev`, `raw.githubusercontent.com/kubernetes`
- Key pages: https://coredns.io/plugins/tls/, https://github.com/coredns/coredns, https://go.dev/doc/godebug

## Post-Quantum Cryptography (PQC)

As of December 2026, CoreDNS has no PQC option or statement; its DoT/DoH/DoQ listeners and `forward . tls://` upstreams use Go `crypto/tls` defaults (CurvePreferences left nil), so hybrid `X25519MLKEM768` is negotiated when the binary is built with Go 1.24+ and a go.mod `go` line >= 1.24 (1.15.0 meets both: Go 1.27.3, `go 1.26.0`). DNSSEC signing is classical only.

- **Always check the binary, not the Corefile**: `go version -m /coredns` must show go1.24+ and no `tlsmlkem=0` default; otherwise rebuild or set `GODEBUG=tlsmlkem=1`.
- **Always encrypt legs that leave the cluster** (`forward . tls://...` with `tls_servername`) and choose PQ-capable upstreams; this is the harvest-now-decrypt-later exposure.
- **Never plan PQC DNSSEC in the `dnssec` plugin yet** -- it has no ML-DSA-44 (algorithm 18) support; keep ECDSA P-256/ED25519 keys.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources, and `references/pqc-security.md` for the exposure inventory, Go inheritance details, verification and interim hardening.

## Reference Files

- `references/architecture.md` -- Plugin architecture, Corefile, Kubernetes DNS, NodeLocal DNSCache
- `references/encryption.md` -- Secrets/keys at rest, tls plugin (TLS 1.2 minimum, client_auth), encrypted upstreams, PQ status, actions, sources
- `references/pqc-security.md` -- PQC: Go crypto/tls inheritance, GODEBUG tlsmlkem, DoT/DoH verification, DNSSEC status
