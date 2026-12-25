---
name: cloudformation
description: "Covers AWS CloudFormation: templates (JSON/YAML), stacks, change sets, nested stacks, StackSets, intrinsic functions, custom resources, drift detection, and CDK integration. WHEN: \"CloudFormation\", \"CFN\", \"CloudFormation template\", \"CFN stack\", \"StackSet\", \"change set\", \"CloudFormation drift\", \"cfn-lint\", \"AWS CDK\", \"SAM template\"."
license: MIT
---

# AWS CloudFormation Expert

This skill covers AWS CloudFormation, Amazon's native infrastructure as code service. CloudFormation uses declarative JSON or YAML templates to provision and manage AWS resources as stacks. It is a managed service with no versioning — AWS continuously ships updates.

For foundational IaC concepts (state, drift, idempotency), refer to the parent IaC agent.

## How to Approach Tasks

1. **Classify** the request:
   - **Troubleshooting** -- Load `references/diagnostics.md` for stack failures, rollback issues, and resource errors
   - **Architecture** -- Load `references/architecture.md` for stack lifecycle, change set mechanics, and StackSets
   - **Best practices** -- Load `references/best-practices.md` for template design, security, and organizational patterns

2. **Load context** -- Read the relevant reference file.

3. **Recommend** -- Provide CloudFormation YAML templates with explanations.

## Core Concepts

### Template Structure

```yaml
AWSTemplateFormatVersion: '2010-09-09'
Description: 'Production web application infrastructure'

Parameters:
  Environment:
    Type: String
    AllowedValues: [dev, staging, production]
    Default: dev
  InstanceType:
    Type: String
    Default: t3.micro

Conditions:
  IsProd: !Equals [!Ref Environment, production]

Mappings:
  RegionAMI:
    us-east-1:
      HVM64: ami-0c55b159cbfafe1f0
    us-west-2:
      HVM64: ami-0a54c984b9f908c81

Resources:
  WebServer:
    Type: AWS::EC2::Instance
    Properties:
      InstanceType: !Ref InstanceType
      ImageId: !FindInMap [RegionAMI, !Ref 'AWS::Region', HVM64]
      SecurityGroupIds:
        - !Ref WebSecurityGroup
      Tags:
        - Key: Name
          Value: !Sub '${Environment}-web-server'

  WebSecurityGroup:
    Type: AWS::EC2::SecurityGroup
    Properties:
      GroupDescription: Web server security group
      SecurityGroupIngress:
        - IpProtocol: tcp
          FromPort: 443
          ToPort: 443
          CidrIp: 0.0.0.0/0

Outputs:
  InstanceId:
    Value: !Ref WebServer
    Export:
      Name: !Sub '${Environment}-WebServerInstanceId'
  PublicIP:
    Value: !GetAtt WebServer.PublicIp
    Condition: IsProd
```

### Intrinsic Functions

| Function | Purpose | Example |
|---|---|---|
| `!Ref` | Reference parameter or resource | `!Ref MyBucket` → bucket name |
| `!GetAtt` | Get resource attribute | `!GetAtt MyBucket.Arn` |
| `!Sub` | String substitution | `!Sub '${AWS::StackName}-bucket'` |
| `!Join` | Join strings | `!Join ['-', [!Ref Env, web]]` |
| `!Select` | Select from list | `!Select [0, !GetAZs '']` |
| `!Split` | Split string | `!Split [',', !Ref SubnetList]` |
| `!If` | Conditional value | `!If [IsProd, t3.large, t3.micro]` |
| `!Equals` | Equality test | `!Equals [!Ref Env, prod]` |
| `!FindInMap` | Lookup from mappings | `!FindInMap [RegionAMI, !Ref 'AWS::Region', HVM64]` |
| `!ImportValue` | Cross-stack reference | `!ImportValue prod-VpcId` |
| `!GetAZs` | Get availability zones | `!GetAZs ''` |
| `!Cidr` | Generate CIDR ranges | `!Cidr [!Ref VpcCidr, 4, 8]` |

### Stack Operations

```bash
# Create stack
aws cloudformation create-stack \
  --stack-name my-app \
  --template-body file://template.yaml \
  --parameters ParameterKey=Environment,ParameterValue=production \
  --capabilities CAPABILITY_IAM

# Update via change set (safe preview)
aws cloudformation create-change-set \
  --stack-name my-app \
  --change-set-name update-v2 \
  --template-body file://template.yaml \
  --parameters ParameterKey=Environment,UsePreviousValue=true

aws cloudformation describe-change-set \
  --stack-name my-app \
  --change-set-name update-v2

aws cloudformation execute-change-set \
  --stack-name my-app \
  --change-set-name update-v2

# Delete stack
aws cloudformation delete-stack --stack-name my-app

# Drift detection
aws cloudformation detect-stack-drift --stack-name my-app
aws cloudformation describe-stack-drift-detection-status --stack-drift-detection-id <id>
```

### Nested Stacks

```yaml
Resources:
  NetworkStack:
    Type: AWS::CloudFormation::Stack
    Properties:
      TemplateURL: https://s3.amazonaws.com/mybucket/network.yaml
      Parameters:
        VpcCidr: 10.0.0.0/16

  AppStack:
    Type: AWS::CloudFormation::Stack
    DependsOn: NetworkStack
    Properties:
      TemplateURL: https://s3.amazonaws.com/mybucket/app.yaml
      Parameters:
        VpcId: !GetAtt NetworkStack.Outputs.VpcId
```

### StackSets (Multi-Account/Region)

