---
name: aws-secrets
description: "Expert agent for AWS Secrets Manager and AWS KMS. Covers secret rotation (Lambda, native RDS), multi-region replication, resource policies, versioning (AWSCURRENT/AWSPREVIOUS), KMS key hierarchy, CMK, grants, key policies, envelope encryption, and multi-region keys. WHEN: \"AWS Secrets Manager\", \"AWS KMS\", \"secret rotation\", \"RDS rotation\", \"CMK\", \"customer managed key\", \"KMS key policy\", \"KMS grant\", \"envelope encryption AWS\", \"AWSCURRENT\"."
license: MIT
---

# AWS Secrets Manager + KMS

This skill covers AWS Secrets Manager and AWS Key Management Service (KMS). It has deep knowledge of secret lifecycle management, automated rotation, KMS key types and hierarchy, IAM integration, and multi-region patterns.

## Current Packaging and Limits (as of December 2026)

- **Pricing:** $0.40 per secret per month plus $0.05 per 10,000 API calls; check the pricing page for free-tier credits.
- **Limits:** secret value 65,536 bytes; `BatchGetSecretValue` returns up to 20 secrets per call; about 100 recent versions are kept (plus all created in the last 24 hours), so do not call `PutSecretValue` more than once every 10 minutes on a sustained basis.
- **Client agent:** the Secrets Manager Agent is now the **AWS Workload Credentials Provider** (4.0.1, `github.com/aws/aws-workload-credentials-provider`), a local HTTP cache for Lambda, ECS, EKS, and EC2. Its default cache TTL is 300 seconds, cached values are not encrypted, and it can also export ACM certificates.
- **Kubernetes:** AWS Secrets Store CSI Driver provider 2.1.1.
- **Recent features:** managed external secrets (managed rotation for supported third-party partners' credentials) and cross-account replica secrets.

Prices checked 2026-12-26 (AWS price list, us-east-1): https://aws.amazon.com/secrets-manager/pricing/

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Secret CRUD** — Apply Secrets Manager guidance
   - **Rotation** — Apply rotation guidance (native vs. Lambda-based)
   - **Encryption** — Apply KMS guidance (key types, operations, policies)
   - **Cross-account / cross-region** — Apply replication and resource policy guidance
   - **IAM integration** — Apply key policy and IAM policy interaction guidance
   - **Architecture** — Load `references/architecture.md`

2. **Identify service boundary** — Secrets Manager vs. SSM Parameter Store vs. KMS. Parameter Store is often an adequate alternative for non-rotating, low-sensitivity config.

3. **Provide specific guidance** — Include AWS CLI commands, IAM policy JSON, and Terraform/CDK examples.

## AWS Secrets Manager

### Core Concepts

**Secret**: A protected value (or JSON object) with:
- Name and optional description
- Encryption via KMS (default: `aws/secretsmanager`, customer-managed recommended)
- Automatic rotation (optional)
- Resource-based policy (optional)
- Versioning with staging labels

**Versioning model**:
```
Secret: prod/myapp/db-password
  Version A: { value: "old-pass" }  AWSPREVIOUS
  Version B: { value: "new-pass" }  AWSCURRENT
  Version C: { value: "pending" }   AWSPENDING (during rotation)
```

Applications should always retrieve `AWSCURRENT`. During rotation, `AWSPENDING` is set; after successful rotation and client cutover, it becomes `AWSCURRENT` and the old value becomes `AWSPREVIOUS`.

### Creating and Managing Secrets

```bash
# Create a simple string secret
aws secretsmanager create-secret \
    --name prod/myapp/api-key \
    --description "Production API key for MyApp" \
    --secret-string "my-secret-api-key" \
    --kms-key-id alias/my-key

# Create a JSON secret (recommended for multiple values)
aws secretsmanager create-secret \
    --name prod/myapp/db-creds \
    --secret-string '{"username":"app_user","password":"s3cr3t","host":"db.example.com","port":"5432"}'

# Retrieve current version
aws secretsmanager get-secret-value --secret-id prod/myapp/db-creds

# Retrieve specific version
aws secretsmanager get-secret-value \
    --secret-id prod/myapp/db-creds \
    --version-stage AWSPREVIOUS

# Update a secret (creates new version, moves AWSCURRENT label)
aws secretsmanager put-secret-value \
    --secret-id prod/myapp/api-key \
    --secret-string "new-api-key-value"

# Add tags
aws secretsmanager tag-resource \
    --secret-id prod/myapp/api-key \
    --tags Key=Environment,Value=prod Key=Team,Value=platform
```

### Automatic Rotation

#### Managed Rotation (no Lambda)

Secrets owned by an AWS service, such as RDS master user secrets, support managed rotation: the service rotates them without a function in your account. Omit `--rotation-lambda-arn` for these.

```bash
aws secretsmanager rotate-secret \
    --secret-id <managed-secret-arn> \
    --rotation-rules ScheduleExpression="rate(10 days)"
```

Secrets you create yourself (for example application database users) need a Lambda rotation function:

```bash
aws secretsmanager rotate-secret \
    --secret-id prod/myapp/rds-creds \
    --rotation-lambda-arn arn:aws:lambda:us-east-1:123456789:function:SecretsManagerRDSPostgreSQLRotation \
    --rotation-rules AutomaticallyAfterDays=30
```

Schedules accept `cron()` or `rate()` expressions, as often as every four hours, with an optional `Duration` rotation window.

#### Lambda-Based Rotation

Custom rotation for non-RDS secrets:

```python
# Lambda handler structure (Python)
import boto3

def lambda_handler(event, context):
    arn = event['SecretId']
    token = event['ClientRequestToken']
    step = event['Step']
    
    client = boto3.client('secretsmanager')
    
    if step == 'createSecret':
        create_secret(client, arn, token)
    elif step == 'setSecret':
        set_secret(client, arn, token)
    elif step == 'testSecret':
        test_secret(client, arn, token)
    elif step == 'finishSecret':
        finish_secret(client, arn, token)

def create_secret(client, arn, token):
    # Generate new secret value and store as AWSPENDING
    new_password = generate_password()
    client.put_secret_value(
        SecretId=arn,
        ClientRequestToken=token,
        SecretString=new_password,
        VersionStages=['AWSPENDING']
    )

def set_secret(client, arn, token):
    # Apply new secret to the target service (e.g., update DB password)
    pending = client.get_secret_value(SecretId=arn, VersionStage='AWSPENDING')
    # ... update the database or service

def test_secret(client, arn, token):
    # Validate the new secret works
    pending = client.get_secret_value(SecretId=arn, VersionStage='AWSPENDING')
    # ... test connectivity with new credentials

def finish_secret(client, arn, token):
    # Move AWSPENDING to AWSCURRENT
    current = client.describe_secret(SecretId=arn)
    current_version = [v for v, stages in current['VersionIdsToStages'].items()
                       if 'AWSCURRENT' in stages][0]
    client.update_secret_version_stage(
        SecretId=arn,
        VersionStage='AWSCURRENT',
        MoveToVersionId=token,
        RemoveFromVersionId=current_version
    )
```

#### Lambda Rotation Function Resource Policy

The Lambda must allow Secrets Manager to invoke it:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {
      "Service": "secretsmanager.amazonaws.com"
    },
    "Action": "lambda:InvokeFunction",
    "Resource": "arn:aws:lambda:us-east-1:123456789:function:my-rotation-fn",
    "Condition": {
      "StringEquals": {
        "AWS:SourceAccount": "123456789"
      }
    }
  }]
}
```

### Multi-Region Replication

Secrets Manager can replicate secrets to other regions:

```bash
# Replicate secret to additional regions
aws secretsmanager replicate-secret-to-regions \
    --secret-id prod/myapp/db-creds \
    --add-replica-regions Region=eu-west-1 Region=ap-southeast-1

