# Falco Plugin Examples: AWS CloudTrail and Kubernetes Audit

### AWS CloudTrail Plugin

Detects threats in AWS CloudTrail logs:

**Setup:**
```yaml
# falco.yaml
plugins:
  - name: cloudtrail
    library_path: libcloudtrail.so
    init_config: '{"sqsDelete": true, "useS3SNS": false}'
    open_params: "sqs://my-cloudtrail-queue"   # or s3://bucket/prefix, or a file path
  - name: json
    library_path: libjson.so

load_plugins: [cloudtrail, json]

rules_files:
  - /etc/falco/aws_cloudtrail_rules.yaml
```
The SQS queue receives the SNS notifications CloudTrail publishes for new log files in S3. Set `driver.enabled=false` in the Helm chart for a plugin-only deployment.

**CloudTrail rule fields:**
```yaml
ct.id                  # CloudTrail event ID
ct.name                # API call name (e.g., "ConsoleLogin", "CreateUser")
ct.error               # Error code (absent when the call succeeded)
ct.user                # user making the call
ct.user.identitytype   # IAMUser, AssumedRole, Root, AWSService, etc.
ct.user.accountid      # account ID of the caller
ct.user.arn            # ARN of the caller
ct.region              # AWS region
ct.srcip               # source IP of the API call
ct.useragent           # user agent
ct.request             # all request parameters (specific ones: ct.request.username, ct.request.groupname, ...)
ct.response            # all response elements
```

**Example CloudTrail rules:**
```yaml
- rule: Disable CloudTrail Logging
  desc: An IAM entity disabled CloudTrail logging — possible defense evasion
  condition: >
    ct.name = "StopLogging"
    and not ct.user.identitytype = "AWSService"
  output: >
    CloudTrail logging disabled
    (user=%ct.user src=%ct.srcip region=%ct.region)
  priority: CRITICAL
  source: aws_cloudtrail

- rule: Create IAM User
  desc: A new IAM user was created
  condition: >
    ct.name = "CreateUser"
    and not ct.error exists     # successful call only
    and not ct.user.identitytype = "AWSService"
  output: >
    IAM user created
    (creator=%ct.user new_user=%ct.request.username region=%ct.region)
  priority: NOTICE
  source: aws_cloudtrail

- rule: Root Account Activity
  desc: The root account was used — should never happen in well-governed environments
  condition: >
    ct.user.identitytype = "Root"
    and not ct.name startswith "STS"
  output: >
    Root account activity detected
    (action=%ct.name src=%ct.srcip region=%ct.region)
  priority: CRITICAL
  source: aws_cloudtrail
```

### Kubernetes Audit Plugin

For analyzing Kubernetes API server audit logs:

```yaml
- rule: Exec in Production Namespace
  desc: kubectl exec or attach used in production namespace
  condition: >
    ka.verb in (create)
    and ka.target.subresource in (exec, attach)
    and ka.target.namespace = "production"
    and not ka.user.name in (allowed_kubectl_exec_users)
  output: >
    kubectl exec in production
    (user=%ka.user.name pod=%ka.target.name ns=%ka.target.namespace)
  priority: WARNING
  source: k8s_audit
```

Sources: https://github.com/falcosecurity/plugins/tree/main/plugins/cloudtrail, https://github.com/falcosecurity/plugins/tree/main/plugins/k8saudit