```bash
# Deploy to multiple accounts and regions
aws cloudformation create-stack-set \
  --stack-set-name security-baseline \
  --template-body file://baseline.yaml \
  --permission-model SERVICE_MANAGED \
  --auto-deployment Enabled=true

aws cloudformation create-stack-instances \
  --stack-set-name security-baseline \
  --deployment-targets OrganizationalUnitIds=ou-xxxx \
  --regions us-east-1 us-west-2 eu-west-1
```

### Custom Resources

For resources CloudFormation doesn't natively support:

```yaml
Resources:
  CustomDNSRecord:
    Type: Custom::DNSRecord
    Properties:
      ServiceToken: !GetAtt DNSLambda.Arn
      Domain: example.com
      RecordType: A
      Value: 1.2.3.4

  DNSLambda:
    Type: AWS::Lambda::Function
    Properties:
      Runtime: python3.14
      Handler: index.handler
      Role: !GetAtt DNSLambdaRole.Arn   # IAM role declared elsewhere in the template
      Code:
        ZipFile: |
          import cfnresponse
          def handler(event, context):
              # Handle Create, Update, Delete
              cfnresponse.send(event, context, cfnresponse.SUCCESS, {})
```

## Resource Policies

```yaml
Resources:
  ProductionDB:
    Type: AWS::RDS::DBInstance
    DeletionPolicy: Retain          # Don't delete on stack delete
    UpdateReplacePolicy: Snapshot   # Snapshot before replacement
    Properties:
      DBInstanceClass: db.r6g.xlarge
      Engine: postgres
```

| Policy | Effect |
|---|---|
| `DeletionPolicy: Retain` | Keep resource when stack is deleted |
| `DeletionPolicy: Snapshot` | Create snapshot before deletion (RDS, EBS volumes, ElastiCache, Neptune, DocumentDB, Redshift) |
| `DeletionPolicy: Delete` | Delete resource (default, except `AWS::RDS::DBCluster` and `DBInstance` without `DBClusterIdentifier`, which default to `Snapshot`) |
| `DeletionPolicy: RetainExceptOnCreate` | `Retain`, but delete if the operation that created it rolls back |
| `UpdateReplacePolicy: Retain` | Keep old resource during replacement |

## Current Capabilities

| Capability | Since | How |
|---|---|---|
| Express mode: completes a resource when the API call succeeds, without waiting for stabilization | June 2026 | `--deployment-config '{"mode": "EXPRESS"}'`, `cdk deploy --express`, `sam deploy --express` |
| Pre-deployment validation (on by default) | June 2026 | Fails early on property errors and name conflicts; `--disable-validation` turns it off |
| Drift-aware change sets | November 2025 | `create-change-set --deployment-mode REVERT_DRIFT` |
| Stack refactoring (move resources between stacks) | February 2025 | `create-stack-refactor`, then `execute-stack-refactor` |
| Hooks: Guard, Lambda, and Control Catalog proactive controls | 2024-2025 | Block or warn on noncompliant operations before provisioning |
| Force delete a stuck stack | May 2024 | `delete-stack --deletion-mode FORCE_DELETE_STACK` (from `DELETE_FAILED`) |
| IaC generator (template from existing resources) | February 2024 | Console or API resource scan |
| Language extensions | - | `Transform: AWS::LanguageExtensions` adds `Fn::ForEach`, `Fn::Length`, `Fn::ToJsonString` |

Express mode disables rollback by default and resources may still be settling when the operation returns. Use it for development iteration, not for production deployments that must confirm stabilization. It is not supported for StackSets.

## Key Quotas

| Item | Limit |
|---|---|
| Resources per template | 500 |
| Parameters / outputs / mappings per template | 200 each |
| Template body in the request / in S3 | 51,200 bytes / 1 MB |
| Dynamic references per template | 60 |
| Stack sets per administrator account / instances per stack set | 1,000 / 100,000 |

## Official Vendor Sources
Cite and fetch only these domains for AWS CloudFormation; anything else needs owner vetting.
- Vendor: Amazon Web Services (AWS)
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`
- Key pages: https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cloudformation-limits.html, https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/cloudformation-express-mode.html, https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/drift-aware-change-sets.html, https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/stack-refactoring.html, https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-kms-key.html, https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, CloudFormation itself is an AWS-managed service: its API endpoint and the CLI/SDK you call it from decide PQC (the AWS CLI v2 and SDKs prefer hybrid ML-KEM from the versions listed in the AWS SDK PQ TLS guide). The bigger lever is what your templates declare, because PQ is opt-in on most resources.

- Always select a PQ TLS policy on listeners you create (`AWS::ElasticLoadBalancingV2::Listener` `SslPolicy: ELBSecurityPolicy-TLS13-*-PQ-2025-09` variants); the default policy is classical.
- AWS KMS offers ML-DSA signing keys; declare them via `AWS::KMS::Key` `KeySpec` [UNVERIFIED: CloudFormation support for the ML-DSA key specs] for new signing use cases where consumers support them; keep symmetric KMS keys for encryption (not a quantum priority).
- Never put secrets in template parameters or outputs; resolve them with dynamic references (`{{resolve:secretsmanager:...}}`) so they are fetched over AWS endpoints that accept hybrid ML-KEM.
- See the `aws` skill in the cloud-platforms plugin for service-by-service PQ status.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` — Stack lifecycle, change set mechanics, StackSets, CloudFormation Registry, resource providers, macros and transforms
- `references/best-practices.md` — Template design, parameter constraints, cross-stack references, CI/CD integration, cost estimation, CDK vs raw templates
- `references/diagnostics.md` — Stack failures, rollback debugging, resource creation errors, drift detection, circular dependency resolution
- `references/encryption.md` — Storage (secrets at rest) and transport encryption, post-quantum status, actions, vendor sources
