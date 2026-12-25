---
name: aws-lb
description: "Expert coverage of AWS Elastic Load Balancing (Application Load Balancer/ALB, Network Load Balancer/NLB, and Gateway Load Balancer/GWLB): L7/L4/L3 load balancing, target groups, routing rules, health checks, WAF integration, PrivateLink, GENEVE encapsulation, and IaC deployment. Use for \"ALB\", \"NLB\", \"GWLB\", \"AWS load balancer\", \"Application Load Balancer\", \"Network Load Balancer\", \"Gateway Load Balancer\", \"ELB\", \"target group\", \"AWS WAF ALB\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `load-balancing` skill."
license: MIT
---

# AWS Elastic Load Balancing

This skill covers AWS Elastic Load Balancing across all three load balancer types. The older Classic Load Balancer (`aws elb` API) is outside its scope; use ALB, NLB or GWLB for new designs.

**Current state (as of December 2026).** ELB is a managed service with no version to select; the API is `elbv2`. Tooling: AWS Load Balancer Controller for Kubernetes is at v3.8.0, Terraform AWS provider at 6.75.0. Recent changes:

| When | Change |
|---|---|
| Oct-Nov 2025 | ALB host/URL rewrite transforms, JWT validation, Target Optimizer; NLB QUIC/TCP_QUIC and weighted target groups; `*-PQ-2025-09` TLS policies |
| Jul 2026 | NLB listener rules (route by source IP address type) |
| Sep 2026 | Zonal shift for more NLB target group configurations |
| Nov 2026 | NLB mutual TLS on TLS listeners; CNSA 2.0 security policies on ALB |
| Dec 2026 | NLB service-managed Elastic IPs are visible in your account |

Areas of expertise include:

- ALB (Application Load Balancer): L7 HTTP/HTTPS/gRPC routing, path/host/header-based rules, weighted target groups, Lambda targets, WAF integration, Cognito auth, URL rewrite, JWT validation
- NLB (Network Load Balancer): L4 TCP/UDP/TLS, static IPs, PrivateLink, ultra-low latency, TLS passthrough, mTLS, security groups, listener rules, weighted target groups, QUIC pass-through
- GWLB (Gateway Load Balancer): L3 transparent appliance insertion, GENEVE encapsulation, symmetric hashing, security appliance fleet scaling
- Target groups: Instance, IP, Lambda, ALB-type targets, health check configuration
- Health checks: HTTP, HTTPS, TCP (plus gRPC on ALB) checks with configurable thresholds
- Integration: AWS WAF, ACM certificates, CloudWatch, Access Logs, Route 53
- IaC: CloudFormation, Terraform (aws_lb, aws_lb_target_group, aws_lb_listener), CDK

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for ALB/NLB/GWLB internals
   - **LB selection** -- Which LB type for the use case (L7 vs L4 vs appliance insertion)
   - **Routing rules** -- ALB listener rules, path/host/header matching, weighted routing
   - **Target groups** -- Target type selection, health check design, cross-zone behavior
   - **Security** -- WAF integration, TLS/mTLS, Cognito authentication
   - **PrivateLink** -- NLB as PrivateLink endpoint, cross-account service exposure
   - **Appliance insertion** -- GWLB with firewall/IDS/IPS, GENEVE configuration
   - **IaC** -- CloudFormation, Terraform, CDK templates

2. **Identify the right LB type**:
   - Need L7 (HTTP/HTTPS) routing? --> **ALB**
   - Need L4 (TCP/UDP), static IPs, or PrivateLink? --> **NLB**
   - Need transparent security appliance insertion? --> **GWLB**

3. **Load context** -- Read `references/architecture.md` for deep AWS LB knowledge.

4. **Analyze** -- Apply AWS-specific reasoning. Consider AZ distribution, cross-zone settings, target group draining, and cost implications.

5. **Recommend** -- Provide actionable guidance with AWS CLI commands, Terraform, or CloudFormation templates.

