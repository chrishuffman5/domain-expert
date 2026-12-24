# AWS Security Hub: PQC Posture Checks

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Security Hub does not terminate TLS or hold keys; it aggregates findings. PQC work here means surfacing quantum-vulnerable configuration in the AWS estate as findings. The underlying services (ELB, CloudFront, KMS, ACM) decide what is actually negotiated.

## Quantum exposure inventory (what to look for in AWS)

| Asset | Crypto | Risk class | Urgency |
|---|---|---|---|
| ALB HTTPS / NLB TLS listeners | TLS key exchange to clients | Harvest-now-decrypt-later (HNDL) | High: internet-facing first |
| Classic Load Balancer listeners | TLS key exchange | HNDL, no PQ policy available | High: migrate to ALB/NLB |
| CloudFront viewer connections | TLS key exchange | HNDL | Verify (CloudFront supports PQ for viewers) |
| KMS asymmetric keys (`RSA_*`, `ECC_*`) | Signing / key wrapping | Signature forgery later; RSA encryption keys are HNDL if used to wrap stored data | Medium; long-lived signing keys matter |
| ACM certificates (RSA/EC) | Server authentication | Signature, no public PQC certs allowed yet | Low; inventory only |
| Workloads (EC2, ECR images, Lambda) with OpenSSL < 3.5 | Client/server TLS | HNDL | Medium-high where they terminate TLS |
| SDK/CLI clients calling AWS APIs | TLS to AWS endpoints | HNDL | Upgrade SDKs to the PQ TLS minimum versions |

## Vendor status

- **Security Hub:** No PQC-specific control or standard found as of 2026-12-04.
- **ELB.17** ("Application and Network Load Balancers with listeners should use recommended security policies") passes any of these `sslPolicies`: `ELBSecurityPolicy-TLS13-1-3-2021-06`, `ELBSecurityPolicy-TLS13-1-3-FIPS-2023-04`, the four `ELBSecurityPolicy-TLS13-1-2-RFC9151-*-FIPS-2023-07` / `-1-3-RFC9151-FIPS-2023-07` policies, and six PQ policies: `ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09`, `ELBSecurityPolicy-TLS13-1-3-PQ-2025-09`, `ELBSecurityPolicy-TLS13-1-2-Res-FIPS-PQ-2025-09`, `ELBSecurityPolicy-TLS13-1-3-FIPS-PQ-2025-09`, `ELBSecurityPolicy-TLS13-1-2-FIPS-PQ-2025-09`, `ELBSecurityPolicy-TLS13-1-2-PQ-2025-09`. Not customizable, so it cannot be tightened to PQ-only.
- **ELB.8** (Classic LB) requires `ELBSecurityPolicy-TLS-1-2-2017-01`; no PQ option.
- **ELB / ALB / NLB:** PQ policies (`-PQ-2025-09`) offer hybrid ML-KEM key exchange and are opt-in via console, CLI or IaC.
- **KMS / ACM / Secrets Manager endpoints** accept hybrid ML-KEM from up-to-date SDKs; **KMS** offers ML-DSA key specs for signing.
- **AWS Config:** no managed PQC rules. AWS's PQC-readiness blog (2026-05-14) deploys a conformance pack of four custom Lambda-backed rules: ELB PQ-ready, ELB legacy TLS (1.0/1.1), API Gateway PQ-ready, API Gateway legacy TLS. It does not cover KMS keys or ACM certificates (fetched 2026-12-05).

## Configuration: posture checks

Run per region and per account (or from a delegated admin with assumed roles).

**1. ALB/NLB listeners not on a PQ policy (HNDL):**
```bash
for lb in $(aws elbv2 describe-load-balancers --query 'LoadBalancers[].LoadBalancerArn' --output text); do
  aws elbv2 describe-listeners --load-balancer-arn "$lb" \
    --query 'Listeners[?Protocol==`HTTPS` || Protocol==`TLS`].[ListenerArn,SslPolicy]' --output text
done | grep -v -- '-PQ-'
```
Remediate: `aws elbv2 modify-listener --listener-arn <arn> --ssl-policy ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09` (keeps TLS 1.2 clients) or a `-1-3-PQ-` policy. Use the `-FIPS-PQ-` variants where FIPS endpoints are required.

**2. Classic Load Balancers still serving TLS:**
```bash
aws elb describe-load-balancers \
  --query 'LoadBalancerDescriptions[].[LoadBalancerName,ListenerDescriptions[?Listener.Protocol==`HTTPS` || Listener.Protocol==`SSL`].Listener.LoadBalancerPort]' --output text
```
Any result is a finding: migrate to ALB/NLB.

