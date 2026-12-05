# Vanta Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- All datastores with customer data, and S3 buckets, are encrypted at rest; sensitive data also gets field-level encryption before it reaches the database.
- Keys are managed in AWS KMS, whose key material sits in HSMs that neither Amazon nor Vanta staff can access directly. Application secrets are in AWS Secrets Manager and Parameter Store.
- The page does not name the at-rest algorithm or offer customer-managed keys (BYOK).
- Vanta stores integration credentials (cloud roles, API tokens) and collected evidence; scope connected roles to read-only.

## Transport encryption

- "TLS 1.2 or higher everywhere data is transmitted over potentially insecure networks", with HSTS.
- Server TLS keys and certificates are managed by AWS and deployed on Application Load Balancers, so Vanta's TLS versions and groups follow the ALB security policy it selects.
- Integration API calls (to AWS, GCP, Azure, Okta, GitHub, etc.) use each provider's TLS stack.

## Post-quantum status

- No Vanta PQC statement and no built-in PQC framework or test found (vanta.com security page, 2026-12-05).
- Because TLS terminates on AWS ALBs, Vanta could enable an ALB PQ policy (`ELBSecurityPolicy-TLS13-*-PQ-*`, opt-in); whether it has is not stated.
- Build PQC tracking as a custom framework/controls; see SKILL.md PQC section.

## Actions

1. Ask Vanta (Trust Center/support) whether its ALBs use a PQ TLS policy and which at-rest algorithm KMS keys protect.
2. Track your own crypto inventory and PQC migration in a custom framework with refreshing evidence (custom tests or recurring uploads).
3. Map PQC controls onto existing SOC 2 / ISO 27001 encryption controls; do not count S3 default-encryption tests as PQC coverage.
4. Add hybrid ML-KEM / PQC roadmap questions to VRM questionnaires.

## Verification gaps

- At-rest algorithm, BYOK and the ALB TLS policy in use not stated on the security page as of 2026-12-05.
- The Information Security Addendum (vanta.com/legal) was located but not fetched.

## Sources

- https://www.vanta.com/company/security (fetched 2026-12-05)
- https://www.vanta.com/legal/information-security-addendum (located via search 2026-12-05, not fetched)
- https://help.vanta.com/ , https://developer.vanta.com/ (vendor help and API docs; located via search 2026-12-05)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (AWS ALB TLS policies; not fetched, PQ policy fact from repo PQC SPEC addendum)
