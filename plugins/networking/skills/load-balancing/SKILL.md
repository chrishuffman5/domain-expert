---
name: load-balancing
description: "Cross-platform comparison and architecture guidance for all load balancing and application delivery technologies: L4 vs L7 load balancing, deployment patterns, algorithm selection, health check design, session persistence, SSL offload, and platform selection. Use for \"load balancer comparison\", \"ADC selection\", \"load balancing architecture\", \"L4 vs L7\", \"health check design\", \"session persistence\", \"SSL offload\", \"application delivery\". Do NOT use for f5-bigip-, nginx-, haproxy-, netscaler-, envoy-, aws-lb-, or azure-appgw-specific configuration -- use that technology's own skill."
license: MIT
---

# Load Balancing / Application Delivery

This skill covers all load balancing and application delivery controller (ADC) technologies, providing cross-platform expertise in L4/L7 load balancing, deployment patterns, algorithm selection, health monitoring, session persistence, SSL/TLS offload, connection pooling, and platform selection. Sibling technology skills provide deep implementation details.

## When to Use This Skill vs. a Technology Skill

**Use this skill when the question is cross-platform or architectural:**
- "Which load balancer should I use for our Kubernetes cluster?"
- "How do I choose between L4 and L7 load balancing?"
- "Compare F5 BIG-IP vs NGINX vs HAProxy for our use case"
- "Design a multi-tier load balancing architecture"
- "What load balancing algorithm should I use for our application?"
- "How does SSL offload work conceptually?"
- "Plan a migration from hardware to software load balancers"

**Route to a technology skill when the question is platform-specific:**
- "Configure an iRule for header-based routing" --> the `f5-bigip` skill
- "NGINX upstream connection timeout tuning" --> the `nginx` skill
- "HAProxy stick table rate limiting" --> the `haproxy` skill
- "BIG-IP 17.5 GTM topology records" --> the `f5-bigip` skill's `references/versions/17.5.md`
- "Caddyfile reverse_proxy health checks" --> the `caddy` skill

**Current releases (as of December 2026):** F5 BIG-IP 21.1 (BIG-IP Next is discontinued); NGINX Open Source 1.30.9 stable / 1.31.11 mainline and NGINX Plus PLS.37; HAProxy 3.5.2 newest, 3.4 newest LTS; NetScaler 14.1 (13.1 is past end of maintenance); Envoy 1.40.2 and Envoy Gateway 1.10.1; Caddy 2.11.9. AWS ELB and Azure Application Gateway V2 are managed services (Application Gateway V1 is retired). Confirm patch levels and security builds in the technology skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Platform selection** -- Load `references/concepts.md` for fundamentals, then compare platforms below
   - **Architecture / Design** -- Apply load balancing design principles, deployment patterns
   - **Migration** -- Identify source and target platforms, map feature gaps
   - **Troubleshooting** -- Identify the platform, consult the technology skill
   - **Algorithm / Persistence** -- Apply cross-platform best practices below

2. **Gather context** -- Traffic type (HTTP/HTTPS, TCP, UDP, gRPC), scale (connections/sec, bandwidth), deployment environment (bare metal, VM, cloud, Kubernetes), persistence requirements, security needs, budget, team expertise

3. **Analyze** -- Apply load balancing-specific reasoning. Consider traffic patterns, application architecture, failure modes, and operational maturity.

4. **Recommend** -- Provide guidance with trade-offs across platforms

5. **Qualify** -- State assumptions about traffic volume, application type, and environment

## L4 vs L7 Load Balancing

### Layer 4 (Transport)

L4 load balancers operate on TCP/UDP connections without inspecting application-layer content:

**How it works**: Distributes connections based on source/destination IP and port. Does not parse HTTP headers, cookies, or payload.

**Strengths:**
- Very high performance (millions of connections/second)
- Protocol-agnostic (HTTP, databases, SMTP, custom TCP/UDP)
- Lower latency (no payload inspection overhead)
- Simpler configuration

**Limitations:**
- No content-based routing (cannot route by URL, header, cookie)
- No HTTP-aware health checks (only TCP connect or ICMP)
- No SSL offload (passes encrypted traffic through)
- Limited persistence options (source IP only)

**Use when:** Database load balancing, TCP services, UDP services, extreme performance requirements, simple failover scenarios.

### Layer 7 (Application)

L7 load balancers parse application-layer protocols (HTTP, gRPC, etc.) and make routing decisions based on content:

