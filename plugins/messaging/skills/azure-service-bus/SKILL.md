---
name: azure-service-bus
description: "Expert coverage of Azure Service Bus managed messaging service: queues, topics, subscriptions, sessions, dead-letter queues, duplicate detection, transactions, Premium tier, geo-disaster recovery, and SDK patterns. Use for \"Azure Service Bus\", \"Service Bus\", \"Service Bus queue\", \"Service Bus topic\", \"Service Bus subscription\", \"Service Bus session\", \"SessionId\", \"peek-lock\", \"PeekLock\", \"dead letter queue Service Bus\", \"DLQ Service Bus\", \"Service Bus Premium\", \"messaging unit\", \"MU\", \"Service Bus namespace\", \"geo-disaster recovery\", \"geo-replication Service Bus\", \"az servicebus\", \"Azure.Messaging.ServiceBus\", \"Service Bus filter\", \"SQL filter\", \"correlation filter\", \"Service Bus transaction\", \"message deferral\", \"scheduled message Service Bus\", \"auto-forwarding\". Do NOT use for general Azure architecture or non-messaging resource provisioning -- that's the `cloud-platforms` plugin."
license: MIT
---

# Azure Service Bus

This skill covers Azure Service Bus, Microsoft's fully managed enterprise message broker. Service Bus is a managed service with no user-facing version numbers. It includes:

- Queues (point-to-point, competing consumers, PeekLock/ReceiveAndDelete)
- Topics and subscriptions (pub/sub fan-out, SQL and correlation filters)
- Sessions (guaranteed FIFO per entity, session state, sequential convoy)
- Dead-letter queues (built-in per entity, application-level dead-lettering)
- Duplicate detection (message ID tracking with configurable window)
- Transactions (atomic operations across queue entities)
- Scheduled messages and message deferral
- Auto-forwarding (entity chaining within namespace)
- Premium tier (dedicated MUs, VNET, large messages up to 100 MB, geo-DR)
- SDKs (.NET, Python, Java, JavaScript) and Azure CLI management
- Monitoring (Azure Monitor metrics, Log Analytics, diagnostics)

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture / design** -- Load `references/architecture.md` for namespace model, queues, topics, sessions, Premium tier, geo-DR
   - **Best practices** -- Load `references/best-practices.md` for tier selection, connection management, prefetch, session design, security
   - **Troubleshooting** -- Load `references/diagnostics.md` for throttling, DLQ analysis, session issues, connectivity, cost

2. **Gather context** -- Tier (Basic/Standard/Premium), partitioned vs non-partitioned, session-enabled, receive mode, connection method (connection string vs Microsoft Entra ID)

3. **Check for retired clients** -- `WindowsAzure.ServiceBus`, `Microsoft.Azure.ServiceBus`, `com.microsoft.azure.servicebus` and the SBMP protocol were retired on 2026-09-30. Flag any of them and load the retirement note in `references/architecture.md`.

4. **Recommend** -- Provide actionable guidance with Azure CLI commands, SDK code, Bicep templates, and monitoring queries.

## Core Architecture

### Namespace Model

A namespace is the scoping container: `<namespace>.servicebus.windows.net`. Contains queues, topics, and subscriptions. All tiers are zone-redundant in Regions with availability zones.

### Queues
Point-to-point FIFO delivery. PeekLock (default, at-least-once) or ReceiveAndDelete (at-most-once). Max delivery count default 10. Built-in DLQ at `<queue>/$deadletterqueue`.

### Topics and Subscriptions
Pub/sub fan-out. Up to 2,000 subscriptions per topic. Three filter types: Boolean, Correlation (most efficient), SQL (flexible, higher cost).

### Sessions
`SessionId` property groups messages for ordered per-entity processing. Consumer acquires exclusive session lock. Session state storage (256 KB Standard, 100 MB Premium).

### Premium Tier
Dedicated compute (1-16 MUs). VNET integration. Messages up to 100 MB (AMQP only). Geo-DR and geo-replication. JMS 2.0. Auto-scale.

## Anti-Patterns

| Anti-Pattern | Why It Fails | Instead |
|---|---|---|
| Recreating `ServiceBusClient` per message | Connection setup is expensive | Singleton pattern; register in DI |
| ReceiveAndDelete for critical workloads | Messages lost on consumer crash | Use PeekLock with manual complete |
| SQL filters everywhere | Evaluating them lowers throughput for the namespace | Use correlation filters when possible |
| Ignoring DLQ messages | Processing failures go unnoticed | Monitor DeadletteredMessages metric; set up alerts |
| Standard tier for predictable latency | Shared infrastructure with throttling risk | Use Premium for production workloads |
| Large prefetch with slow consumers | Lock expires before processing; messages redelivered | Size prefetch to processable within lock timeout |

## Official Vendor Sources
Cite and fetch only these domains for Azure Service Bus; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `support.microsoft.com`, `azure.microsoft.com`
- Key pages: https://learn.microsoft.com/en-us/azure/service-bus-messaging/transport-layer-security-enforce-minimum-version, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, no hybrid ML-KEM support is documented for Service Bus endpoints (AMQP 5671/WebSocket 443) [UNVERIFIED]. Azure Front Door is the Azure service with documented hybrid ML-KEM, and it does not front Service Bus. PQC is decided by the Microsoft-operated endpoint and by the client's TLS stack.

- **Always check client stacks**: .NET on Windows uses SChannel, whose hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`; https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later) are off by default. Linux needs OpenSSL 3.5+, Java needs JDK 27+ or 25.0.5+ (JEP 527), and Go needs 1.24+.
- **Verify** with `openssl s_client -connect <ns>.servicebus.windows.net:5671 -tls1_3 -groups X25519MLKEM768`.
- **Interim**: use Private Endpoints so traffic avoids the internet. Keep payload-level encryption (envelope with a KMS) for long-lived sensitive messages, because Azure Key Vault has no PQC key types.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Namespace, queues, topics, subscriptions, sessions, filters, transactions, scheduled messages, deferral, auto-forwarding, Premium tier, geo-DR, partitioning, AMQP 1.0
- `references/best-practices.md` -- Tier selection, connection management, receive modes, prefetch tuning, session design, security, SDK patterns (.NET, Python, Java, JS), Bicep/CLI deployment
- `references/diagnostics.md` -- Throttling, DLQ investigation, session issues, lock expiration, connectivity, Azure Monitor metrics, Log Analytics queries, cost analysis
- `references/encryption.md` -- Storage (at-rest) and transport encryption baseline, post-quantum status, actions, vendor sources

## Cross-References

- The `overview` skill -- cross-broker comparisons and event-driven architecture design
