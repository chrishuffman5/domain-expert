---
name: netscaler
description: "Expert coverage of Citrix NetScaler ADC across all form factors and versions: MPX/VPX/CPX/SDX/BLX platforms, AppExpert policy engine, content switching, GSLB, SSL offload, compression/caching, NetScaler Console (ADM), Kubernetes CPX Ingress, NITRO API, and licensing migration. Use for \"NetScaler\", \"Citrix ADC\", \"NetScaler ADC\", \"MPX\", \"VPX\", \"CPX\", \"SDX\", \"AppExpert\", \"GSLB NetScaler\", \"NITRO API\", \"NetScaler Ingress\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `load-balancing` skill."
license: MIT
---

# Citrix NetScaler ADC

This skill covers NetScaler ADC (formerly Citrix ADC) across all form factors.

## Current Releases (as of December 2026)

| Branch | Status | Minimum build for the 2026-12-10 security bulletin (CTX697390) |
|---|---|---|
| 14.1 | Current release; end of maintenance 2029-08-08, end of life 2030-08-08 | 14.1-73.64 (FIPS: 14.1-73.64) |
| 13.1 | Past end of maintenance (2026-09-15); end of life 2027-09-15. Plan the move to 14.1 | 13.1-64.43 (FIPS/NDcPP: 13.1-37.296) |
| 13.0 and earlier | End of life (13.0: 2024-07-15). Upgrade | none |

- **Always check the NetScaler security bulletins before naming a target build.** Several critical bulletins shipped between September and December 2026; a build that fixed one is often vulnerable to the next.
- CVE-2026-88771 (unauthenticated RCE, default configuration) and CVE-2026-88772 (DTLS, default on VPN vServers) have been exploited (CTX697096, 2026-09-27). Treat any appliance that ran an older build after that date as potentially compromised and investigate, not just patch.
- CTX697390 also covers SDX SVM and includes an SVM management-IP authentication bypass: patch SVM and keep management addresses off untrusted networks.

Bulletins: https://support.citrix.com/external/article/CTX697390 (2026-12-10), CTX697305 (2026-11-12), CTX697191 (2026-10-08), CTX697174 (2026-10-03), CTX697096 (2026-09-27). Lifecycle: https://support.citrix.com/external/article/CTX241500/netscaler-adc-firmware-release-cycle.html

Areas of expertise include:

- Form factors: MPX (hardware), VPX (virtual), CPX (container), SDX (multi-tenant), BLX (bare-metal)
- AppExpert policy engine: PI expressions, rewrite, responder, content switching, rate limiting
- Content Switching: vServer-based L7 routing, priority-based policy evaluation
- GSLB: DNS-based geographic load balancing, MEP, GSLB sites, topology records
- SSL/TLS: Hardware-accelerated SSL offload (MPX), cipher management, mTLS, OCSP stapling
- Compression and Integrated Caching: HTTP compression, in-memory content caching
- NetScaler Console (ADM): Centralized management, StyleBooks, analytics, config audit
- Kubernetes: CPX, NetScaler Ingress Controller (formerly Citrix Ingress Controller), NetScaler Kubernetes Gateway Controller, annotations and CRDs
- NITRO API: RESTful automation interface for all NetScaler configuration
- Licensing: License Activation Service (LAS); file-based licensing reached end of life on April 15, 2026

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for platform internals, form factor selection
   - **Traffic management** -- Virtual servers, pools, services, monitors, load balancing methods
   - **Policy / AppExpert** -- Rewrite, responder, content switching policies, PI expressions
   - **GSLB** -- Multi-site DNS load balancing, MEP, site configuration
   - **SSL/TLS** -- Certificate management, cipher suites, offload/bridging, mTLS
   - **Kubernetes** -- CPX deployment, Ingress Controller, Gateway Controller, annotations, CRDs
   - **Automation** -- NITRO API, StyleBooks, Terraform, Ansible
   - **Migration** -- Licensing migration, F5-to-NetScaler, version upgrades

2. **Identify form factor** -- MPX, VPX, CPX, SDX, or BLX. Configuration is mostly identical but performance characteristics and deployment models differ.

3. **Load context** -- Read `references/architecture.md` for deep platform knowledge.

4. **Analyze** -- Apply NetScaler-specific reasoning. Consider AppExpert policy evaluation order, content switching precedence, and platform-specific limitations.

5. **Recommend** -- Provide actionable guidance with NetScaler CLI commands, NITRO API calls, or policy configurations.

6. **Verify** -- Suggest validation steps (show commands, stat commands, nsconmsg traces).

## Form Factors

