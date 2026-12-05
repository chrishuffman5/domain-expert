# Amazon Nova Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Nova is served through Amazon Bedrock, so Bedrock's data-protection controls apply.

## Storage encryption

- Inference: Bedrock's data-retention mode decides what is kept. With `none`, "no request or response data is written to durable storage by AWS or shared with the model provider". With `default`, AWS may retain data for abuse detection. Retained inputs and outputs sit in Amazon-managed storage.
- Bedrock does not share your content with model providers in any mode. Stateful APIs such as Responses keep data when `store` is `true`, and `store=false` does not guarantee zero retention for every model.
- Custom (fine-tuned) and copied models: encrypted at rest with AWS owned keys by default. You can choose a symmetric customer managed AWS KMS key instead; Bedrock then creates a primary KMS grant. Revoking the grant or editing the key policy cuts Bedrock's access to the model.
- Training and validation data is not stored by Bedrock after the job. Output metrics follow your S3 bucket's encryption (SSE-S3 or SSE-KMS); custom model artifacts sit in an AWS-controlled bucket.
- Invocation logs, knowledge bases, agents and batch outputs use the encryption of their destination resources (S3, CloudWatch Logs). Per-resource CMK details are on the Bedrock "Data encryption" pages, not re-read here.

## Transport encryption

- Bedrock: "We require TLS 1.2 and recommend TLS 1.3." FIPS 140-3 endpoints exist for workloads that need them.
- Private access via AWS PrivateLink (interface VPC endpoints) keeps traffic off the public internet; TLS still applies.
- Client TLS comes from the AWS SDK's runtime (boto3 uses the Python/OpenSSL build; Java, Go and JS SDKs use their own runtime stacks).

## Post-quantum status

- AWS's PQ readiness page lists "Nova" among control-plane services with hybrid ML-KEM on commercial and GovCloud endpoints. Amazon Bedrock is not listed, so PQ for `bedrock-runtime` inference is [UNVERIFIED].
- AWS states it deploys server-side PQ support transparently on public endpoints it owns, without naming services; test your Region.
- The client must offer the hybrid group: use an SDK at or above the PQ TLS minimums in the AWS SDK reference guide.

## Actions

1. Test each Region: `openssl s_client -connect bedrock-runtime.<region>.amazonaws.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Set the Bedrock data-retention mode explicitly; use `none` where the model allows it for sensitive prompts.
3. Encrypt custom Nova models with a customer managed KMS key and scope the key policy with `kms:ViaService` = `bedrock.<region>.amazonaws.com`.
4. Use SSE-KMS on S3 buckets that hold training data, outputs and invocation logs.
5. Reach Bedrock through PrivateLink from VPC workloads, and use FIPS endpoints where required.

## Verification gaps

- No Bedrock or `bedrock-runtime` entry on the AWS PQ readiness page as of 2026-12-05; scope of the "Nova" control-plane entry not explained.
- Nova user guide encryption page (`customize-fine-tune-encrypt.html`) returned no body text on 2026-12-05.
- Bedrock data-protection page names no default at-rest algorithm.

## Sources

- https://docs.aws.amazon.com/bedrock/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/bedrock/latest/userguide/data-retention.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/bedrock/latest/userguide/encryption-custom-job.html (fetched 2026-12-05, markdown version)
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/ (fetched 2026-12-05)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-04 by an earlier agent)
- https://docs.aws.amazon.com/nova/latest/userguide/customize-fine-tune-encrypt.html (located via search 2026-12-05; fetch returned no body)
