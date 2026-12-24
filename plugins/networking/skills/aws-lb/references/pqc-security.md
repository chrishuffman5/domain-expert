# AWS Elastic Load Balancing Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

On ALB and NLB, PQC is selected by the **listener security policy**. Policies with `PQ` in their name add hybrid ML-KEM key exchange (TLS 1.3 only); everything else is classical. Backend (load balancer to target) policies are not selectable: they are derived from the listener policy. GWLB does not terminate TLS, so PQC is decided by the inspected endpoints.

## Quantum exposure inventory

| Use of public-key crypto | Where | Quantum risk | Urgency |
|---|---|---|---|
| ALB HTTPS listener / NLB TLS listener (client side) | Listener security policy | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| ALB/NLB to target TLS (HTTPS/TLS target groups) | Derived backend policy | HNDL inside or across VPCs | Medium-urgent; depends on target TLS stack |
| NLB TLS passthrough (TCP listener) / QUIC passthrough | Target's own TLS stack | HNDL decided by target, not ELB | Urgent, fix at the target |
| ACM certificates on listeners | ACM | RSA/ECDSA signature forgery later | Lower; ACM issues classical certs |
| ALB mTLS (trust stores) | Trust store CA bundles | Client identity forgery later; private CA roots long-lived | Lower |
| ALB authenticate-oidc / Cognito (JWT) | `x-amzn-oidc-data` signed by ELB | Token forgery later | Low |
| CloudFront in front of ALB | CloudFront viewer + origin policy | HNDL on both legs | Urgent (viewer side has PQ; see below) |

## Vendor PQC status

