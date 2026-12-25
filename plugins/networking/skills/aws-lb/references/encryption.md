# AWS Elastic Load Balancing Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running listeners (`aws elbv2 describe-listeners`).

## Storage encryption

- ELB is a pass-through service: it keeps no customer payload at rest. What it does store is listener certificates (ACM or IAM), ALB mTLS trust stores, and logs.
- **ALB access logs**: the S3 bucket must use SSE-S3. AWS: "The only server-side encryption option that's supported is Amazon S3-managed keys (SSE-S3)." SSE-KMS / customer managed keys are not supported for ALB access-log buckets, so treat the log bucket's bucket policy and access controls as the protection.
- NLB access-log and ALB connection-log bucket encryption options were not re-checked this pass (see Verification gaps).
- Listener certificate private keys are held by ACM (or IAM for uploaded certificates); the ACM key-protection model was not re-checked here (see the `aws` skill in the `cloud-platforms` plugin).

## Transport encryption

- **Client leg**: ALB HTTPS listeners and NLB TLS listeners terminate TLS with the **listener security policy**. Console-created listeners default to `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`; the AWS CLI, CloudFormation, CDK "and other methods" default to `ELBSecurityPolicy-2016-08` (classical, TLS 1.0+). Always set the policy explicitly in IaC.
- **Backend leg** (ELB to HTTPS/TLS targets): not selectable; ELB derives it from the listener policy category. Post-quantum listener -> `ELBSecurityPolicy-TLS13-1-0-PQ-2025-09`; FIPS PQ -> `ELBSecurityPolicy-TLS13-1-0-FIPS-PQ-2025-09`; CNSA 2.0 interop -> `ELBSecurityPolicy-TLS13-1-2-CNSA2-INTEROP3-FIPS-PQ-2026-07` (backend only); RFC 9151 -> `ELBSecurityPolicy-TLS13-1-2-RFC9151-INTEROP4-FIPS-2023-07`; FIPS -> `ELBSecurityPolicy-TLS13-1-0-FIPS-2023-04`; TLS 1.3 -> `ELBSecurityPolicy-TLS13-1-0-2021-06`; any other -> `ELBSecurityPolicy-2016-08`. Targets that speak only TLS 1.0/1.1 fail. ELB cannot enforce RFC 9151 on egress to targets.
- **ALB mTLS**: `verify` mode checks client certificates against an uploaded trust store; `passthrough` forwards the chain in headers for the target to verify.
- **NLB mTLS** (TLS listeners, since November 2026): `verify` mode against a trust store, with optional client certificate identity filters; no `passthrough` mode.
- **NLB TCP/TLS passthrough and GWLB**: ELB does not terminate TLS; the target or appliance decides every TLS parameter. GWLB carries traffic to appliances in GENEVE, which is not encrypted by ELB.
- HTTP (port 80) listeners are plaintext; use a redirect action to HTTPS.

## Post-quantum status

- ALB and NLB PQ policies (`ELBSecurityPolicy-TLS13-*-PQ-2025-09`, and `-FIPS-PQ-2025-09` variants) offer `X25519MLKEM768`, `SecP256r1MLKEM768` and `SecP384r1MLKEM1024` on TLS 1.3 only; TLS 1.2 clients get a classical group. FIPS PQ policies omit classical `x25519`.
- Opt-in for existing listeners; console default for new listeners is PQ; IaC default is classical.
- No ML-DSA certificates on listeners. CloudFront viewer TLS supports `X25519MLKEM768`.
- Full policy list, backend mapping, CNSA 2.0 path and verification: `pqc-security.md`.

## Actions

1. Set `ssl_policy` explicitly on every HTTPS/TLS listener (e.g. `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, or the `-FIPS-PQ-` variant), and add a policy-as-code check that rejects `ELBSecurityPolicy-2016-08`.
2. Re-terminate TLS on PQ-capable targets (OpenSSL 3.5+, AWS-LC, Go 1.24+) so the derived PQ backend policy actually negotiates ML-KEM.
3. For NLB passthrough and GWLB paths, configure TLS and PQC on the target or appliance; ELB adds nothing.
4. Keep the ALB access-log bucket on SSE-S3 with a least-privilege bucket policy; KMS is not an option there.
5. Measure with ALB connection logs (`tls_keyexchange`) and NLB access logs (`tls_named_group`) before tightening to TLS 1.3-only policies.

## Verification gaps

- NLB access-log bucket encryption (SSE-KMS support) and ALB connection-log bucket requirements were not fetched this pass.
- CNSA 2.0 listener policy names were in the truncated part of the ALB page; list them with `aws elbv2 describe-ssl-policies --query "SslPolicies[?contains(Name,'CNSA2')].Name"`.
- ELB pages reviewed say nothing about ML-DSA listener certificates or CloudFront-to-origin PQ.

## Sources

- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/enable-access-logging.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/network/describe-ssl-policies.html (fetched 2026-12-04 by the prior pass)
- https://aws.amazon.com/about-aws/whats-new/2025/11/network-load-balancers-post-quantum-key-exchange-tls (fetched 2026-12-04 by the prior pass)
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html (fetched 2026-12-04 by the prior pass)
- https://datatracker.ietf.org/doc/html/rfc9151 (CNSA 1.0 TLS profile; linked from ELB docs)
