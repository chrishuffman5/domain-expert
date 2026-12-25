# GCP Pub/Sub Architecture Reference

## Topics

Named resource for publishing. Key properties:
- **Message retention:** 10 min to 31 days (default: none -- retained only until all subscriptions ack)
- **Message ordering:** Not a topic setting. Publishers set an ordering key, and each subscription turns ordering on at creation (immutable).
- **Schema:** Optional Avro or Protocol Buffers. Non-conforming messages rejected at publish.
- **CMEK:** Customer-managed encryption keys per topic.

```bash
gcloud pubsub topics create orders-topic
gcloud pubsub topics publish orders-topic --message=m1 --ordering-key=order-123
gcloud pubsub topics create events --message-retention-duration=7d
gcloud pubsub topics create typed-events --schema=event-schema --message-encoding=json
```

**Import topics** pull data in from Amazon Kinesis Data Streams, Amazon MSK, Azure Event Hubs, Confluent Cloud or Cloud Storage without a separate pipeline.

**Limits:** 10 MB per message, 100 attributes per message, 10,000 topics and 10,000 subscriptions per project (https://docs.cloud.google.com/pubsub/quotas).

## Single Message Transforms

Change, filter or redact messages inside Pub/Sub, on a topic or a subscription. Up to 5 per resource. Types: JavaScript user-defined functions and AI inference. Pass them with `--message-transforms-file`. Use one when a subscription filter is not enough, for example to filter on the message body. Source: https://docs.cloud.google.com/pubsub/docs/smts/smts-overview

## Subscription Types

Every subscription expires after 31 days of inactivity unless you create it with `--expiration-period=never`.

### Pull Subscriptions
Client requests messages (poll model). Streaming pull for lowest latency (bidirectional gRPC). Multiple subscribers compete (each message to one subscriber). Supports exactly-once delivery.

```bash
gcloud pubsub subscriptions create my-sub --topic=my-topic --ack-deadline=120
gcloud pubsub subscriptions pull my-sub --auto-ack --limit=10
```

### Push Subscriptions
HTTP POST to HTTPS endpoint. Auto flow control (server slows on errors). Auth via signed JWT. Best for serverless (Cloud Run, Functions).

```bash
gcloud pubsub subscriptions create push-sub --topic=my-topic \
  --push-endpoint=https://my-service.run.app/handler \
  --push-auth-service-account=sa@project.iam.gserviceaccount.com
```

### BigQuery Subscriptions
Direct export to BigQuery table via Storage Write API. No subscriber process needed. Supports CDC and Single Message Transforms. At-least-once (dedup in BigQuery required).

```bash
gcloud pubsub subscriptions create bq-sub --topic=my-topic \
  --bigquery-table=project:dataset.table
```

### Cloud Storage Subscriptions
Batch messages into GCS objects. Configurable by size or time. Text or Avro format.

```bash
gcloud pubsub subscriptions create gcs-sub --topic=my-topic \
  --cloud-storage-bucket=my-bucket --cloud-storage-max-duration=300s
```

### Bigtable Subscriptions (Preview)
Direct export to an existing Bigtable table, which must have a column family named `data`, through a single-cluster app profile. Source: https://docs.cloud.google.com/pubsub/docs/create-bigtable-subscription

## Ordering Keys

Publishers attach ordering key (up to 1 KB). Same key = delivered in publish order. Different keys = parallel. Strictly regional.

**Throughput limit:** 1 MBps per ordering key. Overall topic throughput not limited by ordering.

**Redelivery with ordering:** When a message is redelivered, all subsequent messages for that key are also redelivered, even ones already acknowledged (maintains order integrity).

**Hot keys:** One key receiving messages faster than subscriber can process. Mitigate with high-cardinality keys.

```bash
gcloud pubsub subscriptions create ordered-sub --topic=orders-topic --enable-message-ordering
```

## Exactly-Once Delivery

Pull subscriptions only (not push or export). Subscribers determine ack success. No redelivery after successful ack. Requires same-region clients.

**Trade-offs:** Higher latency than standard. Combined with ordering, a client is limited to the order of thousands of messages per second.

```bash
gcloud pubsub subscriptions create eo-sub --topic=my-topic --enable-exactly-once-delivery
```

## Dead-Letter Topics

Messages forwarded after max delivery attempts (5-100, default 5). Best-effort delivery count tracking.

```bash
gcloud pubsub topics create dlq-topic
gcloud pubsub subscriptions create my-sub --topic=my-topic \
  --dead-letter-topic=dlq-topic --max-delivery-attempts=10

# IAM for Pub/Sub service account
PUBSUB_SA="service-PROJECT_NUM@gcp-sa-pubsub.iam.gserviceaccount.com"
gcloud pubsub topics add-iam-policy-binding dlq-topic \
  --member="serviceAccount:$PUBSUB_SA" --role="roles/pubsub.publisher"
gcloud pubsub subscriptions add-iam-policy-binding my-sub \
  --member="serviceAccount:$PUBSUB_SA" --role="roles/pubsub.subscriber"
```

## Message Filtering

Immutable attribute-based filters on subscriptions:
```
attributes.priority = "high"
attributes.region = "us-east1" AND attributes.tier = "premium"
NOT attributes:debug
hasPrefix(attributes.source, "api-")
```

Max 256 bytes. Applied to attributes only (not body). Case-sensitive.

```bash
gcloud pubsub subscriptions create filtered-sub --topic=my-topic \
  --message-filter='attributes.priority = "high"'
```

## Schema Validation

Avro or Protocol Buffers. Max 300 KB schema. Up to 20 revisions per schema. Non-conforming messages rejected at publish.

```bash
gcloud pubsub schemas create event-schema --type=AVRO --definition-file=event.avsc
gcloud pubsub schemas validate-message --schema-name=event-schema --message-encoding=json \
  --message='{"userId":"abc","eventType":"click","timestamp":1234567890}'
```

## Snapshots and Seek

**Snapshots:** Capture ack state at point in time. Max 7-day lifetime. Seek to snapshot replays specific messages.

**Seek to timestamp:** To replay acknowledged messages, set message retention on the topic or `retainAckedMessages=true` on the subscription. Replays all messages after timestamp.

**Seek to now:** Purges all backlog.

```bash
gcloud pubsub snapshots create my-snapshot --subscription=my-sub
gcloud pubsub subscriptions seek my-sub --snapshot=my-snapshot
gcloud pubsub subscriptions seek my-sub --time="2026-01-15T10:00:00Z"
gcloud pubsub subscriptions seek my-sub --time="$(date -u +%Y-%m-%dT%H:%M:%SZ)"  # purge
```

## Flow Control

### Subscriber-Side (Pull)
- `max_messages`: Max unacked messages in client
- `max_bytes`: Max unacked bytes in memory
- Client stops pulling when limits crossed

### Publisher-Side
- `MaxOutstandingMessages`, `MaxOutstandingBytes`
- Overflow behavior: Block, Ignore, or Signal Error

## Message Retention Summary

| Level | Default | Maximum |
|---|---|---|
| Topic retention | None | 31 days |
| Subscription backlog | 7 days | 31 days |
| Acked message retention | Disabled | 31 days (uses the subscription's retention duration) |
| Snapshot retention | 7 days - oldest unacked age | 7 days |

## IAM Roles

| Role | Description |
|---|---|
| `roles/pubsub.admin` | Full management |
| `roles/pubsub.editor` | Create/delete topics and subscriptions |
| `roles/pubsub.publisher` | Publish messages |
| `roles/pubsub.subscriber` | Pull/consume messages |
| `roles/pubsub.viewer` | View metadata |