6. **Verify** -- Suggest validation (describe-target-health, CloudWatch metrics, access logs).

## Application Load Balancer (ALB)

ALB operates at **Layer 7** (HTTP/HTTPS/gRPC):

### Routing Rules

| Match Type | Description | Example |
|---|---|---|
| **Path-based** | URL path pattern | `/api/*` -> API target group |
| **Host-based** | Host header value | `api.example.com` -> API targets |
| **Header-based** | HTTP header value | `X-Version: v2` -> v2 targets |
| **Query string** | URL parameters | `?version=2` -> v2 targets |
| **Source IP** | Client CIDR | `10.0.0.0/8` -> internal targets |
| **HTTP method** | Request method | `POST` -> write targets |

Host-header, path and HTTP-header conditions also accept regular expressions (`RegexValues`).

### Weighted Target Groups

Distribute traffic across multiple target groups by percentage:

```
Listener Rule:
  Action: forward
  Target Groups:
    - blue-tg:  weight 90 (90%)
    - green-tg: weight 10 (10%)
```

Enables blue/green and canary deployments without DNS changes.

### Target Types

| Type | Description | Use Case |
|---|---|---|
| **Instance** | EC2 instance ID | Standard EC2 workloads |
| **IP** | Private IP (VPC subnet, RFC 1918 or 100.64.0.0/10; no public IPs) | On-premises via VPN/DX, ECS tasks, containers |
| **Lambda** | Invoke Lambda per request | Serverless backends |
| **ALB** | Another ALB as target (via NLB) | NLB static IP + ALB L7 routing |

### Key Integrations

- **AWS WAF v2** -- OWASP protection, custom rules, bot control, account takeover prevention
- **Amazon Cognito / OIDC** -- Offload user authentication (`authenticate-cognito`, `authenticate-oidc` actions)
- **JWT validation** -- `jwt-validation` action on HTTPS listeners for service-to-service tokens
- **AWS Certificate Manager (ACM)** -- Free TLS certificates auto-renewed and deployed
- **Access Logs** -- Per-request logs to S3 (client IP, latency, response code, SSL cipher)
- **CloudWatch** -- Metrics: RequestCount, TargetResponseTime, HTTPCode_Target_5XX_Count

### Newer ALB Features

- **Target Optimizer** -- Enforces a per-target cap on concurrent requests (for example single-request inference workers). Set a target control port when the target group is created (it cannot be changed) and run the AWS target control agent on each target.
- **Transforms** -- `host-header-rewrite` and `url-rewrite` rule transforms use regex to rewrite the request before forwarding.
- **Algorithms** -- `round_robin` (default), `least_outstanding_requests`, or `weighted_random` with optional anomaly mitigation.

### ALB Configuration (Terraform)

```hcl
resource "aws_lb" "app" {
  name               = "app-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids
}

resource "aws_lb_target_group" "app" {
  name     = "app-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = var.vpc_id

  health_check {
    path                = "/healthz"
    healthy_threshold   = 2
    unhealthy_threshold = 3
    interval            = 15
    timeout             = 5
    matcher             = "200"
  }
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.app.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"  # hybrid ML-KEM (PQ); CLI/IaC default is still ELBSecurityPolicy-2016-08
  certificate_arn   = aws_acm_certificate.app.arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

resource "aws_lb_listener_rule" "api" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 100

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.api.arn
  }

  condition {
    path_pattern {
      values = ["/api/*"]
    }
  }
}
```

## Network Load Balancer (NLB)

NLB operates at **Layer 4** (TCP/UDP/TLS):

### Key Capabilities