**How it works**: Full-proxy or reverse-proxy model. Terminates client connection, inspects request, makes routing decision, initiates new connection to backend.

**Strengths:**
- Content-based routing (URL path, host header, cookie, HTTP method)
- Advanced health checks (HTTP response code, body content)
- SSL/TLS termination and offload
- Connection multiplexing (many client connections to fewer backend connections)
- Header manipulation, compression, caching
- Cookie-based session persistence
- WAF and security integration

**Limitations:**
- Higher CPU usage (application-layer parsing)
- Higher latency (full-proxy processing)
- Protocol-specific (must understand the application protocol)

**Use when:** Web applications, API gateways, microservices, content-based routing, SSL offload needed, WAF integration needed.

### Deployment Patterns

| Pattern | Description | Use Case |
|---|---|---|
| **Single-tier L7** | One load balancer layer handling everything | Small-medium web applications |
| **Two-tier (L4 + L7)** | L4 distributes across L7 farm | Scale L7 capacity with L4 front-end |
| **Active-Passive HA** | Standby LB takes over on failure | Most production deployments |
| **Active-Active HA** | Both LBs handle traffic simultaneously | High-traffic environments |
| **DSR (Direct Server Return)** | Response bypasses LB; only request goes through LB | Ultra-high-throughput scenarios (streaming, CDN) |
| **Cloud LB + Self-managed** | Cloud provider LB (ALB/NLB) in front of NGINX/HAProxy | Kubernetes, cloud-native apps |
| **Global (GSLB)** | DNS-based distribution across data centers | Multi-region, disaster recovery |

## Load Balancing Algorithms

### Static Algorithms

| Algorithm | How It Works | Best For |
|---|---|---|
| **Round Robin** | Sequential distribution across servers | Homogeneous servers, stateless apps |
| **Weighted Round Robin** | Round robin with proportional weights | Heterogeneous servers (different capacities) |
| **IP Hash** | Hash of client IP determines server | Simple session affinity without cookies |
| **URI Hash** | Hash of request URI determines server | Cache-heavy applications (consistent caching) |

### Dynamic Algorithms

| Algorithm | How It Works | Best For |
|---|---|---|
| **Least Connections** | Send to server with fewest active connections | Long-lived connections, variable request duration |
| **Weighted Least Connections** | Least connections adjusted by server weight | Mixed server capacities with variable load |
| **Fastest** | Send to server with lowest response time | Latency-sensitive applications |
| **Random with Two Choices** | Pick two random servers, choose the less loaded one | Large server pools (Power of Two Choices) |

### Algorithm Selection Guide

```
Is the application stateless?
  Yes -> Are servers homogeneous?
    Yes -> Round Robin (simplest)
    No  -> Weighted Round Robin
  No  -> Do you need cookie-based persistence?
    Yes -> Use persistence (not algorithm) for affinity
    No  -> IP Hash (simple) or Least Connections + Source persistence

Are request durations variable?
  Yes -> Least Connections (adapts to slow requests)
  No  -> Round Robin (even distribution)

Is caching important?
  Yes -> URI Hash or Consistent Hash (maximize cache hits)
  No  -> Least Connections or Round Robin
```

## Health Check Design

### Health Check Hierarchy

Use the most specific health check your application supports:

```
Level 1: ICMP Ping       -- Server reachable? (minimal value for LB)
Level 2: TCP Connect      -- Port open? (service running)
Level 3: HTTP GET         -- Web server responding? (application layer)
Level 4: Content Check    -- Response body valid? (application logic)
Level 5: Custom Script    -- Business logic validation (full app check)
```

**Best practice**: Use Level 3 or 4 for HTTP services. TCP-only checks miss application-level failures (e.g., app returns 503 but TCP port is open).

### Health Check Parameters

| Parameter | Recommended | Why |
|---|---|---|
| Interval | 5-10 seconds | Balance between detection speed and backend load |
| Timeout | 3-5 seconds | Must be less than interval |
| Rise threshold | 2-3 successes | Prevent flapping (server bouncing up) |
| Fall threshold | 2-3 failures | Prevent premature removal for transient errors |
| URI | `/health` or `/healthz` | Dedicated health endpoint, not application homepage |

### Health Check Anti-Patterns

1. **Homepage as health check** -- Homepage may be slow, cached, or dynamically generated. Use a lightweight dedicated endpoint.
2. **No health check** -- Running without health checks means dead servers receive traffic until manually removed.
3. **Too aggressive intervals** -- 1-second health checks on 50 servers = 50 requests/second of overhead.
4. **TCP-only for HTTP services** -- TCP SYN succeeds even when the application is returning 500 errors.

