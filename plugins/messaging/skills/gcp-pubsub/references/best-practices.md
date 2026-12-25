# GCP Pub/Sub Best Practices Reference

## Subscription Type Selection

| Scenario | Type |
|---|---|
| High throughput, exactly-once | Pull (streaming pull) |
| Serverless trigger | Push |
| Stream to data warehouse | BigQuery subscription |
| Archival, batch processing | Cloud Storage subscription |
| Low-latency serving table | Bigtable subscription (Preview) |
| Fan-out to multiple consumers | Multiple pull subscriptions |

## Ordering Key Design

- Enable ordering on the subscription at creation (immutable). Publish messages with the same key in one Region
- Use most granular key for needed ordering (e.g., `order-{orderId}`)
- High-cardinality keys distribute load and avoid hot keys
- Max per-key publish throughput: 1 MBps
- Monitor `oldest_unacked_message_age_by_region` per subscription, and log ordering keys in the subscriber to find hot ones
- Implement `resumePublish()` for recovery after ordering key failure

## Ack Deadline Tuning

- Default: 10 seconds (range 10-600). The high-level client libraries extend it automatically, for up to 1 hour by default
- Set to at least P99 of processing time
- Extend dynamically with `modifyAckDeadline` (max 600s)
- Monitor `expired_ack_deadlines_count`: 0.1-1% acceptable; higher = overloaded
- Never ack before processing completes

## Flow Control Tuning

Start conservative, increase based on measurements:
- Typical starting point: 100 messages, 10 MiB bytes
- CPU-bound: limit to worker thread count
- I/O-bound: test higher counts
- Monitor `num_outstanding_messages` for chronic saturation

## Retry Policies

```bash
gcloud pubsub subscriptions create my-sub --topic=my-topic \
  --min-retry-delay=10s --max-retry-delay=300s
```

Combine retry policy with dead-letter topic for consistently failing messages.

## Schema Evolution

- Add optional fields only for backward compatibility
- Never remove or rename fields in breaking way
- Test with `gcloud pubsub schemas validate-message` before deployment
- Keep schema < 300 KB; max 20 revisions per schema

## Cost Optimization

**Pricing** (checked 2026-12-25 at https://cloud.google.com/pubsub/pricing):
- Message delivery: $40/TiB after the first 10 GiB a month, with a 1 KB minimum per request
- BigQuery and Cloud Storage subscriptions: $50/TiB, no free tier
- Storage: $0.27/GiB-month for topic retention, retained acknowledged messages, snapshots, and unacknowledged messages older than 1 day

**Strategies:**
- Batch small messages (the 1 KB minimum applies per request, not per message)
- Use BigQuery/Cloud Storage subscriptions to eliminate Dataflow costs
- Minimize subscription count (each is independent copy)
- Set appropriate retention (backlog older than 1 day is billed)
- Monitor orphaned subscriptions (accumulate backlog charges)

## Terraform Examples

```hcl
resource "google_pubsub_topic" "events" {
  name                       = "events"
  message_retention_duration = "604800s"
}

resource "google_pubsub_subscription" "processor" {
  name  = "event-processor"
  topic = google_pubsub_topic.events.name
  ack_deadline_seconds    = 60
  enable_message_ordering = true

  dead_letter_policy {
    dead_letter_topic     = google_pubsub_topic.dlq.id
    max_delivery_attempts = 10
  }

  retry_policy {
    minimum_backoff = "10s"
    maximum_backoff = "300s"
  }
}
```

## gcloud CLI Quick Reference

```bash
# Topics
gcloud pubsub topics create my-topic
gcloud pubsub topics publish my-topic --message="Hello" --attribute="key=value"
gcloud pubsub topics list
gcloud pubsub topics delete my-topic

# Subscriptions
gcloud pubsub subscriptions create my-sub --topic=my-topic
gcloud pubsub subscriptions pull my-sub --auto-ack --limit=10
gcloud pubsub subscriptions seek my-sub --time="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
gcloud pubsub subscriptions delete my-sub

# Schemas
gcloud pubsub schemas create schema --type=AVRO --definition-file=schema.avsc
gcloud pubsub schemas validate-message --schema-name=schema --message-encoding=json --message='...'

# IAM
gcloud pubsub topics add-iam-policy-binding my-topic \
  --member="serviceAccount:sa@proj.iam.gserviceaccount.com" --role="roles/pubsub.publisher"
```
