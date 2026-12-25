---
name: route53
description: "Expert coverage of AWS Route 53: hosted zones, alias records, routing policies (weighted/latency/failover/geolocation/geoproximity/IP-based), health checks, DNSSEC, Route 53 Resolver, DNS Firewall, and Application Recovery Controller. Use for \"Route 53\", \"AWS DNS\", \"hosted zone\", \"alias record\", \"latency routing\", \"failover routing\", \"Route 53 health check\", \"DNS Firewall\", \"Route 53 Resolver\". Do NOT use for cross-vendor comparison, platform selection, or category-wide architecture -- use the `dns` skill. Do NOT use for general AWS account/resource management beyond Route 53 -- that's the `aws` skill (in the `cloud-platforms` plugin)."
license: MIT
---

# AWS Route 53

This skill covers Amazon Route 53 -- AWS's highly available, anycast DNS service.

**Current state (as of December 2026).** Managed service with no version to select (Terraform AWS provider is at 6.75.0). The VPC resolver is now called Route 53 VPC Resolver in places; the API namespace is still `route53resolver`. Recent changes:

| When | Change |
|---|---|
| Late 2025 | Accelerated recovery for public hosted zones (record changes keep working if us-east-1 is unavailable) |
| Mar 2026 | **Route 53 Global Resolver** GA: internet-reachable anycast resolver (Do53, DoT, DoH); separate API, `--region us-east-2` |
| Sep 2026 | VPC Resolver on second-generation Outposts racks; Palo Alto Networks Advanced DNS Security in DNS Firewall |
| Nov 2026 | AZ-affinity routing; Advanced hosted zones tier; public DNS fallback for private zones; Global Resolver over Cloud WAN |

AWS has also announced an availability change for ARC readiness checks: read https://docs.aws.amazon.com/r53recovery/latest/dg/arc-readiness-availability-change.html before designing on them.

Areas of expertise include:

- Public and private hosted zones
- Alias records (zone apex support, free queries, auto-updating)
- All routing policies: simple, weighted, latency, failover, geolocation, geoproximity, multivalue, IP-based, AZ-affinity
- Health checks (endpoint, calculated, CloudWatch-based, ARC routing controls)
- DNSSEC signing (KMS-based KSK, auto-managed ZSK)
- Route 53 Resolver (inbound/outbound endpoints, forwarding rules)
- DNS Firewall (domain filtering, managed threat lists)
- Route 53 Profiles for multi-VPC/multi-account DNS standardization
- Application Recovery Controller (ARC) for DR traffic control
- Terraform and AWS CLI management

## How to Approach Tasks

1. **Classify** the request:
   - **DNS routing** -- Determine which routing policy fits the use case
   - **Hybrid DNS** -- Resolver endpoints (inbound/outbound) for on-prem integration
   - **Security** -- DNSSEC signing, DNS Firewall, health check monitoring
   - **DR/failover** -- Failover routing + health checks, ARC routing controls
   - **IaC** -- Terraform resources, AWS CLI commands

2. **Gather context** -- Public vs private hosted zone, AWS region(s), health check requirements, hybrid connectivity, multi-account architecture

3. **Recommend** -- Provide specific routing policy selection, health check design, and IaC examples

## Core Concepts

### Hosted Zones

**Public**: Route internet traffic; accessible from anywhere; support DNSSEC signing.
**Private**: Route within VPCs; requires `enableDnsHostnames` and `enableDnsSupport` on the VPC. Cross-account association: the zone owner runs `create-vpc-association-authorization`, then the VPC owner runs `associate-vpc-with-hosted-zone`. Public DNS fallback (optional) retries against public DNS when the private zone returns NXDOMAIN.
**Tiers**: hosted zones are `STANDARD` or `ADVANCED`; the tier decides which optional features are available (see Route 53 pricing).

### Alias Records

Route 53-specific extension functioning like CNAME but better:
- **Can be at zone apex** (e.g., `example.com`) -- unlike CNAME
- **Free queries** to AWS resource aliases
- **Auto-updates** when target resource IPs change
- **Cannot set custom TTL** -- inherited from target

Supported targets: ALB, NLB, CLB, CloudFront, API Gateway, S3 website, Elastic Beanstalk, VPC Interface Endpoints, Global Accelerator, other Route 53 records.

### Routing Policies

| Policy | Use Case | Key Config |
|---|---|---|
| **Simple** | Single resource, no routing logic | Multiple IPs returned randomly |
| **Weighted** | A/B testing, canary, traffic splitting | Weight 0-255 per record |
| **Latency** | Multi-region lowest latency | Specify AWS region per record |
| **Failover** | Active/passive DR | PRIMARY/SECONDARY with health check |
| **Geolocation** | Country/continent-based routing | Geographic identifier; add a default (`*`) record |
| **Geoproximity** | Distance-based with bias tuning | Bias -99 to +99; record sets or Traffic Flow |
| **Multivalue** | Simple client-side load balancing | Up to 8 healthy records per query |
| **IP-based** | CIDR-based routing | CIDR collections + location mapping |
| **AZ-affinity** | Keep clients on same-location endpoints | AZ ID, Zone Group, Region, partition or global; falls back to less specific |

### Health Checks

**Types:**
- Endpoint monitoring (HTTP/HTTPS/TCP with optional string matching)
- Calculated (healthy when at least `HealthThreshold` child checks are healthy, up to 256 children; any check can be inverted)
- CloudWatch alarm-based (for private endpoints Route 53 cannot reach)
- ARC routing controls (manual/automated DR traffic switching)

