# AWS SQS/SNS Architecture Reference

## SQS Standard Queues

- At-least-once delivery (occasional duplicates)
- Best-effort ordering (generally FIFO, not guaranteed)
- Nearly unlimited throughput
- About 120,000 in-flight messages (increase on request). At the limit, short polling returns `OverLimit`; long polling returns no error
- Message retention: 60 seconds to 14 days (default 4 days)
- Max message size: 1 MiB (1,048,576 bytes), billed per 64 KB chunk. Use the Extended Client Library for larger payloads

### Fair Queues
Set `MessageGroupId` on messages sent to a standard queue, using a tenant or customer ID. SQS then keeps a tenant with a large backlog from raising the wait time of the others. It adds no ordering or throughput limit and needs no consumer change. Source: https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/sqs-fair-queues.html

## SQS FIFO Queues

- Exactly-once processing via deduplication
- Strict FIFO within each MessageGroupId
- Queue name must end with `.fifo`
- Default: 300 msg/s (send/receive/delete) without batching, 3,000 with batching (batch of 10)
- High-throughput mode, per API action without batching (ten times more messages with batches of 10):

| Region | Transactions/s |
|---|---|
| us-east-1, us-west-2, eu-west-1 | 70,000 |
| us-east-2, eu-central-1 | 19,000 |
| ap-south-1, ap-southeast-1, ap-southeast-2, ap-northeast-1, eu-south-2 | 9,000 |
| eu-west-2, sa-east-1 | 4,500 |
| All others | 2,400 |

- 120,000 in-flight messages (increase on request)
- Quotas change; check https://docs.aws.amazon.com/AWSSimpleQueueService/latest/SQSDeveloperGuide/quotas-messages.html

### MessageGroupId
Mandatory for FIFO. Same group ID = strict order, one-at-a-time processing. Different groups process in parallel. Key throughput lever: use many distinct group IDs.

### Deduplication
- **Content-based** (`ContentBasedDeduplication: true`): SHA-256 of message body
- **Explicit** `MessageDeduplicationId`: caller-provided unique token
- 5-minute deduplication window

## Visibility Timeout

When consumer receives a message, it becomes invisible for the visibility timeout duration.

| Setting | Value |
|---|---|
| Default | 30 seconds |
| Minimum | 0 seconds |
| Maximum | 12 hours |

If consumer does not delete before timeout, message reappears. Extend with `ChangeMessageVisibility`. 12-hour absolute cap from first receipt.

## Dead-Letter Queues

```json
{
  "deadLetterTargetArn": "arn:aws:sqs:...:MyQueue-DLQ",
  "maxReceiveCount": 5
}
```

- FIFO queue DLQ must also be FIFO
- Standard queue DLQ must also be standard
- Same account and region
- Standard: enqueue timestamp preserved. FIFO: timestamp resets on move.
- Set DLQ retention longer than source retention

### DLQ Redrive
```bash
aws sqs start-message-move-task \
  --source-arn arn:aws:sqs:...:MyQueue-DLQ \
  --destination-arn arn:aws:sqs:...:MyQueue
```

Limits: works only for DLQs of SQS queues, not for SNS subscription or Lambda DLQs. One active task per queue, 36 hours maximum, up to 500 messages/s if you set a rate. FIFO DLQs redrive to FIFO queues.

### Redrive Allow Policy
```json
{"redrivePermission": "byQueue", "sourceQueueArns": ["arn:..."]}
```

## Long Polling vs Short Polling

**Long polling (recommended):** `WaitTimeSeconds=1-20`. Queries all servers. Reduces empty responses, lowers cost.

**Short polling (default):** `WaitTimeSeconds=0`. May return empty even when messages exist.

```bash
aws sqs set-queue-attributes --queue-url ... \
  --attributes '{"ReceiveMessageWaitTimeSeconds":"20"}'
```

## SNS Topics

### Standard Topics
High throughput. At-least-once delivery. Best-effort ordering. Fan-out to SQS, Lambda, HTTP/S, email, SMS, Firehose.

### FIFO Topics
Name must end with `.fifo`. SQS FIFO queues get strict ordering and deduplication. SQS standard queues can subscribe too, with best-effort ordering and at-least-once delivery. Up to 100 subscriptions per topic.

- **Throughput:** 3,000 messages/s per topic by default. Set `FifoThroughputScope=MessageGroup` for up to the account quota (30,000/s in us-east-1, 9,000/s in us-west-2 and eu-west-1, 3,000/s elsewhere), at 300/s per message group.
- **Archiving and replay:** the topic keeps messages for up to 365 days, and a subscription replays them through `ReplayPolicy`. FIFO topics only.

### Message Size
The default limit is 256 KiB. Set the topic attribute `MaximumMessageSize` to allow up to 1 MiB (since 2026-09). Topics above 256 KiB accept only SQS, Lambda and Firehose subscriptions, up to 100 per topic. Source: https://docs.aws.amazon.com/sns/latest/dg/large-message-payloads.html

### Subscriptions
Require confirmation (except SQS and Lambda which auto-confirm). Raw message delivery available for SQS and HTTP/S.

## SNS Message Filtering

Filter policies on subscription attributes or body:

```json
{
  "event_type": ["order_placed", "order_updated"],
  "amount": [{"numeric": [">=", 100]}],
  "region": [{"prefix": "us-"}],
  "status": [{"anything-but": ["cancelled"]}]
}
```

- Multiple conditions = AND. Multiple values per key = OR.
- Limits: 5 keys and 150 value combinations per policy, 256 KB policy size, 200 policies per topic, 10,000 per account.
- Changes take up to 15 minutes to propagate.
- Filter policy scope: `MessageAttributes` (default) or `MessageBody`.

## SNS Delivery Retry

**AWS-managed endpoints (SQS, Lambda):** 100,015 attempts over 23 days.
**HTTP/HTTPS:** 50 attempts over 6 hours (customizable backoff).

### SNS DLQ
Configured per subscription (not per topic):
```bash
aws sns set-subscription-attributes --subscription-arn ... \
  --attribute-name RedrivePolicy \
  --attribute-value '{"deadLetterTargetArn":"arn:aws:sqs:...:MyDLQ"}'
```

## Encryption

**SSE-SQS:** AWS-managed keys. Free. Default for new queues.
**SSE-KMS:** Customer-managed keys. Audit via CloudTrail. `KmsDataKeyReusePeriodSeconds`: 60-86,400s (default 300s).

## Resource Policies

Required for cross-account access and SNS-to-SQS integration:
```json
{
  "Effect": "Allow",
  "Principal": {"Service": "sns.amazonaws.com"},
  "Action": "sqs:SendMessage",
  "Resource": "arn:aws:sqs:...:MyQueue",
  "Condition": {"ArnEquals": {"aws:SourceArn": "arn:aws:sns:...:MyTopic"}}
}
```

## Message Attributes

Up to 100 metadata attributes per SQS message. Types: String, Number, Binary. Used for SNS filter policy matching.

## Delay Queues

Queue-level delay: `DelaySeconds` (0-900s). Per-message delay: `DelaySeconds` in `SendMessage` (not supported on FIFO).

## Extended Client Library

For payloads above 1 MiB, up to 2 GB. Stores the payload in S3; the SQS message holds a pointer. Available for Java and Python, synchronous clients only. Check the offload threshold your library version uses: it may still be 256 KB.
