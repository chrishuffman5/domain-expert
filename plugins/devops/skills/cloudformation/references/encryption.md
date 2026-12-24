# AWS CloudFormation Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04 and 2026-12-05 (no new CloudFormation page fetched 2026-12-05; budget). Documentation baseline, not a runtime audit: verify against the running version.

Read this for: keeping secrets out of templates, dynamic references, template/artifact storage, API transport, PQ settings you declare in templates.

## Storage encryption

- CloudFormation stores templates, parameters, outputs and stack events in AWS. Its at-rest statement was not fetched in this pass (see Verification gaps). Assume anything in a template, parameter default, output or event is readable by anyone with `cloudformation:Describe*`/`GetTemplate`.
- **Never put secrets in templates, parameter defaults or outputs.** Resolve them at deploy time with dynamic references: `{{resolve:secretsmanager:...}}` or `{{resolve:ssm-secure:...}}`; secret values then stay in Secrets Manager / SSM SecureString (KMS-encrypted).
- `NoEcho: true` parameters are masked in describe calls but not encrypted; they still need a secret store.
- Templates and packaged artifacts uploaded to S3 (`aws cloudformation package`, `TemplateURL`) inherit the bucket's encryption: use SSE-KMS buckets with restricted policies.
- Resource encryption at rest is what you declare per resource (`KmsKeyId`, `StorageEncrypted`, `BucketEncryption`, ...); CloudFormation does not add it.

## Transport encryption

- CloudFormation API calls go over HTTPS from the AWS CLI/SDK or console; the client's TLS stack and AWS endpoint decide what is negotiated. Current AWS CLI v2 and SDK versions prefer hybrid ML-KEM where the endpoint supports it (AWS SDK PQ TLS guide).
- TLS on resources you create (ALB/NLB listeners, CloudFront, API Gateway) is set by the policies you declare; defaults are classical.

## Post-quantum status

- No CloudFormation PQ setting; PQ is opt-in on most resources and is declared in templates.
- Set `SslPolicy` to an `ELBSecurityPolicy-TLS13-*-PQ-2025-09` variant on `AWS::ElasticLoadBalancingV2::Listener`; the default policy is classical.
- AWS KMS offers ML-DSA signing keys; CloudFormation `AWS::KMS::Key` `KeySpec` support for them is [UNVERIFIED].
- S3 endpoints accept hybrid ML-KEM since 2025-11-19, which covers template/artifact uploads from current clients.
- Service-by-service status: the `aws` skill in the cloud-platforms plugin.

## Actions

1. Replace every secret in templates/parameters with `{{resolve:secretsmanager:...}}` or `ssm-secure` dynamic references; scan templates in CI for literals.
2. Declare PQ TLS policies on every listener you create; do not rely on defaults.
3. Store templates and packaged artifacts in SSE-KMS buckets with least-privilege access.
4. Keep AWS CLI v2 / SDKs current so API calls negotiate hybrid ML-KEM.

## Verification gaps

- CloudFormation's own at-rest encryption statement for templates/parameters/events: not fetched as of 2026-12-05.
- ML-DSA `KeySpec` values in the `AWS::KMS::Key` reference: located via search, page not fetched.

## Sources

- AWS SDK PQ TLS details / ELB PQ policies: https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04 by an earlier agent)
- AWS::KMS::Key template reference: https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-kms-key.html (located via search 2026-12-05, not fetched)
- AWS KMS key spec reference: https://docs.aws.amazon.com/kms/latest/developerguide/symm-asymm-choose-key-spec.html (located via search 2026-12-05, not fetched)
