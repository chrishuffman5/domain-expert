# Azure Service Bus Architecture Reference

## Namespace

Scoping container for all messaging components. Maps to capacity slice of all-active cluster. DNS name: `<namespace>.servicebus.windows.net`. All tiers are zone-redundant automatically in Regions with availability zones, at no extra cost. The `zoneRedundant` property is deprecated.

## Queues

Point-to-point FIFO delivery to one or more competing consumers. Triple-redundant durable storage. Max message size: 256 KB (Basic, Standard); Premium defaults to 1 MB and can be raised to 100 MB per entity over AMQP (HTTP and batches stay at 1 MB). Max queue size: 1-5 GB on Basic and Standard (80 GB if partitioned), 80 GB on Premium. Max delivery count: default 10. Lock duration: default 60s, max 5 min. DLQ path: `<queue>/$deadletterqueue`.

## Topics and Subscriptions

One-to-many distribution. Up to 2,000 subscriptions per topic. Each subscription is a virtual queue receiving matching messages. Subscriptions are durable by default. DLQ path: `<topic>/Subscriptions/<sub>/$deadletterqueue`.

### Filter Types

**Correlation filters (most efficient):**
```csharp
var filter = new CorrelationRuleFilter { Subject = "Important" };
filter.ApplicationProperties["color"] = "Red";
```

**SQL filters (flexible, but they lower throughput):**
```csharp
var filter = new SqlRuleFilter("color = 'blue' AND quantity > 10");
```

**SQL actions (modify message metadata):**
```csharp
var action = new SqlRuleAction("SET sys.label = 'Processed'");
```

## Sessions

Guaranteed FIFO per session group. `RequiresSession = true` on entity. Sender sets `SessionId`. Receiver acquires exclusive lock. Session state: up to 256 KB (Standard), 100 MB (Premium).

```csharp
// Accept next available session
var sessionReceiver = await client.AcceptNextSessionAsync("myqueue");
// Accept specific session
var sessionReceiver = await client.AcceptSessionAsync("myqueue", "order-12345");
// Read/update session state
var state = await sessionReceiver.GetSessionStateAsync();
await sessionReceiver.SetSessionStateAsync(BinaryData.FromBytes(newState));
```

## Dead-Letter Queue

Built-in subqueue per entity. Cannot be deleted. Messages arrive when: MaxDeliveryCount exceeded, TTL expired, session ID null on session-enabled entity, max transfer hops exceeded.

```csharp
// Application-level dead-lettering
await receiver.DeadLetterMessageAsync(message,
    deadLetterReason: "ValidationFailed",
    deadLetterErrorDescription: "Missing OrderId");
```

DLQ does not respect TTL -- messages stay until explicitly consumed.

## Duplicate Detection

Tracks `MessageId` values for configurable window (20 seconds to 7 days, default 10 min). Duplicates silently discarded. Not available on Basic tier.

## Transactions

Atomic operations scoped to single messaging entity:
```csharp
using var txScope = new TransactionScope(TransactionScopeAsyncFlowOption.Enabled);
await receiver.CompleteMessageAsync(receivedMessage);
await sender.SendMessageAsync(new ServiceBusMessage("result"));
txScope.Complete();
```

Not supported with ReceiveAndDelete mode.

## Scheduled Messages

```csharp
var message = new ServiceBusMessage("payload");
message.ScheduledEnqueueTime = DateTimeOffset.UtcNow.AddHours(2);
long seqNum = await sender.ScheduleMessageAsync(message, message.ScheduledEnqueueTime);
await sender.CancelScheduledMessageAsync(seqNum);
```

## Message Deferral

Set aside a message for later retrieval by sequence number:
```csharp
await receiver.DeferMessageAsync(message);
var deferred = await receiver.ReceiveDeferredMessageAsync(seqNum);
```

TTL is not enforced on a deferred message until you ask for it by sequence number. If it has expired by then, it is removed, or dead-lettered when dead-lettering on expiration is on.

## Auto-Forwarding

Chain entities within same namespace. Messages exceeding 4 hops are dead-lettered. Not available on Basic, and a session-enabled entity cannot be a forwarding source.

## Premium Tier

| Feature | Basic | Standard | Premium |
|---|---|---|---|
| Topics/Subscriptions | No | Yes | Yes |
| Sessions | No | Yes | Yes |
| Message size | 256 KB | 256 KB | Up to 100 MB |
| Duplicate detection | No | Yes | Yes |
| VNET / Private Endpoints | No | No | Yes |
| Geo-DR / Geo-Replication | No | No | Yes |
| Dedicated resources | No | No | Yes (MUs) |
| Pricing | Per-message | Per-message | Per MU/hour |

**Messaging Units:** 1, 2, 4, 8, or 16 MUs. ~4 MB/s per MU. Scale up at CPU > 75% or memory > 60%; consider scaling down at CPU < 25%.

## Geo-Disaster Recovery (Premium)

Replicates metadata only (not messages). Alias provides stable FQDN. Failover is manual. Sync rate: ~50-100 entities/minute.

**Geo-Replication (GA, Premium):** Replicates both metadata AND data, synchronously or asynchronously, with planned or forced promotion. Recommended for most DR scenarios. Also GA on partitioned namespaces since late October 2026. Limits: one secondary, no large messages, and it cannot be combined with Geo-DR. You pay for messaging units on every replica plus the data replicated. Source: https://learn.microsoft.com/en-us/azure/service-bus-messaging/service-bus-geo-replication

**Geo-DR does not copy** role assignments, network rules, customer-managed keys or identities. Recreate them on the secondary.

## Partitioned Entities

Standard/Basic: 16 partitions per entity. Premium: partitioning set at namespace level (1, 2 or 4 partitions, fixed at creation; MUs must be a multiple of the partition count). Multiple partitions with lower MUs outperform single partition with higher MUs.

## AMQP 1.0

Primary wire protocol (ISO/IEC standard). Persistent connections. Supports batching and prefetching. Required for large messages (100 MB) on Premium. HTTP is request/response only.

## Retired Clients

`WindowsAzure.ServiceBus`, `Microsoft.Azure.ServiceBus`, `com.microsoft.azure.servicebus` and the SBMP protocol were **retired on 30 September 2026**.

- The old libraries still work over AMQP but get no support, fixes or security updates.
- Move any client still on SBMP to AMQP now.
- Migrate to `Azure.Messaging.ServiceBus` (.NET), `com.azure:azure-messaging-servicebus` (Java), `azure-servicebus` (Python) or `@azure/service-bus` (JavaScript).

Source: https://learn.microsoft.com/en-us/azure/service-bus-messaging/service-bus-messaging-exceptions