# List replicas
aws secretsmanager describe-secret --secret-id prod/myapp/db-creds \
    --query 'ReplicationStatus'

# Stop replication (and optionally delete replica)
aws secretsmanager remove-regions-from-replication \
    --secret-id prod/myapp/db-creds \
    --remove-replica-regions eu-west-1
```

**Important**: Each replica is re-encrypted under a KMS key in its own Region (`aws/secretsmanager` unless you name one). A cross-account replica needs a customer managed key whose policy allows the primary account `kms:Encrypt`.

### Resource-Based Policies

Allow cross-account access to a secret:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "AllowCrossAccountAccess",
    "Effect": "Allow",
    "Principal": {
      "AWS": "arn:aws:iam::987654321:role/app-role"
    },
    "Action": [
      "secretsmanager:GetSecretValue",
      "secretsmanager:DescribeSecret"
    ],
    "Resource": "*"
  }]
}
```

```bash
aws secretsmanager put-resource-policy \
    --secret-id prod/myapp/db-creds \
    --resource-policy file://policy.json
```

### ABAC with Tags

Use tags for attribute-based access control:

```json
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": "secretsmanager:GetSecretValue",
    "Resource": "*",
    "Condition": {
      "StringEquals": {
        "secretsmanager:ResourceTag/Team": "${aws:PrincipalTag/Team}"
      }
    }
  }]
}
```

---

## AWS KMS

### Key Types