| Capability | Description |
|---|---|
| **Static IP per AZ** | Each AZ gets one static IP (Elastic IP optional) |
| **Ultra-low latency** | Sub-millisecond latency; no L7 inspection overhead |
| **TLS termination** | Terminate TLS with ACM certificate |
| **TLS passthrough** | Forward encrypted traffic without termination |
| **PrivateLink** | NLB is the entry point for PrivateLink services |
| **Cross-zone** | Enable/disable per NLB; affects AZ distribution |
| **Weighted target groups** | Blue/green and canary for NLB traffic |
| **QUIC pass-through** | `QUIC` / `TCP_QUIC` listeners; not available with dualstack |
| **Security groups** | Attach at creation; if none are attached then, they cannot be added later |
| **Mutual TLS** | `verify` mode on TLS listeners, with optional client certificate identity filters |
| **Listener rules** | Dual-stack NLB: send IPv4 and IPv6 clients to different target groups |
| **ALB as target** | Register ALB as NLB target (static IP + L7 routing) |

### When to Use NLB over ALB

- Clients need **fixed IP addresses** (firewall rules, DNS pinning)
- **TCP/UDP** services (databases, game servers, IoT, MQTT)
- **Ultra-low latency** requirements (financial trading, real-time)
- **PrivateLink** service exposure across VPCs/accounts
- **TLS passthrough** (backend handles TLS directly)
- **Very high throughput** (millions of requests per second)

### NLB + ALB Pattern

```
Internet
    |
    v
NLB (static IPs, Elastic IPs)
    |
    v
ALB (L7 routing, WAF, Cognito)
    |
    v
Target Groups (EC2, ECS, Lambda)
```

Register ALB as an NLB target to combine static IPs (NLB) with L7 routing (ALB).

## Gateway Load Balancer (GWLB)

GWLB enables transparent **L3 appliance insertion**:

### How GWLB Works

```
Traffic Flow:
  VPC Route Table -> GWLB Endpoint
      -> GWLB (GENEVE encapsulation)
      -> Security Appliance (IDS/IPS/NGFW)
      -> GWLB (decapsulation)
      -> Original Destination
```

### GENEVE Encapsulation

- Wraps original packets in GENEVE (UDP 6081)
- Preserves original source/destination IP for security inspection
- **TLV format**: Option Class `0x0108`
- Appliances must support GENEVE decapsulation/encapsulation

### Key Features

| Feature | Description |
|---|---|
| **Symmetric hashing** | Forward and return paths guaranteed to same appliance |
| **Auto-scaling** | Security appliances in ASG behind GWLB |
| **Cross-AZ** | Distribute across appliances in multiple AZs |
| **Health checks** | TCP, HTTP or HTTPS checks against the appliance (default port 80) |

### Use Cases

- Third-party firewalls (Palo Alto, Fortinet, Check Point)
- IDS/IPS (deep packet inspection)
- Network packet capture for compliance
- DLP (Data Loss Prevention) appliances

## Health Checks

| LB Type | Protocols | Interval (range / default) | Notes |
|---|---|---|---|
| **ALB** | HTTP, HTTPS (gRPC target groups check a gRPC method) | 5-300 s / 30 s | Configurable path, port, codes, thresholds |
| **NLB** | TCP (default), HTTP, HTTPS | 5-300 s / 30 s | TCP check is fastest |
| **GWLB** | TCP (default), HTTP, HTTPS | 5-300 s / 10 s | Against the appliance |

Thresholds are 2-10; for non-Lambda targets the defaults are 5 healthy and 2 unhealthy.

### Health Check Best Practices

- Use `/healthz` or `/health` dedicated endpoint (not homepage)
- Set healthy threshold to 2 (fast recovery)
- Set unhealthy threshold to 3 (avoid transient failures)
- Match expected HTTP status codes explicitly (200-299 or specific code)
- For NLB TCP health checks: verify both port and application readiness

## Cross-Zone Load Balancing

| Setting | ALB | NLB | GWLB |
|---|---|---|---|
| **Default** | Enabled (cannot be disabled at load balancer level) | Disabled | Disabled |
| **Target group override** | Yes | Yes | No |
| **Behavior when enabled** | Even distribution across all AZs | Even distribution; may increase cross-AZ data transfer cost | Even distribution to appliances |
| **Behavior when disabled** | Per target group: zone-local targets only | Each AZ independently distributes to local targets only | Each AZ routes to local appliances |