**Private endpoint pattern**: CloudWatch alarm monitors private resource --> Route 53 health check monitors alarm state.

### DNSSEC

Split KSK/ZSK model:
- **KSK**: Customer-managed via AWS KMS (must be in us-east-1, ECC_NIST_P256)
- **ZSK**: Managed by Route 53
- KSK does NOT auto-rotate; manual rotation process required

### Route 53 Resolver

**Inbound endpoints**: On-prem DNS forwards to AWS (resolves EC2, RDS, private hosted zones)
**Outbound endpoints**: AWS DNS forwards to on-prem (resolves AD, on-prem resources)
**Delegation inbound endpoints**: on-prem DNS delegates subdomains to private hosted zones (Do53 only)
**Protocols**: Do53, DoH; DoH-FIPS on default inbound endpoints only
**Rules**: Forward rules specify which domains go to which IPs. Most specific match wins.

### DNS Firewall

Filters outbound DNS queries from VPCs:
- Managed domain lists (AWS threat intelligence) + custom domain lists
- DNS Firewall Advanced: detects DGA, DNS tunneling and dictionary DGA; content and threat categories; partner threat protection via AWS Marketplace subscription
- Actions: ALLOW, ALERT, BLOCK (NXDOMAIN/NODATA/override)
- Rule groups associated with VPCs; managed centrally via Firewall Manager

### Application Recovery Controller (ARC)

Fine-grained DNS-based DR traffic control:
- Readiness checks validate recovery environments (see the availability change above)
- Routing controls: binary on/off switches updating health check states
- Safety rules enforce minimum controls in ON state
- Region switch: orchestrated multi-Region failover plans

## Common Pitfalls

1. **CNAME at zone apex** -- Route 53 does not allow CNAME at zone apex. Use Alias record instead.
2. **Missing default geolocation record** -- Geolocation routing requires a default record for unmatched locations. Without it, queries from unmatched or unlocatable IPs get a "no answer" response.
3. **Health check from public IPs** -- Route 53 health checkers use public IPs. Private endpoints need CloudWatch alarm-based health checks.
4. **DNSSEC KMS key region** -- KMS key for DNSSEC must be in us-east-1, regardless of where the hosted zone operates.
5. **DNSSEC KSK rotation is manual** -- Unlike ZSK, KSK does not auto-rotate. Set CloudWatch alarms for `DNSSECKeySigningKeysNeedingAction`.
6. **HTTPS health checks and TLS 1.3-only endpoints** -- The API documents HTTPS health checks as requiring TLS 1.0, 1.1 or 1.2 on the endpoint. Keep TLS 1.2 enabled on health check targets.
7. **Private hosted zone VPC association** -- Private hosted zones must be explicitly associated with each VPC. VPC peering does NOT automatically share DNS.

## Terraform Quick Reference

```hcl
resource "aws_route53_zone" "public" { name = "example.com" }

resource "aws_route53_zone" "private" {
  name = "internal.example.com"
  vpc { vpc_id = aws_vpc.main.id }
}

resource "aws_route53_record" "apex_alias" {
  zone_id = aws_route53_zone.public.zone_id
  name    = ""
  type    = "A"
  alias {
    name                   = aws_lb.main.dns_name
    zone_id                = aws_lb.main.zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_health_check" "primary" {
  fqdn              = "www.example.com"
  port              = 443
  type              = "HTTPS"
  resource_path     = "/health"
  failure_threshold = 3
  request_interval  = 30
}
```

## Official Vendor Sources
Cite and fetch only these domains for Route 53; anything else needs owner vetting.
- Vendor: Amazon Web Services
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`
- Key pages: https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/dns-configuring-dnssec-cmk-requirements.html , https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resolver-forwarding-inbound-queries-values.html , https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html , https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/History.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, Route 53 publishes no PQC-specific statement. Public hosted-zone DNSSEC uses a KSK in AWS KMS (ECC_NIST_P256 / ECDSAP256SHA256) -- classical, authentication only; no PQC DNSSEC algorithm is standardized. The harvest-now-decrypt-later exposure is TLS: the Route 53 API and Route 53 Resolver DoH endpoints, whose ML-KEM status is not documented (inbound endpoint values page checked 2026-12-05; Resolver DoH-FIPS is FIPS 140-2 but no key-exchange group is stated).

- **Always use PQ-capable AWS clients** (SDK/CLI minimum versions in https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html); they offer hybrid ML-KEM wherever an AWS endpoint accepts it (KMS, ACM and Secrets Manager endpoints do, which covers the DNSSEC KSK's KMS calls).
- **Never assume Resolver DoH endpoints are PQ** -- test inbound DoH with `openssl s_client -tls1_3 -groups X25519MLKEM768` from an OpenSSL 3.5+ host before relying on them for confidential hybrid-DNS traffic; otherwise keep that traffic inside VPN/Direct Connect.
- **Keep DNSSEC on the KMS ECC_NIST_P256 KSK** and practise KSK rotation; KMS ML-DSA keys are not a DNSSEC option.
- PQ TLS for viewers is decided at CloudFront/ALB/NLB (`ELBSecurityPolicy-TLS13-*-PQ-2025-09`), not by Route 53 alias records -- see the `aws-lb` skill.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Hosted zones, routing policies, health checks, DNSSEC, Resolver, DNS Firewall, ARC, Terraform/CLI reference
- `references/encryption.md` -- DNSSEC KSK key custody (KMS ECC_NIST_P256, us-east-1), Resolver Do53/DoH/DoH-FIPS, API TLS, PQ status, actions, sources