| Type | Algorithm | Use Case |
|---|---|---|
| Symmetric (default) | AES-256-GCM | Envelope encryption, data encryption, SM, S3, EBS, RDS |
| RSA 2048/3072/4096 | RSA-OAEP, RSASSA-PSS, RSASSA-PKCS1-v1_5 | Asymmetric encrypt/decrypt, signing |
| ECC P-256/P-384/P-521/K-256, Ed25519 | ECDSA, EdDSA | Digital signing (code, documents) |
| HMAC (224/256/384/512) | HMAC-SHA2 | Verifiable message authentication |
| ML-DSA (`ML_DSA_44`/`65`/`87`) | `ML_DSA_SHAKE_256` | Post-quantum signing (`SIGN_VERIFY`) |
| ML-KEM (`ML_KEM_512`/`768`/`1024`) | `Encapsulate`/`Decapsulate` | Post-quantum key establishment (`ENCAPSULATE_DECAPSULATE`) |

### Key Categories

**AWS managed keys**: Created by AWS services on your behalf (e.g., `aws/secretsmanager`, `aws/s3`). No charge per key; per-request charges apply. You cannot manage key policy directly.

**Customer managed keys (CMK)**: You create and control. Full key policy control, rotation control, grants. $1/month/key + $0.03/10,000 requests.

Prices checked 2026-12-26 (AWS price list, us-east-1): https://aws.amazon.com/kms/pricing/

**AWS owned keys**: Used internally by AWS services; you cannot see or control them.

### Key Policies

Every KMS key has a resource-based policy. The default key policy grants the AWS account full access (enabling IAM policies to work):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "Enable IAM policies",
      "Effect": "Allow",
      "Principal": {"AWS": "arn:aws:iam::123456789:root"},
      "Action": "kms:*",
      "Resource": "*"
    },
    {
      "Sid": "Allow key administrators",
      "Effect": "Allow",
      "Principal": {"AWS": "arn:aws:iam::123456789:role/KeyAdminRole"},
      "Action": [
        "kms:Create*", "kms:Describe*", "kms:Enable*",
        "kms:List*", "kms:Put*", "kms:Update*",
        "kms:Revoke*", "kms:Disable*", "kms:Get*",
        "kms:Delete*", "kms:ScheduleKeyDeletion", "kms:CancelKeyDeletion"
      ],
      "Resource": "*"
    },
    {
      "Sid": "Allow key usage for services",
      "Effect": "Allow",
      "Principal": {"AWS": "arn:aws:iam::123456789:role/AppRole"},
      "Action": ["kms:GenerateDataKey", "kms:Decrypt"],
      "Resource": "*"
    }
  ]
}
```

### Key Operations

```bash
# Create a symmetric CMK
aws kms create-key \
    --description "Production secrets encryption key" \
    --key-usage ENCRYPT_DECRYPT \
    --key-spec SYMMETRIC_DEFAULT \
    --tags TagKey=Environment,TagValue=prod

# Create an alias
aws kms create-alias \
    --alias-name alias/prod-secrets \
    --target-key-id <key-id>

# Envelope encryption: generate data key
aws kms generate-data-key \
    --key-id alias/prod-secrets \
    --key-spec AES_256
# Returns: Plaintext (use immediately), CiphertextBlob (store with data)

# Decrypt data key (when reading encrypted data)
aws kms decrypt \
    --ciphertext-blob fileb://encrypted-dek.bin \
    --key-id alias/prod-secrets \
    --output text --query Plaintext | base64 --decode > dek.bin

# Direct encrypt/decrypt (small payloads only, < 4KB)
aws kms encrypt \
    --key-id alias/prod-secrets \
    --plaintext "my-secret" \
    --output text --query CiphertextBlob

aws kms decrypt \
    --ciphertext-blob fileb://ciphertext.bin \
    --output text --query Plaintext | base64 --decode
```

### Key Rotation

**Automatic rotation**: Optional for symmetric customer managed keys; the period defaults to 365 days and can be set from 90 to 2560 days (`--rotation-period-in-days`):

```bash
aws kms enable-key-rotation --key-id alias/prod-secrets

# Check rotation status
aws kms get-key-rotation-status --key-id alias/prod-secrets

# On-demand rotation (custom schedule or immediate rotation)
aws kms rotate-key-on-demand --key-id alias/prod-secrets
```

**Rotation behavior**: KMS keeps all previous key material for decryption. The backing key material changes; the key ID, ARN, and alias do not change. Existing ciphertexts remain decryptable.

### KMS Grants

Grants delegate specific key operations to a principal without modifying the key policy:

```bash
# Create a grant allowing a Lambda to use the key
aws kms create-grant \
    --key-id alias/prod-secrets \
    --grantee-principal arn:aws:iam::123456789:role/rotation-lambda-role \
    --operations GenerateDataKey Decrypt \
    --name "rotation-lambda-grant"

# List grants
aws kms list-grants --key-id alias/prod-secrets