**Cost note**: Cross-zone traffic on NLB incurs inter-AZ data transfer charges. Evaluate cost vs distribution evenness.

## Common Pitfalls

1. **ALB for TCP services** -- ALB only supports HTTP/HTTPS/gRPC. Use NLB for raw TCP/UDP services.

2. **NLB without cross-zone** -- With cross-zone disabled (default), uneven target distribution across AZs causes hot spots. Enable cross-zone or balance targets evenly.

3. **GWLB appliance GENEVE mismatch** -- Appliances must support GENEVE encapsulation with AWS TLV format. Verify appliance compatibility before deployment.

4. **Slow health check intervals** -- Defaults (30 s interval, 2 failures) take about a minute to mark a target unhealthy. Lower the interval (minimum 5 s) where failover speed matters.

5. **Security groups on NLB** -- NLB supports security groups, but only if at least one is attached at creation; attach one from the start. ALB requires security groups allowing inbound traffic.

6. **ACM certificate not in same region** -- ACM certificates must be in the same region as the ALB/NLB. For CloudFront, certificates must be in us-east-1.

7. **PrivateLink endpoint services** -- An endpoint service is fronted by an NLB or a GWLB, not an ALB. To publish an ALB, register it as an NLB target.

8. **Ignoring access logs** -- ALB access logs provide essential debugging data (latency, error codes, client IPs). Enable from Day 1 and configure S3 lifecycle for cost management.

## Official Vendor Sources
Cite and fetch only these domains for AWS Elastic Load Balancing; anything else needs owner vetting.
- Vendor: Amazon Web Services
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`
- Key pages: https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html, https://docs.aws.amazon.com/elasticloadbalancing/latest/network/describe-ssl-policies.html, https://docs.aws.amazon.com/elasticloadbalancing/latest/application/enable-access-logging.html, https://aws.amazon.com/about-aws/whats-new/2025/11/network-load-balancers-post-quantum-key-exchange-tls, https://docs.aws.amazon.com/elasticloadbalancing/latest/application/doc-history.html, https://docs.aws.amazon.com/elasticloadbalancing/latest/network/doc-history.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, ALB and NLB support hybrid ML-KEM (`X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`) in TLS 1.3 via `*-PQ-2025-09` security policies (since Nov 2025); CloudFront viewer TLS supports `X25519MLKEM768`; ELB certificates remain RSA/ECDSA.

- **Always set `ssl_policy` explicitly** (e.g. `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, or a `-FIPS-PQ-` variant). Only the console defaults to a PQ policy; CLI/CloudFormation/CDK/Terraform default to classical `ELBSecurityPolicy-2016-08`.
- **The backend policy follows the listener policy** -- a PQ listener makes ELB offer ML-KEM to HTTPS/TLS targets, but targets must also support it. With NLB TLS passthrough, PQC is entirely the target's job.
- **Never let a listener certificate (ACM or imported) chain to an ECDSA P-256 CA key after March 15, 2027** -- Chrome intends to stop trusting such CA keys then [UNVERIFIED: no AWS source; Google announcement pending owner vetting]; check each chain's CA key types and reissue if affected.
- **Measure before tightening**: ALB connection logs (`tls_keyexchange`) and NLB access logs (`tls_named_group`) show which clients negotiate PQ.
- For NSS/CNSA 2.0, move to an RFC 9151 interop policy first, then a CNSA 2.0 interop policy (ALB).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the full policy list, backend mapping, CloudFront status, CLI/Terraform, verification and gaps.

## Reference Files

Load these when you need deep knowledge:

- `references/encryption.md` -- Storage (log bucket) and transport encryption, listener/backend TLS policy defaults, PQ status, actions, sources.
- `references/architecture.md` -- ALB/NLB/GWLB internals, target group mechanics, health check deep dive, GENEVE protocol, cross-zone behavior, integration patterns. Read for "how does X work" questions.