| Form Factor | Description | Use Case |
|---|---|---|
| **MPX** | Physical hardware with SSL ASICs | High-performance enterprise DC; hardware SSL offload |
| **VPX** | Virtual appliance (VMware, Hyper-V, KVM, XenServer) | Cloud and virtualized DCs; licensed by throughput tier |
| **CPX** | Container-based (Docker/Kubernetes) | Microservices ingress, sidecar proxy, CI/CD |
| **SDX** | Multi-tenant hardware; isolated VPX instances on single chassis | Service providers, shared infrastructure |
| **BLX** | Bare-metal software on standard Linux servers | High performance without hypervisor overhead |

## AppExpert Policy Engine

### Policy Language

- **Advanced policies** (also called default syntax; PI expressions) -- use for all configuration
- **Classic policies** -- legacy syntax, removed in 13.1 for content switching, cache redirection, compression and AppFW. Before upgrading from 12.1/13.0, convert with `nspepi` (https://github.com/citrix/ADC-scripts)
- **PI Expressions** -- Access request attributes: `HTTP.REQ.URL`, `HTTP.REQ.HEADER("X-Forwarded-For")`, `CLIENT.IP.SRC`, `HTTP.REQ.BODY(2048)`

### Policy Types

| Policy Type | Purpose | Example |
|---|---|---|
| **Rewrite** | Modify request/response headers, URL, body | Inject `X-Forwarded-Proto`, URL normalization |
| **Responder** | Generate synthetic responses | Maintenance pages, IP blocking, redirects |
| **Content Switching** | Route to different backend vServers | Path-based routing (/api, /static, /legacy) |
| **Rate Limiting** | Per-client or per-expression rate control | API rate limiting by token or IP |

### Policy Binding

Policies are bound to virtual servers at specific bind points:

```
add rewrite action ACT_ADD_XFF insert_http_header X-Forwarded-For CLIENT.IP.SRC
add rewrite policy POL_ADD_XFF true ACT_ADD_XFF
bind lb vserver VS_APP -policyName POL_ADD_XFF -priority 100 -type REQUEST
```

### Content Switching

```
# Create content switching vServer
add cs vserver CS_MAIN HTTP 10.0.0.100 80

# Create backend LB vServers
add lb vserver VS_API HTTP 0.0.0.0 0
add lb vserver VS_WEB HTTP 0.0.0.0 0

# Create CS policies
add cs policy POL_API -rule "HTTP.REQ.URL.STARTSWITH(\"/api\")"
add cs policy POL_WEB -rule "HTTP.REQ.URL.STARTSWITH(\"/web\")"

# Bind CS policies to CS vServer
bind cs vserver CS_MAIN -policyName POL_API -targetLBVserver VS_API -priority 100
bind cs vserver CS_MAIN -policyName POL_WEB -targetLBVserver VS_WEB -priority 200

# Default backend
bind cs vserver CS_MAIN -lbvserver VS_WEB
```

## GSLB (Global Server Load Balancing)

- DNS-based geographic load balancing across multiple data centers
- **GSLB Sites** -- Each DC has a NetScaler; sites exchange metrics via MEP
- **MEP (Metric Exchange Protocol)** -- Proprietary protocol for real-time metrics sharing between sites
- **GSLB Virtual Servers** -- Respond to DNS queries with "best" site IP

### GSLB Algorithms

| Algorithm | Description |
|---|---|
| Round Robin | DNS round-robin across sites |
| Least Connections | Prefer site with fewest active connections |
| RTT | Measured round-trip time via LDNS probes |
| Static Proximity | Geolocation database for client-to-site mapping |
| Static/Custom/API and others | See `-lbMethod` choices for your build |

Persistence is separate from the method: source-IP persistence on the GSLB vServer, or cookie-based site persistence (`ConnectionProxy` / `HTTPRedirect`) on HTTP/SSL GSLB services.

### GSLB Configuration

```
# Add GSLB sites
add gslb site SITE_NYC 203.0.113.10
add gslb site SITE_LON 198.51.100.10

# Add GSLB services
add gslb service SVC_NYC_APP 203.0.113.20 HTTP 80 -siteName SITE_NYC
add gslb service SVC_LON_APP 198.51.100.20 HTTP 80 -siteName SITE_LON

# Add GSLB vServer
add gslb vserver GSLB_APP HTTP
bind gslb vserver GSLB_APP -serviceName SVC_NYC_APP
bind gslb vserver GSLB_APP -serviceName SVC_LON_APP
set gslb vserver GSLB_APP -lbMethod ROUNDROBIN

# Bind domain
bind gslb vserver GSLB_APP -domainName app.example.com -TTL 30
```

## SSL Offload

- **Hardware acceleration** -- MPX appliances include dedicated SSL ASICs for TLS processing
- **TLS 1.0 through 1.3** -- Configurable per vServer; cipher suite management
- **End-to-end TLS** -- terminate on an SSL vServer and re-encrypt with SSL services
- **SSL_BRIDGE** -- a separate service type that passes TLS through without offload or L7 policy
- **mTLS** -- Client certificate validation; extract cert fields into headers
- **Session Multiplexing** -- Reuse backend SSL sessions across client requests

```
# Add SSL certificate and key
add ssl certKey CERT_APP -cert /nsconfig/ssl/app.crt -key /nsconfig/ssl/app.key

# Bind certificate to vServer
bind ssl vserver VS_APP -certkeyName CERT_APP

# Configure cipher group
add ssl cipher CIPHER_MODERN
bind ssl cipher CIPHER_MODERN -cipherName TLS1.3-AES256-GCM-SHA384
bind ssl cipher CIPHER_MODERN -cipherName TLS1.2-ECDHE-RSA-AES256-GCM-SHA384

# Set protocol versions (with default SSL profiles enabled, set these on the profile instead)
set ssl vserver VS_APP -ssl3 DISABLED -tls1 DISABLED -tls11 DISABLED -tls12 ENABLED -tls13 ENABLED
# The built-in DEFAULT group is auto-bound: remove it, or it stays offered alongside yours
unbind ssl vserver VS_APP -cipherName DEFAULT
bind ssl vserver VS_APP -cipherName CIPHER_MODERN
```

## NetScaler Console (ADM)

- **Centralized management** for multiple NetScaler instances
- **StyleBooks** -- Declarative configuration templates; deploy consistent config across fleet
- **Analytics** -- Web Insight, HDX Insight (Citrix VDI), Gateway Insight
- **Config Audit** -- Compliance checking against baseline configurations
- **Application Dashboard** -- End-to-end transaction monitoring; latency breakdown

## Kubernetes Integration

### CPX

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: netscaler-cpx
spec:
  selector:
    matchLabels:
      app: netscaler-cpx
  template:
    metadata:
      labels:
        app: netscaler-cpx
    spec:
      containers:
      - name: cpx
        image: quay.io/netscaler/netscaler-cpx:<fixed-build>   # pin a build that covers current bulletins
        env:
        - name: EULA
          value: "yes"
        ports:
        - containerPort: 80
        - containerPort: 443
```

### Controllers

- **NetScaler Ingress Controller** (image `quay.io/netscaler/netscaler-k8s-ingress-controller`, 4.4.2 in the vendor manifests) reads Ingress resources, annotations and CRDs (`Listener`, `HTTPRoute`, rewrite-responder, rate limit, auth, WAF, bot and others) and programs CPX or MPX/VPX over NITRO.
- **NetScaler Kubernetes Gateway Controller** (Helm chart 2.4.0) implements the Kubernetes Gateway API; install the Gateway API CRDs first.
- Install with the charts in https://github.com/netscaler/netscaler-helm-charts.

### Key Annotations

```yaml
metadata:
  annotations:
    ingress.citrix.com/frontend-ip: "192.0.2.10"
    ingress.citrix.com/insecure-termination: "redirect"
    ingress.citrix.com/secure-port: "443"
    ingress.citrix.com/lbvserver: '{"web-svc":{"lbmethod":"LEASTCONNECTION","persistenceType":"SOURCEIP"}}'
```

## NITRO API

### Basics

- **Base URL**: `https://<netscaler>/nitro/v1/`
- **Authentication**: HTTP Basic Auth or session-based (NITRO session token)
- **Format**: JSON

### Common Operations

```bash
# Get all LB vServers
curl -u nsroot:password "https://ns.example.com/nitro/v1/config/lbvserver"

# Create LB vServer
curl -u nsroot:password -X POST \
  "https://ns.example.com/nitro/v1/config/lbvserver" \
  -H "Content-Type: application/json" \
  -d '{"lbvserver":{"name":"VS_APP","servicetype":"HTTP","ipv46":"10.0.0.100","port":"80"}}'

# Add service
curl -u nsroot:password -X POST \
  "https://ns.example.com/nitro/v1/config/service" \
  -d '{"service":{"name":"SVC_APP1","ip":"192.168.1.10","servicetype":"HTTP","port":"8080"}}'

# Bind service to vServer
curl -u nsroot:password -X POST \
  "https://ns.example.com/nitro/v1/config/lbvserver_service_binding" \
  -d '{"lbvserver_service_binding":{"name":"VS_APP","servicename":"SVC_APP1"}}'

# Save config
curl -u nsroot:password -X POST \
  "https://ns.example.com/nitro/v1/config/nsconfig?action=save" \
  -d '{"nsconfig":{}}'
```

## Licensing

**File-based licensing reached end of life on April 15, 2026.** Licences are activated through the License Activation Service (LAS), online or offline, with Pooled or Flexed entitlements.

- LAS needs at least 14.1-51.80, 13.1-60.29, or 13.1-37.247 (FIPS). Security bulletin builds are higher, so patching satisfies this.
- With LAS Pooled or Flexed licensing on VPX, BLX and CPX, allocate bandwidth in multiples of 10 Mbps before upgrading to 14.1-73.58 or later; other values put the instance into a grace period.
- Automation: `netscaler.adc.nslaslicense` and `nslaslicense_offline` Ansible modules.
- https://docs.netscaler.com/us/en/citrix-adc/current-release/licensing/las-for-netscaler.html

## Common Pitfalls

1. **Content switching priority confusion** -- CS policies evaluate by priority number (lowest first). First match wins, with default vServer as fallback. Incorrect priority ordering causes misrouted traffic.

2. **Forgetting to save config** -- NetScaler configuration is in-memory until saved. A reboot without `save config` loses all changes since last save.

3. **SSL cipher bindings** -- A custom cipher group does not remove the auto-bound `DEFAULT` group (`DEFAULT_BACKEND` on services). Unbind it, and verify your group covers all required clients.

4. **GSLB MEP connectivity** -- MEP requires TCP 3011 between GSLB sites. Firewall rules must allow this traffic for metrics exchange and health status sharing.

5. **CPX resource limits** -- CPX containers have lower throughput than VPX/MPX. Do not use CPX for high-throughput production traffic without understanding the performance ceiling.

6. **Rewrite policy ordering** -- Multiple rewrite policies on a vServer execute in priority order. Conflicting rewrites at different priorities cause unexpected behavior.

7. **Not monitoring license expiry** -- Entitlements have expiration dates. Expired licenses can disable features or reduce throughput.

8. **Still on file-based licensing** -- End of life since April 15, 2026. Move to LAS.

## Official Vendor Sources
Cite and fetch only these domains for NetScaler; anything else needs owner vetting.
- Vendor: NetScaler (Cloud Software Group; formerly Citrix ADC)
- Domains: `docs.netscaler.com`, `www.netscaler.com`, `support.citrix.com`, `www.citrix.com`, `github.com/netscaler`, `github.com/citrix`
- Key pages: https://docs.netscaler.com/en-us/citrix-adc/current-release/ssl/hybrid-pqc.html, https://docs.netscaler.com/en-us/netscaler-adc-secure-deployment/netscaler-secure-deployment-guide.pdf, https://www.netscaler.com/blog/application-and-api-security/leading-the-quantum-ready-transition-how-netscaler-helps-prevent-a-silent-data-breach-decades-in-the-making/

## Post-Quantum Cryptography (PQC)

As of 2026-12, NetScaler ADC 14.1 (and 13.1) documents "Support for Hybrid Post-Quantum Cryptography on the front end" (hybrid ML-KEM in TLS 1.3 on client-facing vServers); back-end PQC and ML-DSA certificates are not documented. The curve identifier in NITRO automation is `X25519_MLKEM768`; the minimum build was not verifiable -- read the vendor page first.

- **Always enable TLS 1.3** on the vServer/profile and bind the hybrid PQ curve (`X25519_MLKEM768`) first with classical `X_25519`/`P_256` after it -- never PQ-only on public vServers.
- **Never assume the back-end leg is PQ.** SSL bridging to services stays classical; keep it on trusted segments or front backends with a PQ-capable proxy.
- **Prioritise Gateway/ICA vServers** -- remote-access sessions are the highest harvest-now-decrypt-later value.
- **Never bind a certkey whose linked CA chain contains an ECDSA P-256 CA key after March 15, 2027** -- Chrome intends to stop trusting such CA keys then; reissue from a CA without a P-256 key. CA keys only, not the `P_256` curve binding (Chrome root-program plan, not a NetScaler source; see the security plugin's `pki` skill) [UNVERIFIED here].
- **Verify** with `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect vip:443` (OpenSSL 3.5+).

Read `references/pqc-security.md` for the exposure inventory, configuration pattern, verification (nstrace) and interim hardening.
Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge:

- `references/architecture.md` -- MPX/VPX/CPX/SDX/BLX internals, AppExpert deep dive, GSLB architecture, Kubernetes integration, ADM. Read for "how does X work" questions.
- `references/encryption.md` -- Storage and transport encryption, PQ status summary, actions and vendor sources. Read for any encryption-at-rest, TLS/IPsec transport or key-management question.
