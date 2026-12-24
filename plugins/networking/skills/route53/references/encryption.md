# Route 53 Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: Route 53 is a managed service, so behaviour can change without a version bump.

## Storage encryption

- Route 53 stores hosted-zone records, health-check configuration and Resolver rules as an AWS-managed service. A Route 53-specific at-rest encryption statement or customer-managed key option for that data was not on the pages read; DNS records are public data for public zones.
- **DNSSEC KSK**: each KSK is "based on an asymmetric customer managed key in AWS KMS that you own". The key "must be an asymmetric customer managed key with an ECC_NIST_P256 key spec", used "only for signing and verification", and "must be in the US East (N. Virginia) Region". The private key never leaves KMS.
- **DNSSEC ZSK**: "ZSK management is performed by Route 53." KSK rotation is the customer's job.
- Resolver query logs land in CloudWatch Logs, S3 or Firehose; their encryption follows those destinations (see the AWS skills for each).

## Transport encryption

- **Route 53 API** (and Resolver APIs): AWS API calls over HTTPS through the SDK/CLI; PQ hybrid support follows the client minimums in the AWS SDK PQ TLS page.
- **Resolver inbound endpoints**: protocol is Do53 (default), DoH or DoH-FIPS. Do53 is relayed "without additional encryption" (readable within AWS networks). DoH-FIPS is "compliant with the FIPS 140-2 cryptographic standard" and is "supported for inbound endpoints only". Delegation inbound endpoints support only Do53. DoH needs TCP 443 in the security group.
- **Resolver outbound endpoints**: protocol options are on the outbound endpoint values page (not fetched); confirm DoH support there before relying on it.
- To move an inbound endpoint from Do53 to DoH you must enable both, then remove Do53; a direct switch is refused.
- **Public authoritative DNS**: plain DNS (UDP/TCP 53); integrity via DNSSEC only, no confidentiality.
- TLS versions for Resolver DoH endpoints: not stated on the pages read.

## Post-quantum status

- No Route 53 PQC statement. DNSSEC is classical: the KSK must be ECC_NIST_P256, and KMS ML-DSA keys are not an accepted KSK spec.
- ML-KEM support on the Route 53 API and Resolver DoH endpoints is not documented; test with an OpenSSL 3.5+ client before relying on it. KMS endpoints (used for the KSK) accept hybrid ML-KEM per AWS SDK docs.
- Viewer-facing PQ TLS is decided at CloudFront/ALB/NLB, not in Route 53 (see the `aws-lb` skill).

## Actions

1. Switch Resolver inbound endpoints that carry on-premises queries from Do53 to DoH or DoH-FIPS (add, then remove Do53).
2. Keep hybrid-DNS traffic inside VPN/Direct Connect until DoH ML-KEM support is documented.
3. Restrict the DNSSEC KSK's KMS key policy, alarm on `DNSSECKeySigningKeysNeedingAction`, and practise KSK rotation.
4. Use AWS SDK/CLI versions that offer hybrid ML-KEM for API calls.
5. Encrypt Resolver query-log destinations with KMS.

## Verification gaps

- Route 53-specific at-rest encryption statement: not on the pages read (2026-12-05).
- TLS versions, certificates and key-exchange groups of Resolver DoH endpoints: not stated on the inbound endpoint values page.
- Outbound endpoint protocol page located but not fetched.

## Sources

- https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/dns-configuring-dnssec.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/dns-configuring-dnssec-cmk-requirements.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resolver-forwarding-inbound-queries-values.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resolver-forwarding-outbound-queries-endpoint-values.html (located via search 2026-12-05, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (repo-wide verified fact, SPEC.md addendum)