## Session Persistence

### Persistence Methods

| Method | Mechanism | Pros | Cons |
|---|---|---|---|
| **Source IP** | Client IP maps to server | Simple, works for L4 | Fails behind NAT/proxy (many clients share IP) |
| **Cookie Insert** | LB inserts/reads HTTP cookie | Accurate, per-user | HTTP-only, cookie size overhead |
| **Cookie Learn** | LB learns from existing app cookie | No modification to app | Requires application to set cookie |
| **SSL Session ID** | TLS session identifier | Works pre-decryption | Short-lived (session cache timeout) |
| **URL/Header Hash** | Hash of URL parameter or header | Application-specific affinity | Requires consistent parameter |
| **Custom (iRule/Lua)** | Programmatic persistence key | Maximum flexibility | Complexity, maintenance burden |

### When to Avoid Persistence

- **Stateless applications**: If the application stores no server-side state (JWT-based auth, shared session store like Redis), persistence is unnecessary and reduces distribution efficiency.
- **Microservices**: Each request should be independent. Design for statelessness.
- **Auto-scaling environments**: Persistent sessions prevent effective scale-in (draining takes too long).

## SSL/TLS Offload

### Offload Architecture

```
Client ---[HTTPS/TLS]--> Load Balancer ---[HTTP]--> Backend Server
                              |
                    (SSL termination,
                     cert management,
                     cipher enforcement)
```

**Benefits**:
- Centralizes certificate management (one place to renew/rotate certs)
- Offloads CPU-intensive TLS handshake from backend servers
- Enables L7 inspection (content routing, WAF, compression)
- Enforces cipher policy consistently

### SSL Best Practices (All Platforms)

- **Minimum TLS 1.2** (TLS 1.3 preferred for performance and security)
- **Disable weak ciphers** (RC4, 3DES, MD5, NULL)
- **Enable OCSP stapling** (reduces client-side certificate validation latency)
- **HSTS header** (`Strict-Transport-Security: max-age=31536000`)
- **HTTP to HTTPS redirect** at the load balancer
- **Re-encryption to backend** when required by compliance (TLS between LB and backend)
- **Hybrid post-quantum key exchange** (`X25519MLKEM768`) on TLS 1.3 listeners where the platform supports it -- see Post-Quantum Cryptography (PQC) below

## Platform Comparison

### F5 BIG-IP

**Type**: Full-proxy ADC (hardware and virtual)

**Strengths:**
- Broad feature set: LTM, BIG-IP DNS (GTM), Advanced WAF (ASM), APM, AFM in one platform
- TMM (Traffic Management Microkernel) provides custom high-performance data plane
- iRules give unlimited programmatic traffic control
- Enterprise HA with traffic groups and config sync
- BIG-IP DNS provides DNS-based GSLB across data centers
- iControl REST API for full automation
- BIG-IQ for centralized fleet management

**Considerations:**
- Significant cost (hardware, licensing, support contracts)
- Complex licensing model (per-module, per-throughput)
- Operational complexity (many features = steep learning curve)
- Hardware appliances have long procurement cycles

**Best for:** Enterprise data centers requiring full ADC feature set, WAF, GSLB, VPN, and deep traffic manipulation. Organizations with existing F5 expertise.

### NGINX

**Type**: Software reverse proxy / load balancer (OSS and commercial Plus)

**Strengths:**
- Extremely efficient event-driven architecture (handles massive concurrency)
- NGINX Plus adds active health checks, live API, JWT auth (`sticky` session persistence is in open source since 1.29.6)
- F5 NGINX Ingress Controller and NGINX Gateway Fabric (Gateway API) for Kubernetes; the separate community ingress-nginx project is retired (maintenance ended March 2026)
- Configuration-as-code model fits DevOps/GitOps workflows
- Low resource footprint (runs on minimal VMs/containers)
- Excellent for HTTP/HTTPS reverse proxying and caching

**Considerations:**
- OSS version lacks active health checks
- No built-in GSLB (requires separate DNS solution)
- No built-in WAF in OSS (F5 WAF for NGINX, formerly NGINX App Protect, is a commercial add-on for NGINX Plus)
- Limited L4 features compared to dedicated L4 load balancers
- Configuration reload required for upstream changes (no runtime API in OSS)

**Best for:** Cloud-native and Kubernetes environments, API gateways, web application reverse proxying, DevOps teams preferring configuration-as-code.