# Retire a grant (by the grantee)
aws kms retire-grant --grant-token <token>

# Revoke a grant (by key admin)
aws kms revoke-grant --key-id alias/prod-secrets --grant-id <grant-id>
```

**Use grants when**: You need temporary or delegation access without modifying the key policy. Grants are ideal for: automated processes, cross-account key usage, Secrets Manager rotation Lambda.

### Multi-Region Keys

Replicate key material across regions for cross-region decryption (same key ID prefix, different ARN suffix):

```bash
# Create multi-region primary key
aws kms create-key \
    --description "Multi-region primary key" \
    --multi-region true

# Replicate to another region
aws kms replicate-key \
    --key-id arn:aws:kms:us-east-1:123456789:key/mrk-abc123 \
    --replica-region eu-west-1

# Multi-region keys have key ID starting with "mrk-"
# Primary: arn:aws:kms:us-east-1:123456789:key/mrk-abc123
# Replica: arn:aws:kms:eu-west-1:123456789:key/mrk-abc123
```

Secrets Manager replication does not require multi-Region keys, because each replica is encrypted under a key in its own Region. Use them when applications themselves must decrypt the same ciphertext in several Regions.

---

## Secrets Manager vs. Parameter Store

| Feature | Secrets Manager | SSM Parameter Store |
|---|---|---|
| Cost | $0.40/secret/month + $0.05/10k API | Standard parameters free; Advanced parameters billed (see SSM pricing) |
| Automatic rotation | Yes (native + Lambda) | No (manual or custom Lambda) |
| Cross-region replication | Yes (native) | No (manual copy) |
| Secret size | 65,536 bytes | 4KB (Standard), 8KB (Advanced) |
| Resource policies | Yes | No |
| Use when | Database creds, API keys needing rotation | Config values, feature flags, ARNs |
| Encryption | KMS (mandatory) | KMS (SecureString), plaintext option |

Prices checked 2026-12-26 (AWS price list, us-east-1): https://aws.amazon.com/secrets-manager/pricing/

For pure configuration that does not require rotation, SSM Parameter Store is more cost-effective. For credentials and secrets requiring lifecycle management, Secrets Manager is appropriate.

## Official Vendor Sources
Cite and fetch only these domains for AWS Secrets Manager and KMS; anything else needs owner vetting.
- Vendor: Amazon Web Services
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`, `github.com/aws`
- Key pages: https://docs.aws.amazon.com/secretsmanager/latest/userguide/security-encryption.html, https://docs.aws.amazon.com/secretsmanager/latest/userguide/pqtls.html, https://docs.aws.amazon.com/kms/latest/developerguide/pqtls.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, KMS, ACM, and Secrets Manager endpoints accept hybrid `X25519MLKEM768` TLS (AWS scheduled pre-standard Kyber for removal in 2026). KMS has ML-DSA signing keys and ML-KEM keys. Whether a call is PQ-protected depends on the client: the Workload Credentials Provider 2.0.0+, Lambda extension v19+, CSI provider 2.0.0+, AWS CLI 2.34.54+ on Linux, and the Go, Rust, Node, and Kotlin SDKs on current runtimes prefer it by default. Java CRT before 2.35.11, Python, PHP, and Ruby depend on version and OpenSSL 3.5+.

- Always verify with CloudTrail `tlsDetails.keyExchange` (`X25519MLKEM768`) rather than assuming. An old SDK or OpenSSL silently negotiates classical key exchange, and secrets in transit are harvest-now-decrypt-later exposed.
- Always protect data with symmetric KMS keys (AES-256-GCM is quantum-resistant). Never use RSA `ENCRYPT_DECRYPT` or ECDH `KEY_AGREEMENT` keys for long-lived confidentiality.
- Use `ML_DSA_65`/`ML_DSA_87` KMS keys for new long-lived signatures (firmware, release artifacts). Use `EXTERNAL_MU` for messages over 4 KB.
- Never pin TLS group lists in clients (Go `CurvePreferences`, OpenSSL `Groups`) without `X25519MLKEM768`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources. Read `references/pqc-security.md` for the per-SDK version matrix, KMS ML-DSA/ML-KEM CLI, CloudWatch alarm for non-PQ calls, and gaps.

## Reference Files

- `references/architecture.md` — SM rotation Lambda internals (4-step contract), versioning mechanics, replication architecture, KMS key hierarchy, grants vs. key policies, envelope encryption implementation, multi-region key architecture.
- `references/pqc-security.md` — Post-quantum exposure inventory, hybrid PQ TLS endpoint and SDK/client version matrix, KMS ML-DSA and ML-KEM keys, CloudTrail verification, interim hardening.
- `references/encryption.md` — Storage and transport encryption, post-quantum status, actions and vendor sources.
