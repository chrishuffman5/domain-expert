---
name: aws-sqs-sns
description: "Expert coverage of AWS SQS and SNS managed messaging services: standard and FIFO queues, visibility timeout, dead-letter queues, SNS fan-out, message filtering, Lambda integration, and operational management. Use for \"SQS\", \"SNS\", \"Amazon SQS\", \"Amazon SNS\", \"FIFO queue\", \"standard queue\", \"message group\", \"MessageGroupId\", \"MessageDeduplicationId\", \"visibility timeout\", \"dead letter queue SQS\", \"DLQ SQS\", \"redrive policy\", \"SNS topic\", \"SNS subscription\", \"SNS filter\", \"filter policy\", \"fan-out SQS\", \"Lambda SQS\", \"Event Source Mapping\", \"SQS long polling\", \"batch item failures\", \"SQS Extended Client\", \"aws sqs\", \"aws sns\". Do NOT use for general AWS architecture, IAM, or non-messaging service provisioning -- that's the `cloud-platforms` plugin."
license: MIT
---

# AWS SQS/SNS

This skill covers Amazon SQS (Simple Queue Service) and Amazon SNS (Simple Notification Service), including:

- SQS Standard queues (at-least-once, best-effort ordering, unlimited throughput)
- SQS FIFO queues (exactly-once, strict ordering per message group, high-throughput mode)
- Visibility timeout, long polling, message retention, delay queues
- Dead-letter queues (redrive policy, message move tasks, DLQ redrive)
- SNS Standard and FIFO topics (fan-out to SQS, Lambda, HTTP, email, SMS)
- SNS message filtering (subscription filter policies on attributes and body)
- Lambda Event Source Mapping (batch processing, partial batch responses)
- Server-side encryption (SSE-SQS, SSE-KMS)
- Resource policies, cross-account access, VPC endpoints
- CloudFormation/Terraform IaC patterns
- CloudWatch monitoring and alerting

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture / design** -- Load `references/architecture.md` for queue types, SNS topics, fan-out, FIFO semantics, DLQ
   - **Best practices** -- Load `references/best-practices.md` for Lambda integration, FIFO throughput, filtering, IaC patterns
   - **Troubleshooting** -- Load `references/diagnostics.md` for visibility timeout issues, DLQ analysis, FIFO throughput, Lambda failures

2. **Gather context** -- Standard vs FIFO, Lambda vs EC2 consumers, encryption requirements, cross-account needs

3. **Recommend** -- Provide actionable guidance with AWS CLI commands, CloudFormation snippets, and SDK code.

## Core Architecture

### SQS Standard
At-least-once delivery. Best-effort ordering. Unlimited throughput. Messages up to 1 MiB. About 120,000 in-flight messages. Set `MessageGroupId` on sends to turn on fair queues, which stop one noisy tenant from delaying the others (no ordering is implied). Use when order and exactly-once are not required.

### SQS FIFO
Exactly-once processing via MessageDeduplicationId (5-minute window). Strict FIFO within MessageGroupId. Name must end with `.fifo`. Default: 300 msg/s without batching, 3,000 with batching. High-throughput mode: 2,400 to 70,000 transactions/s per API action depending on the Region, ten times that with batching.

### SNS Standard Topics
Push-based pub/sub. Fan-out to SQS, Lambda, HTTP, email, SMS, Firehose. At-least-once delivery. Messages up to 256 KiB, or 1 MiB if you raise the topic's `MaximumMessageSize`.

### SNS FIFO Topics
Strict ordering and deduplication when delivering to SQS FIFO queues. SQS standard queues can also subscribe, with best-effort ordering and at-least-once delivery. MessageGroupId propagated. Supports message archiving and replay for up to 365 days.

### Fan-Out Pattern
```
Producer --> SNS Topic --> SQS Queue A --> Consumer A
                       --> SQS Queue B --> Consumer B
                       --> SQS Queue C --> Consumer C
```

## Anti-Patterns

| Anti-Pattern | Why It Fails | Instead |
|---|---|---|
| Short polling (`WaitTimeSeconds=0`) | Empty responses, higher cost, higher latency | Always use long polling (20 seconds) |
| Not deleting messages after processing | Messages reappear after visibility timeout | Delete immediately after successful processing |
| Single MessageGroupId for all FIFO messages | All messages serialized; no parallelism | Use many distinct group IDs (e.g., per entity) |
| DLQ retention shorter than source | Messages expire before investigation | DLQ retention >= source retention |
| Ignoring partial batch failures (Lambda) | Entire batch retried including successes | Enable `ReportBatchItemFailures` |
| Visibility timeout < 6x Lambda timeout | Message reappears before Lambda finishes | Set visibility timeout >= 6x Lambda timeout |

## Official Vendor Sources
Cite and fetch only these domains for Amazon SQS and SNS; anything else needs owner vetting.
- Vendor: Amazon Web Services
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`
- Key pages: https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-server-side-encryption.html, https://docs.aws.amazon.com/sns/latest/dg/sns-data-encryption.html, https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html

## Post-Quantum Cryptography (PQC)

As of 2026-12, AWS has not documented hybrid ML-KEM TLS on SQS/SNS endpoints [UNVERIFIED]. AWS documents it for KMS, ACM and Secrets Manager. PQ TLS is decided by the AWS endpoint and by your SDK/CLI version.

- **Always run an SDK/CLI version from the AWS PQ TLS table** (https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html). This matters most for SSE-KMS queues/topics, whose key operations go to KMS.
- **Verify, don't assume**: `openssl s_client -connect sqs.<region>.amazonaws.com:443 -tls1_3 -groups X25519MLKEM768`.
- **Never treat SNS HTTPS subscriptions as covered.** The delivery leg is decided by the subscriber's endpoint TLS.
- SSE uses AES-256 data keys (not quantum-weak). Message-signature verification for SNS uses RSA certificates (forgery-later only).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Standard/FIFO queues, visibility timeout, DLQ/redrive, SNS topics, subscriptions, filtering, FIFO topics, encryption, resource policies
- `references/best-practices.md` -- Long polling, FIFO throughput, Lambda integration, CloudFormation/Terraform patterns, SNS filtering, cost optimization
- `references/diagnostics.md` -- Visibility timeout issues, DLQ analysis, FIFO deduplication, Lambda ESM failures, CloudWatch metrics, throughput troubleshooting
- `references/encryption.md` -- Storage (at-rest) and transport encryption baseline, post-quantum status, actions, vendor sources

## Cross-References

- The `overview` skill -- cross-broker comparisons and event-driven architecture design

## Diagnostic Scripts

Ready-made AWS CLI v2 audits (read-only IAM) in `scripts/`, numbered by investigation order.

- `scripts/01-queue-depth-audit.sh` -- Depth/in-flight across all queues with DLQ-buildup flags
- `scripts/02-redrive-config-audit.sh` -- Queues without DLQs and maxReceiveCount sanity