### HAProxy

**Type**: Software TCP/HTTP load balancer (OSS and commercial Enterprise)

**Strengths:**
- High connection and request throughput
- Powerful ACL system for complex routing decisions
- Stick tables for stateful rate limiting and abuse detection
- Runtime API for live configuration changes without reload
- Zero-downtime reloads (listener socket passing)
- Transparent, well-documented configuration model
- Strong community and extensive documentation

**Considerations:**
- Built-in cache is for small objects, not a full disk-backed HTTP cache like NGINX's
- No built-in WAF (requires HAProxy Enterprise or external WAF)
- No GSLB in the community edition (use an external DNS solution)
- Kubernetes support comes through HAProxy Technologies' Ingress Controller

**Best for:** High-performance TCP/HTTP load balancing, rate limiting, environments requiring runtime configurability, teams that value operational transparency.

### Decision Matrix

| Factor | F5 BIG-IP | NGINX | HAProxy | NetScaler | Envoy | AWS ALB/NLB | Azure App GW |
|---|---|---|---|---|---|---|---|
| Performance (L7) | High (TMM) | Very High | Very High | High (SSL ASICs on MPX) | Very High | Managed | Managed |
| Feature breadth | Deepest | Moderate (Plus) | Moderate | Deep (ADC) | Extensible (filters) | AWS-integrated | Azure-integrated |
| Kubernetes native | BIG-IP CIS | NGINX Ingress, Gateway Fabric | HAProxy Ingress Controller | Ingress and Gateway Controllers | Envoy Gateway | AWS Load Balancer Controller | AGIC, App Gateway for Containers |
| GSLB | Built-in (GTM) | No | No | Built-in (MEP) | No | Route 53 | Traffic Manager |
| WAF | Advanced WAF (ASM) | F5 WAF for NGINX (Plus) | Enterprise only | AppFW | External (ext_authz, Wasm) | AWS WAF | WAF v2 (built-in) |
| Cost | High | Medium (OSS free) | Low (OSS free) | High (license) | Free (OSS) | Consumption | Consumption |
| Service mesh | No | No | No | CPX service mesh lite | Core data plane | No | No |
| Configuration model | Object (TMSH) | Declarative | Declarative | Object (CLI/API) | xDS / YAML | Console/IaC | Console/IaC |

## Kubernetes Load Balancing

### Kubernetes Ingress Options

| Solution | Backing Technology | Best For |
|---|---|---|
| NGINX Ingress Controller | NGINX / NGINX Plus | General-purpose L7 ingress, CRD-based routing |
| NGINX Gateway Fabric | NGINX / NGINX Plus | Gateway API |
| Envoy Gateway | Envoy | Gateway API |
| NetScaler Ingress / Gateway Controller | NetScaler | Environments with existing NetScaler |
| HAProxy Ingress | HAProxy | High-performance TCP/HTTP ingress |
| F5 BIG-IP CIS | F5 BIG-IP | Enterprise environments with existing F5 |
| Cloud LB (ALB/NLB) | Cloud provider | Simple cloud-native deployments |
| Istio / Envoy | Envoy proxy | Service mesh with advanced traffic management |

The community ingress-nginx controller is retired (maintenance ended March 2026); migrate off it. Prefer the Gateway API for new designs.

### Ingress vs Service Mesh

- **Ingress**: North-south traffic (external to cluster). Use for public-facing services.
- **Service Mesh**: East-west traffic (service-to-service within cluster). Use for microservice communication, mTLS, observability.
- **Both**: Many production environments use both -- ingress for external traffic, service mesh for internal.

## Migration Guidance

### Hardware to Software LB Migration

1. **Inventory current features** -- Document all virtual servers, pools, health checks, persistence, iRules/ACLs, SSL profiles
2. **Map features to target** -- Not all F5 features have direct equivalents in NGINX/HAProxy
3. **Performance baseline** -- Measure current throughput, connections/second, latency
4. **Parallel deployment** -- Run both platforms simultaneously; shift traffic gradually
5. **Validate health checks** -- Ensure equivalent health check coverage on new platform
6. **Test failover** -- Verify HA behavior on new platform matches requirements
7. **Decommission** -- Remove old platform only after 30+ days of stable operation

### Feature Gap Mapping

