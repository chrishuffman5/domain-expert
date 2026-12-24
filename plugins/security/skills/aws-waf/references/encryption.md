# AWS WAF Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- WAF entities (protection packs/web ACLs, rule groups, IP sets) are encrypted at rest, with unique keys per Region, **except in China (Beijing) and China (Ningxia)**, where encryption is not available.
- Algorithm, customer-managed KMS key support, and whether it can be disabled: not stated on the WAF data protection page.
- Never put secrets or personal data in names, descriptions or tags: AWS warns these free-form fields may land in billing or diagnostic logs.
- WAF logs live in the destination you choose (CloudWatch Logs, S3, Data Firehose). Their at-rest encryption is the destination service's setting, not WAF's. Use `redacted_fields` to keep auth headers and cookies out of logs.

## Transport encryption

- **WAF API (control plane):** AWS requires TLS 1.2 and recommends TLS 1.3. Use FIPS endpoints if you need FIPS 140-3 validated modules.
- **Protected traffic:** WAF never terminates TLS. It inspects requests after the attached resource (CloudFront, ALB, API Gateway, AppSync, Cognito, App Runner, Verified Access) has decrypted them, so the TLS version, cipher policy and certificate are set on that resource.
- ALB from CLI/CloudFormation/CDK/Terraform defaults to classical `ELBSecurityPolicy-2016-08`; the console default is a TLS 1.3 PQ policy. Always set `ssl_policy` explicitly.
- The resource-to-origin leg is separate: CloudFront origin protocol policy and ALB target protocol decide it. See the `aws-lb` skill in the networking plugin for listener policy detail.

## Post-quantum status

- WAF adds or removes nothing from the handshake. PQ depends on the front door:
  - ALB/NLB: opt-in `ELBSecurityPolicy-TLS13-*-PQ-2025-09` policies; connection logs record the key exchange.
  - CloudFront viewer: prefers hybrid PQ by default. CloudFront to origin: "coming soon".
  - Cognito custom user pool domains: PQ-preferring TLS policies available. AppSync: hybrid PQ on the control plane; data plane "coming soon". API Gateway REST: opt-in PQ policies listed as "coming soon".
  - App Runner, Verified Access and the WAF API endpoint are not listed on AWS's PQ readiness page as of 2026-12-05.

## Actions

1. Pin every ALB fronted by a WebACL to a `-PQ-2025-09` (or `-FIPS-PQ-2025-09`) policy in IaC; never rely on the CLI/IaC default.
2. Check the origin/target leg separately; it stays classical unless the target offers ML-KEM.
3. Encrypt WAF log destinations (S3 SSE-KMS, CloudWatch Logs KMS key) and redact sensitive headers.
4. Avoid deploying WAF-dependent data in China Regions if at-rest encryption of rule data is a requirement.
5. Verify the handshake with `openssl s_client -connect host:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).

## Verification gaps

- WAF at-rest algorithm and key ownership (AWS-owned vs customer KMS key): not stated on the data protection page as of 2026-12-05.
- PQ status for App Runner, Verified Access and Amplify front ends: not stated on AWS's PQ readiness page as of 2026-12-05.

## Sources

- https://docs.aws.amazon.com/waf/latest/developerguide/data-protection.html (fetched 2026-12-05)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-05)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/secure-connections-supported-viewer-protocols-ciphers.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/apigateway/latest/developerguide/apigateway-custom-domain-tls-version.html (located via search 2026-12-05, not fetched)