**3. KMS asymmetric keys on classical algorithms:**
```bash
for k in $(aws kms list-keys --query 'Keys[].KeyId' --output text); do
  aws kms describe-key --key-id "$k" \
    --query 'KeyMetadata.[KeyId,KeySpec,KeyUsage,KeyManager,KeyState]' --output text
done | awk '$2 ~ /^(RSA|ECC)_/'
```
Classify: `KeyUsage=ENCRYPT_DECRYPT` RSA keys wrapping long-lived data are HNDL; `SIGN_VERIFY` keys used for code/firmware/document signing need an ML-DSA plan; short-lived JWT signing keys are lowest priority.

**4. ACM certificates by key algorithm (inventory):**
```bash
aws acm list-certificates \
  --includes keyTypes=RSA_1024,RSA_2048,RSA_3072,RSA_4096,EC_prime256v1,EC_secp384r1,EC_secp521r1 \
  --query 'CertificateSummaryList[].[DomainName,KeyAlgorithm,NotAfter]' --output text
```
Flag `RSA_1024` as legacy-urgent. Treat the rest as inventory: public TLS certs cannot be PQC yet.

**5. CloudFront viewer TLS:**
```bash
aws cloudfront list-distributions \
  --query 'DistributionList.Items[].[Id,ViewerCertificate.MinimumProtocolVersion]' --output text
```
CloudFront supports PQ key exchange for viewers: per AWS (2026-05-14), TLS 1.3 hybrid PQ key exchange is automatically enabled across existing CloudFront TLS security policies, so no policy change is needed. Confirm with the s_client test below.

**6. Workloads with OpenSSL < 3.5:** export an Inspector SBOM (`aws inspector2 create-sbom-export --report-format CYCLONEDX_1_4 --s3-destination bucketName=<b>,keyPrefix=<p>,kmsKeyArn=<k>`), then filter components named `openssl` with version below 3.5. Inspector raises CVE findings only; it does not flag missing ML-KEM.

**7. Surface results in Security Hub** with BatchImportFindings (one finding per resource; see the Custom Finding Sources section of SKILL.md for the full ASFF skeleton):
```json
{
  "Types": ["Software and Configuration Checks/Industry and Regulatory Standards/PQC Readiness"],
  "Title": "ALB listener not using a post-quantum TLS policy",
  "Severity": {"Label": "MEDIUM"},
  "Resources": [{"Type": "AwsElbv2LoadBalancer", "Id": "<listener-or-lb-arn>"}],
  "Remediation": {"Recommendation": {"Text": "Set SslPolicy to ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"}}
}
```
Group with a custom insight on `Title` prefix and track via `Workflow.Status`. The `Types` namespace value above is a custom label, not an AWS-defined type.

## Verification

```bash
# OpenSSL 3.5+ client: succeeds only if the listener negotiates hybrid ML-KEM
openssl s_client -connect app.example.com:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 \
  | grep -E 'Negotiated TLS1.3 group|Server Temp Key'
```
Expect `X25519MLKEM768`. A handshake failure means the endpoint is classical-only. Re-run the CLI checks after remediation and confirm the custom findings move to `RecordState=ARCHIVED`.

## Interim hardening

- Move ALB/NLB listeners to `TLS13-*` policies now even where PQ is not yet chosen; they are one parameter change from the `-PQ-` variants.
- Retire Classic Load Balancers; they cannot get PQ policies.
- Upgrade AWS SDKs/CLI to the PQ TLS minimum versions so API calls to KMS, ACM and Secrets Manager use hybrid ML-KEM.
- Prefer AES-256 for data keys; inventory long-lived RSA wrapping keys for re-wrap planning.
- Shorten certificate lifetimes and keep ACM auto-renewal so the eventual algorithm switch is a renewal.

## Gaps and roadmap

- No AWS-managed Security Hub control checks for PQ key exchange specifically [as of 2026-12-04].
- ELB.17 cannot be parameterized to require PQ policies.
- AWS Config ships no managed PQC rules as of 2026-12-05; the AWS blog's four custom rules check ELB and API Gateway only.

## Sources

- https://docs.aws.amazon.com/securityhub/latest/userguide/elb-controls.html (fetched 2026-12-04)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by wave-1 research, 2026-12-04)
- https://docs.aws.amazon.com/elasticloadbalancing/latest/application/describe-ssl-policies.html (located via search 2026-12-04, not fetched)
- https://aws.amazon.com/about-aws/whats-new/2025/11/network-load-balancers-post-quantum-key-exchange-tls (located via search 2026-12-04, not fetched)
- https://aws.amazon.com/blogs/security/automating-post-quantum-cryptography-readiness-using-aws-config/ (fetched 2026-12-05)