- **Nov 21, 2025**: ALB and NLB added TLS security policies with hybrid post-quantum key agreement (ML-KEM), in all commercial, GovCloud (US) and China Regions, at no extra cost; opt-in for existing listeners. [AWS What's New]
- **PQ listener policies** (ALB and NLB): `ELBSecurityPolicy-TLS13-1-3-PQ-2025-09`, `-TLS13-1-2-PQ-2025-09`, `-TLS13-1-2-Res-PQ-2025-09`, `-TLS13-1-2-Ext2-PQ-2025-09`, `-TLS13-1-2-Ext1-PQ-2025-09`, `-TLS13-1-0-PQ-2025-09`.
- **FIPS PQ listener policies**: `ELBSecurityPolicy-TLS13-1-3-FIPS-PQ-2025-09`, `-TLS13-1-2-FIPS-PQ-2025-09`, `-TLS13-1-2-Res-FIPS-PQ-2025-09`, `-TLS13-1-2-Ext2-FIPS-PQ-2025-09`, `-TLS13-1-2-Ext1-FIPS-PQ-2025-09`, `-TLS13-1-2-Ext0-FIPS-PQ-2025-09`, `-TLS13-1-0-FIPS-PQ-2025-09`.
- **Groups offered by the PQ policies**: `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, plus classical `x25519`, `secp256r1`, `secp384r1`, `secp521r1` (FIPS PQ policies omit `x25519`). TLS 1.2 clients get a classical group. [ELB docs, re-fetched 2026-12-05]
- **Defaults**: listeners created in the **console** default to `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` (PQ). Listeners created with the **AWS CLI, CloudFormation or CDK** default to `ELBSecurityPolicy-2016-08` (classical, TLS 1.0+). [ELB docs] IaC without an explicit `ssl_policy` is therefore not PQ.
- **Backend policy mapping (ALB)**: Post-quantum TLS policy -> backend `ELBSecurityPolicy-TLS13-1-0-PQ-2025-09`; FIPS post-quantum -> `ELBSecurityPolicy-TLS13-1-0-FIPS-PQ-2025-09`; CNSA 2.0 interop -> `ELBSecurityPolicy-TLS13-1-2-CNSA2-INTEROP3-FIPS-PQ-2026-07` (backend-only; RFC 9151 interop policy plus `MLKEM1024`, falling back to `secp384r1`/`secp256r1`/`secp521r1`). Other categories map to classical backend policies. NLB documents the same PQ and FIPS-PQ backend mapping. [ELB docs] Whether every PQ listener variant (e.g. `Res-PQ`, `Ext*-PQ`) falls in the "Post-quantum TLS policy" category: [UNVERIFIED -- confirm with `describe-ssl-policies` and target-side logs].
- **CNSA 2.0 (ALB)**: listener policies with `CNSA2` in their name offer ML-KEM-1024 with RFC 9151 (CNSA 1.0) fallback; AWS recommends moving first to `ELBSecurityPolicy-TLS13-1-2-RFC9151-INTEROP4-FIPS-2023-07`, validating clients, then to a CNSA 2.0 interop policy. [ALB docs]
- **Certificates**: ACM issues RSA/ECDSA certificates; no ML-DSA certificates on ELB listeners. [UNVERIFIED: no ELB statement either way]
- **CloudFront**: viewer connections support `X25519MLKEM768` and `SecP256r1MLKEM768` on TLS 1.3; the `TLSv1.3_2025` policy (Sep 2025) "automatically enabled" PQ for client-to-edge connections. CloudFront-to-origin PQ is not stated. [CloudFront docs, AWS What's New]

## Configuration

```bash
# List PQ policies available in the Region
aws elbv2 describe-ssl-policies --query "SslPolicies[?contains(Name, 'PQ')].Name"

# Move an existing ALB HTTPS or NLB TLS listener to a PQ policy
aws elbv2 modify-listener --listener-arn "$LISTENER_ARN" \
  --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09
```

```hcl
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.app.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"   # always explicit: IaC default is 2016-08
  certificate_arn   = aws_acm_certificate.app.arn
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
```

Policy choice:
- General internet: `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` (TLS 1.2+, restricted ciphers).
- TLS 1.3-only clients: `ELBSecurityPolicy-TLS13-1-3-PQ-2025-09`.
- FedRAMP/FIPS endpoints: the matching `-FIPS-PQ-2025-09` policy.
- National Security Systems: RFC 9151 interop, then CNSA 2.0 interop policy (ALB).
- Legacy clients needing TLS 1.0/1.1: `ELBSecurityPolicy-TLS13-1-0-PQ-2025-09` still gives PQ to TLS 1.3 clients.

Backend leg: choose a PQ listener policy so ELB offers ML-KEM to targets, **and** run targets on a PQ-capable stack (OpenSSL 3.5+, AWS-LC, Go 1.24+, etc.); otherwise the leg negotiates a classical group. For NLB TLS passthrough, configure PQ on the target (see the `nginx`, `haproxy`, `envoy` skills).

## Verification

```bash
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect app.example.com:443 </dev/null 2>/dev/null | grep -i group
#  -> "Negotiated TLS1.3 group: X25519MLKEM768"
aws elbv2 describe-listeners --load-balancer-arn "$LB_ARN" --query "Listeners[].{Port:Port,Policy:SslPolicy}"
```

- **ALB connection logs**: enable connection logging; TLS protocol is field 5 and key exchange is field 13 (`tls_keyexchange`). Query them in Athena to measure PQ adoption before tightening policies. [ALB docs]
- **NLB access logs**: the `tls_named_group` field records the negotiated group (see `references/architecture.md` log format).
- **Targets**: log the negotiated group on the target (e.g. nginx `$ssl_curve`) to confirm the backend leg.

## Interim hardening

- Set `ssl_policy` explicitly everywhere in IaC; add a policy-as-code check (Config rule / tfsec / cfn-guard) that listener policies contain `PQ`.
- Prefer TLS 1.3 policies; retire `ELBSecurityPolicy-2016-08` listeners.
- For NLB passthrough and GWLB paths, the target or appliance must provide PQC.
- Use ACM managed renewal so a future switch to PQ certificates is a re-issue.

## Gaps and roadmap

- ELB listeners serve classical certificates only. [UNVERIFIED]
- CloudFront origin-side PQ key exchange not documented in the pages reviewed. [UNVERIFIED]
- CNSA 2.0 listener policy names were not enumerated in the content reviewed; list them with `describe-ssl-policies --query "SslPolicies[?contains(Name,'CNSA2')]"`.

## Sources

- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/network/describe-ssl-policies.html (fetched 2026-12-04)
- https://aws.amazon.com/about-aws/whats-new/2025/11/network-load-balancers-post-quantum-key-exchange-tls (fetched 2026-12-04)
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html (fetched 2026-12-04)
- https://aws.amazon.com/about-aws/whats-new/2025/09/amazon-cloudfront-TLS-policy-post-quantum-support (fetched 2026-12-04)
- https://aws.amazon.com/security/post-quantum-cryptography/ (linked from ELB docs; not fetched)
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024
- https://datatracker.ietf.org/doc/html/rfc9151 (linked from ELB docs) - CNSA 1.0 TLS profile