| F5 Feature | NGINX Equivalent | HAProxy Equivalent |
|---|---|---|
| iRules | lua-nginx-module / njs | ACLs + http-request rules |
| GTM (GSLB) | External DNS (no built-in) | External DNS (no built-in) |
| Advanced WAF (ASM) | F5 WAF for NGINX (Plus) | Enterprise WAF |
| APM (Auth) | auth_jwt (Plus) / auth_request | External auth (haproxy-lua) |
| Persistence (cookie) | sticky (OSS 1.29.6+) | cookie insert/prefix |
| One-Connect | keepalive (upstream) | http-reuse |

## Technology Routing

| Request Pattern | Route To |
|---|---|
| F5, BIG-IP, LTM, GTM, iRules, ASM, APM, AFM, TMOS, TMM | the `f5-bigip` skill (versions: `references/versions/17.5.md`, `21.1.md`) |
| NGINX, nginx.conf, upstream, proxy_pass, Ingress Controller, NGINX Plus | the `nginx` skill (versions: `references/versions/1.30.md`, `1.31.md`, `pls-37.md`, `plus-r36.md`, `plus-r35.md`) |
| HAProxy, haproxy.cfg, frontend, backend, stick table, ACL | the `haproxy` skill (versions: `references/versions/2.6.md`, `2.8.md`, `3.0.md`, `3.2.md`, `3.3.md`, `3.4.md`, `3.5.md`) |
| NetScaler, Citrix ADC, MPX, VPX, CPX, SDX, AppExpert, GSLB, NITRO | the `netscaler` skill |
| Envoy, Envoy Proxy, xDS, Envoy Gateway, WASM, service mesh proxy | the `envoy` skill |
| Caddy, Caddyfile, automatic HTTPS, reverse_proxy (versions: `references/versions/2.11.md`) | the `caddy` skill |
| AWS ALB, NLB, GWLB, ELB, target group, AWS load balancer | the `aws-lb` skill |
| Azure Application Gateway, App Gateway, Azure WAF, WAF v2, V1 EOL | the `azure-appgw` skill |

## Official Vendor Sources
This is a cross-vendor routing skill: it has no single vendor. Cite each product only from the `## Official Vendor Sources` block of its own technology skill, plus approved standards hosts (`csrc.nist.gov`, `nvlpubs.nist.gov`, `www.nist.gov`, `rfc-editor.org`, `datatracker.ietf.org`, `media.defense.gov`, `www.cisa.gov`, the OWASP family). Anything else needs owner vetting.

## Post-Quantum Cryptography (PQC)

Load balancers are the main place to deploy hybrid ML-KEM key exchange, because they terminate most client TLS. As of 2026-12, hybrid `X25519MLKEM768` (TLS 1.3 only) is available on NGINX/HAProxy/Envoy (via OpenSSL 3.5+, AWS-LC or BoringSSL), F5 BIG-IP 17.5.1+, NetScaler 14.1/13.1 (front end only), Caddy, and AWS ALB/NLB `*-PQ-*` policies; Azure Application Gateway documents no PQC support. Do not plan on PQC certificates (ML-DSA) on any of them. Envoy 1.40 caps upstream (client) TLS at 1.2 by default, so its backend leg needs TLS 1.3 set explicitly for PQ.

- **Always treat both legs separately.** Client-side and LB-to-backend TLS are independent handshakes; a PQ front end with a classical backend leg still leaves harvest-now-decrypt-later exposure.
- **Always keep classical fallback groups** (`X25519`, `P-256`) after the PQ hybrid for internet-facing listeners; PQ-only (or CNSA 2.0 `SecP384r1MLKEM1024`-only) configs break older clients.
- **Never assume defaults are PQ** -- check the TLS library version, the security policy name, or the configured group list, then prove it with `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.
- **Never let a certificate on any TLS terminator chain to an ECDSA P-256 CA key after March 15, 2027** -- Chrome intends to stop trusting such CA keys then (full-page interstitial); inventory every listener's chain now. This concerns CA keys, not the `P-256` key-exchange group (Google: https://blog.google/security/keeping-https-connections-safe-in-chrome/, fetched 2026-12-05).
- **Prioritise key exchange over signatures**: certificates can follow the CA/browser roadmap; recorded traffic cannot be re-protected later.

Per-platform status, directives and verification live in each technology skill's PQC section: see the `nginx`, `haproxy`, `envoy`, `f5-bigip`, `netscaler`, `caddy`, `aws-lb` and `azure-appgw` skills.

## Reference Files

- `references/concepts.md` -- Load balancing fundamentals: algorithms, health checks, session persistence, SSL offload, connection pooling, L4 vs L7. Read for "how does X work" or cross-platform conceptual questions.
