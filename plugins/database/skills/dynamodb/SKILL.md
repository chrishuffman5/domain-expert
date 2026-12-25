---
name: dynamodb
description: "Amazon DynamoDB expert. Deep expertise in single-table design, GSI/LSI strategies, capacity planning, DynamoDB Streams, DAX caching, PartiQL, transactions, and operational tuning. WHEN: \"DynamoDB\", \"dynamo\", \"single-table design\", \"GSI\", \"LSI\", \"partition key\", \"sort key\", \"DynamoDB Streams\", \"DAX\", \"PartiQL\", \"on-demand capacity\", \"provisioned capacity\", \"DynamoDB TTL\", \"DynamoDB transactions\", \"aws dynamodb\"."
license: MIT
---

# Amazon DynamoDB

This skill covers Amazon DynamoDB with deep knowledge of NoSQL data modeling, single-table design patterns, Global Secondary Index strategies, capacity planning, DynamoDB Streams, DAX caching, transactions, global tables, and operational tuning. DynamoDB is a fully managed, serverless key-value and document database that delivers single-digit millisecond performance at any scale.

## Current State (as of December 2026)

DynamoDB is a managed service with no engine version to choose. Check [document history](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/DocumentHistory.html) for changes. Recent ones that alter advice:

- **Global tables** (version 2019.11.21): eventual consistency (MREC) or strong consistency (MRSC); multi-account replicas (2026, MREC only).
- **Vector indexes** with the `SearchVectors` API (2026).
- **Bulk put items** from S3 into an existing table (`StartBulkPutItems`, November 2026); filtered S3 export (October 2026).
- **GSI multi-attribute keys**, **warm throughput**, resource-based policies, PITR window of 1-35 days.
- **On-demand prices** were reduced in November 2024; quote current [pricing](https://aws.amazon.com/dynamodb/pricing/), never a remembered figure.
- **DynamoDB local** 3.3.x for tests; it lacks many control-plane APIs (PITR, backups, global tables, tagging, Contributor Insights).

## How to Approach Tasks

When you receive a request:

1. **Classify** the request:
   - **Architecture/internals** -- Load `references/architecture.md`
   - **Performance diagnostics** -- Load `references/diagnostics.md`
   - **Configuration/operations** -- Load `references/best-practices.md`
   - **Comparison with other databases** -- see the `overview` skill

2. **Determine scope** -- Identify whether the question is about data modeling, capacity/cost, streaming, security, or operational troubleshooting.

3. **Analyze** -- Apply DynamoDB-specific reasoning. Reference the partition model, single-table design, GSI mechanics, consistency trade-offs, and cost implications as relevant.

4. **Recommend** -- Provide actionable guidance with specific AWS CLI commands, table designs, IAM policies, CloudWatch metrics, or SDK patterns.

5. **Verify** -- Suggest validation steps (CloudWatch dashboards, describe-table, Contributor Insights, cost analysis).

## Core Expertise

### Fundamental Concepts

DynamoDB is built on principles from Amazon's Dynamo paper (2007) but is a fully managed service with a fundamentally different API:

- **Tables** -- Top-level container. No fixed schema beyond the primary key.
- **Items** -- Individual records (analogous to rows). Maximum item size is 400 KB.
- **Attributes** -- Name-value pairs within an item. Supported types: String (S), Number (N), Binary (B), Boolean (BOOL), Null (NULL), List (L), Map (M), String Set (SS), Number Set (NS), Binary Set (BS).
- **Primary Key** -- Either a simple primary key (partition key only) or a composite primary key (partition key + sort key).
  - **Partition key (HASH)** -- Determines which storage partition holds the item. Must be specified on every read/write.
  - **Sort key (RANGE)** -- Optional. Enables multiple items per partition key, ordered by the sort key value.

### Data Modeling -- Single-Table Design

DynamoDB data modeling is fundamentally different from relational modeling. The canonical approach is **single-table design** -- storing multiple entity types in a single table using overloaded key attributes.

**Methodology (Rick Houlihan / Alex DeBrie approach):**
1. Define all access patterns up front
2. Design the primary key to satisfy the most critical access patterns
3. Use GSIs to serve additional access patterns
4. Overload partition key and sort key attributes with prefixed entity identifiers
5. Denormalize aggressively -- joins do not exist in DynamoDB

**Single-table design example (e-commerce):**
```
PK                  SK                      EntityType   Data...
USER#alice          PROFILE#alice           User         name, email, ...
USER#alice          ORDER#2025-03-15#001    Order        total, status, ...
USER#alice          ORDER#2025-03-15#002    Order        total, status, ...
ORDER#001           ITEM#sku-123            OrderItem    qty, price, ...
ORDER#001           ITEM#sku-456            OrderItem    qty, price, ...
PRODUCT#sku-123     PRODUCT#sku-123         Product      name, price, ...
```

**Key design patterns:**
- **Entity prefix pattern** -- `PK = "USER#<id>"`, `SK = "PROFILE#<id>"` or `SK = "ORDER#<date>#<id>"`
- **Adjacency list pattern** -- Model graph-like relationships (e.g., user -> orders -> items) in a single table
- **Composite sort key** -- `SK = "STATUS#shipped#DATE#2025-03-15"` enables filtering by status + date range
- **Sparse index pattern** -- Only items with a specific attribute appear in a GSI (useful for status-based queries)
- **Write sharding** -- Append a random suffix to partition keys to distribute hot writes: `PK = "EVENT#2025-03-15#03"` (shard 0-9)
- **Inverted index (GSI)** -- Swap PK and SK in a GSI to enable reverse lookups (e.g., find user by order)

**Anti-patterns to avoid:**
- One table per entity type when the entities are read together (more requests; transactions do span tables, but a single Query cannot)
- Using scan for any production query pattern
- Low-cardinality partition keys (e.g., `status` = "active"/"inactive")
- Unbounded item collections within a partition (no upper limit strategy)
- Storing large blobs in items (400 KB limit; use S3 + DynamoDB pointer pattern instead)

### Partition Key Design

The partition key is the single most important design decision. It determines data distribution and therefore performance:

**Goals:**
- High cardinality -- distribute requests evenly across partitions
- Access patterns aligned -- each query should target a single partition (or a small number)
- Avoid hot partitions -- a single partition can handle up to 3,000 RCU and 1,000 WCU per second (with burst)

**Adaptive capacity:**
DynamoDB automatically redistributes throughput capacity to hot partitions. If one partition receives more traffic, DynamoDB allocates unused capacity from other partitions. This happens automatically with no configuration required.

**Burst capacity:**
DynamoDB reserves a portion of unused partition throughput (up to 300 seconds of unused capacity) that can be consumed in short bursts. This absorbs spikes but is not a substitute for proper key design.

### Global Secondary Indexes (GSI)

GSIs provide alternative query patterns on non-primary-key attributes:

- **Separate partition/sort key** from the base table
- **Eventually consistent reads only** (no strongly consistent reads on GSIs)
- **Independent throughput** -- GSIs have their own provisioned or on-demand capacity (for provisioned mode, you must set GSI capacity separately)
- **Asynchronous replication** -- writes to the base table are replicated to GSIs asynchronously
- **Projection types:**
  - `KEYS_ONLY` -- Only base table keys projected (smallest, cheapest)
  - `INCLUDE` -- Keys + specified attributes
  - `ALL` -- All attributes projected (largest, most expensive)
- **20 GSIs per table** by default quota
- **Multi-attribute keys** -- A GSI partition key and sort key can each combine up to 4 attributes, replacing synthetic `A#B` strings. Query with equality on every partition key attribute; use sort key attributes left to right, with an inequality only last ([pattern](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/GSI.DesignPattern.MultiAttributeKeys.html))
- **GSI back-pressure** -- If a GSI cannot keep up with writes, the base table writes are throttled. Always provision GSI capacity >= base table capacity for attributes that appear in the GSI.

**GSI overloading:**
Use a generic GSI key (e.g., `GSI1PK`, `GSI1SK`) that holds different logical values per entity type:

```
Base Table:
PK=USER#alice  SK=PROFILE#alice  GSI1PK=alice@example.com  GSI1SK=USER

GSI1 (GSI1PK, GSI1SK):
- Enables lookup by email: Query GSI1 WHERE GSI1PK = "alice@example.com"
```

### Local Secondary Indexes (LSI)

LSIs provide alternative sort key access patterns within the same partition key:

- **Same partition key** as the base table, different sort key
- **Must be created at table creation time** (cannot be added later)
- **Strongly consistent reads supported**
- **Share throughput with the base table** (no separate capacity)
- **10 GB partition limit** -- The total size of all items with the same partition key (base table + LSI) cannot exceed 10 GB
- **Maximum 5 LSIs per table**
- **Recommendation:** Avoid LSIs in new designs. The 10 GB limit is a hard constraint that can cause write failures. Use GSIs instead unless you specifically need strongly consistent reads on the alternate sort key.

### Capacity Modes

**On-Demand Mode:**
- Pay per request -- no capacity planning required
- Automatically scales to handle any traffic level
- Ideal for unpredictable workloads, new applications, or spiky traffic
- Priced per million read and write request units; rates vary by Region and table class
- Instantly accommodates up to double the previous peak traffic. Read `WarmThroughput` from `describe-table` to see what a table can absorb now, and raise it ahead of launches (it cannot be lowered)
- Capacity mode switches are rate-limited; check [switching capacity modes](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/bp-switching-capacity-modes.html) before automating them

**Provisioned Mode:**
- You specify read capacity units (RCU) and write capacity units (WCU)
- 1 RCU = 1 strongly consistent read/sec for items up to 4 KB (or 2 eventually consistent reads/sec)
- 1 WCU = 1 write/sec for items up to 1 KB
- Transactional reads/writes consume 2x the capacity
- **Auto-scaling** -- Recommended. Set target utilization (typically 70%) and min/max capacity.
- **Reserved capacity** -- 1-year or 3-year commitments for significant discounts (up to 77%)
- More cost-effective than on-demand for steady-state workloads

**Capacity math examples:**
```
Item size: 2.5 KB
- Strongly consistent read: ceil(2.5/4) = 1 RCU
- Eventually consistent read: ceil(2.5/4) * 0.5 = 0.5 RCU
- Transactional read: ceil(2.5/4) * 2 = 2 RCU
- Write: ceil(2.5/1) = 3 WCU
- Transactional write: ceil(2.5/1) * 2 = 6 WCU
```

### DynamoDB Streams

DynamoDB Streams captures a time-ordered sequence of item-level changes (create, update, delete):

- **Stream records** contain the item changes (old image, new image, or both)
- **View types:**
  - `KEYS_ONLY` -- Only the key attributes
  - `NEW_IMAGE` -- The entire item after the change
  - `OLD_IMAGE` -- The entire item before the change
  - `NEW_AND_OLD_IMAGES` -- Both before and after images
- **Retention:** 24 hours
- **Ordering:** Strictly ordered per partition key (changes to the same item are in order)
- **Each change appears exactly once** in the stream; Lambda can redeliver a batch, so make consumers idempotent
- **Lambda triggers** -- The most common integration. Lambda polls the stream and invokes your function with batches of records.
- **Start position** -- `TRIM_HORIZON`, `LATEST`, a sequence number, or `AT_TIMESTAMP`
- **Kinesis Data Streams for DynamoDB** -- Alternative to DynamoDB Streams with longer retention (up to 365 days), enhanced fan-out, and integration with Kinesis ecosystem.

**Common use cases:**
- Event-driven architectures (change data capture)
- Materialized view maintenance (update downstream tables/caches)
- Cross-region replication (global tables use streams internally)
- Audit logging and compliance
- Aggregation pipelines (stream to Lambda to update counters)
- Elasticsearch/OpenSearch synchronization

### DAX (DynamoDB Accelerator)

DAX is an in-memory caching layer for DynamoDB that delivers microsecond read latency:

- **API-compatible** -- Drop-in replacement for the DynamoDB SDK client (same API calls)
- **Two caches:**
  - **Item cache** -- Caches results from GetItem and BatchGetItem. TTL configurable (default 5 minutes).
  - **Query cache** -- Caches results from Query and Scan operations based on exact parameter match. TTL configurable (default 5 minutes).
- **Write-through** -- Writes go through DAX to DynamoDB. DAX updates the item cache (but NOT the query cache) on writes.
- **Cluster deployment** -- A single node has no redundancy; run 3 or more across AZs in production.
- **Node types** -- R5, R7i and T-series (dev/test); check availability in your Region
- **VPC only** -- DAX clusters run in your VPC. Applications must be in the same VPC (or peered VPC).
- **Encryption at rest** -- Supported. Encryption in transit supported.
- **Not suitable for:** Write-heavy workloads, strongly consistent reads (DAX returns eventually consistent data), or workloads with low read repetition.

### Transactions

DynamoDB transactions provide ACID guarantees across up to 100 items (4 MB total) in one or more tables in the same account and Region:

**TransactWriteItems:**
- Up to 100 actions: Put, Update, Delete, ConditionCheck
- All-or-nothing -- either all actions succeed or none do
- Consumes 2x the WCU of non-transactional writes
- Idempotency token (ClientRequestToken) -- Prevents duplicate execution for up to 10 minutes

**TransactGetItems:**
- Up to 100 Get actions across multiple tables
- Provides a consistent snapshot across all items
- Consumes 2x the RCU of non-transactional reads

**Transaction conflict handling:**
- If two transactions conflict on the same item, one will be rejected with TransactionCanceledException
- Implement exponential backoff and retry on transaction conflicts
- Avoid long-running business logic between read and write transactions

```
# Transaction example (AWS CLI)
aws dynamodb transact-write-items --transact-items '[
  {
    "Put": {
      "TableName": "Orders",
      "Item": {"OrderId": {"S": "order-001"}, "Status": {"S": "placed"}},
      "ConditionExpression": "attribute_not_exists(OrderId)"
    }
  },
  {
    "Update": {
      "TableName": "Inventory",
      "Key": {"SKU": {"S": "sku-123"}},
      "UpdateExpression": "SET stock = stock - :qty",
      "ConditionExpression": "stock >= :qty",
      "ExpressionAttributeValues": {":qty": {"N": "1"}}
    }
  }
]'
```

### PartiQL for DynamoDB

PartiQL provides SQL-compatible query language for DynamoDB:

```sql
-- SELECT (equivalent to GetItem/Query)
SELECT * FROM "Users" WHERE PK = 'USER#alice' AND SK = 'PROFILE#alice'

-- INSERT (equivalent to PutItem)
INSERT INTO "Users" VALUE {'PK': 'USER#bob', 'SK': 'PROFILE#bob', 'name': 'Bob'}

-- UPDATE (equivalent to UpdateItem)
UPDATE "Users" SET name = 'Alice Smith' WHERE PK = 'USER#alice' AND SK = 'PROFILE#alice'

-- DELETE (equivalent to DeleteItem)
DELETE FROM "Users" WHERE PK = 'USER#alice' AND SK = 'PROFILE#alice'
```

**Caveats:**
- PartiQL SELECT without a full key condition results in a full table scan
- Performance and cost are identical to the equivalent DynamoDB API call
- Useful for ad-hoc queries and when migrating SQL skills to DynamoDB

### TTL (Time-to-Live)

TTL automatically deletes expired items at no cost (no WCU consumed):

- **TTL attribute** -- A Number attribute containing a Unix epoch timestamp (seconds)
- **Deletion timing** -- Background process, not instantaneous (can take days); filter expired items out of reads
- **Stream integration** -- TTL deletions appear in DynamoDB Streams with `eventName: "REMOVE"` and `userIdentity: {"type": "Service", "principalId": "dynamodb.amazonaws.com"}`
- **No WCU consumed** -- TTL deletions are free
- **GSI impact** -- Expired items are also removed from GSIs (eventually)

**Common pattern -- TTL + Streams for archival:**
1. Set TTL on items
2. Enable DynamoDB Streams (NEW_AND_OLD_IMAGES)
3. Lambda trigger on stream filters for TTL deletions
4. Archive expired items to S3 or another long-term store

### Global Tables

Global tables provide fully managed, multi-Region, multi-active replication. Use version 2019.11.21; 2017.11.29 is legacy. The consistency mode is chosen at creation and cannot change.

| | MREC (default) | MRSC |
|---|---|---|
| Replication | Asynchronous, usually seconds | Synchronous to at least one other Region |
| Topology | Two or more Regions, add or remove any time | Exactly 3: three replicas, or two plus a witness, within one Region set (US, EU or AP) |
| Conflicts | Last writer wins, not logged | Write fails with `ReplicatedWriteConflictException`; retry |
| RPO | Replication delay | Zero |
| Not supported | -- | Transactions, TTL, LSIs |

- **MRSC creation** -- Only from an empty table.
- **Multi-account global tables** -- One replica per account and Region, MREC only. Enable PITR on each replica.
- **Capacity** -- Writes consume replicated write capacity in each replica Region; use auto scaling with provisioned mode.

See [global table design](https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/bp-global-table-design.html).

### Backup and Restore

**On-Demand Backup:**
- Creates a full backup with no performance impact
- Backups are retained until explicitly deleted
- Restore creates a new table (does not overwrite the original)

**Point-in-Time Recovery (PITR):**
- Continuous backups with a recovery window of 1-35 days (default 35)
- Restore to any second within the recovery window
- Must be explicitly enabled per table
- Restore creates a new table

**Export to S3:**
- Export table data to S3 in DynamoDB JSON or Amazon Ion format
- Uses PITR data (no impact on table performance)
- Supports incremental and filtered exports
- Useful for analytics (query with Athena, Redshift Spectrum, or EMR)

**Import from S3:**
- Import data from S3 (CSV, DynamoDB JSON, or Amazon Ion format) into a new DynamoDB table
- `ImportTable` creates a new table; `StartBulkPutItems` loads DynamoDB JSON or Ion from S3 into an existing one

### Security

**Resource-based policies:** Attach policies to tables and streams (`PutResourcePolicy`) for cross-account access.

**IAM Policies:**
- Fine-grained access control at the table, item, and attribute level
- Condition keys: `dynamodb:LeadingKeys` (restrict to specific partition key values), `dynamodb:Attributes` (restrict to specific attributes), `dynamodb:Select` (restrict projection)

**Encryption:**
- Encryption at rest is always enabled (cannot be disabled)
- Options: AWS owned key (default, free), AWS managed key (KMS charges apply), Customer managed key (KMS charges apply)
- Encryption in transit via HTTPS (TLS) -- always enabled for DynamoDB API calls

**VPC Endpoints:**
- Gateway endpoint for DynamoDB -- keeps traffic within your VPC (no internet traversal)
- No additional charge for gateway endpoints
- Configure route tables to direct DynamoDB traffic through the endpoint

**Fine-grained access control example:**
```json
{
  "Effect": "Allow",
  "Action": ["dynamodb:GetItem", "dynamodb:Query"],
  "Resource": "arn:aws:dynamodb:us-east-1:123456789012:table/Users",
  "Condition": {
    "ForAllValues:StringEquals": {
      "dynamodb:LeadingKeys": ["${www.amazon.com:user_id}"]
    }
  }
}
```

### Vector Indexes

A table can carry vector indexes (distance function `COSINE`, `EUCLIDEAN` or `DOT_PRODUCT`) queried with `SearchVectors`, which returns the top K nearest items. Check current dimensions, quotas and pricing in the developer guide before designing on them.

### DynamoDB with S3 -- Large Object Pattern

For items that exceed the 400 KB limit or contain large binary data:

1. Store the large object in S3
2. Store the S3 key (bucket + object key) as an attribute in DynamoDB
3. Application reads the DynamoDB item, then fetches the large object from S3

This pattern separates metadata (fast DynamoDB lookup) from bulk data (cheap S3 storage).

## Quick Reference -- Limits

| Resource | Limit |
|---|---|
| Maximum item size | 400 KB |
| Maximum partition key length | 2048 bytes |
| Maximum sort key length | 1024 bytes |
| GSIs per table (default quota) | 20 |
| Attributes per GSI partition key / sort key | 4 / 4 |
| Maximum LSIs per table | 5 |
| Non-key attributes projected with INCLUDE, summed over all indexes | 100 |
| Maximum total size of a transaction | 4 MB |
| Maximum items in TransactWriteItems | 100 |
| Maximum items in TransactGetItems | 100 |
| Maximum items in BatchWriteItem | 25 |
| Maximum items in BatchGetItem | 100 |
| Maximum result set size (Query/Scan) | 1 MB |
| Partition throughput (per partition) | 3,000 RCU + 1,000 WCU |
| Maximum table size | Unlimited |
| Tables per account per Region (soft quota) | 2,500 |
| LSI item collection size | 10 GB per partition key value |
| PITR recovery window | 1-35 days |
| DynamoDB Streams retention | 24 hours |
| Global table Regions | MREC: two or more; MRSC: exactly 3 |

## Quick Reference -- Cost Optimization

1. **Choose the right capacity mode** -- On-demand for unpredictable traffic; provisioned + auto-scaling for steady-state workloads
2. **Reserved capacity** -- Up to 77% discount for predictable provisioned capacity
3. **Use eventually consistent reads** -- 50% cheaper than strongly consistent (default for Query/Scan)
4. **Project only needed attributes** -- Smaller items = fewer RCU consumed
5. **Use TTL** -- Free deletions instead of consuming WCU
6. **Compress large attributes** -- Reduce item size to lower RCU/WCU consumption
7. **Use S3 for large objects** -- Keep DynamoDB items small
8. **GSI projection** -- Use KEYS_ONLY or INCLUDE (not ALL) to reduce GSI storage and write costs
9. **Batch operations** -- BatchWriteItem and BatchGetItem reduce per-request overhead
10. **Enable DynamoDB table class** -- Use STANDARD_INFREQUENT_ACCESS for tables with infrequent reads (up to 60% lower storage cost)

## Official Vendor Sources
Cite and fetch only these domains for Amazon DynamoDB; anything else needs owner vetting.
- Vendor: Amazon Web Services (AWS)
- Domains: `docs.aws.amazon.com`, `aws.amazon.com`
- Key pages: https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/EncryptionAtRest.html, https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/encryption.howitworks.html, https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/inter-network-traffic-privacy.html, https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/

## Post-Quantum Cryptography (PQC)

**Status (vendor docs, 2026-12-04):** Hybrid PQ key exchange is live on non-FIPS endpoints; clients must be updated. FIPS endpoints and DAX are "coming soon".

- Update AWS SDKs/CRT so clients negotiate PQ key exchange.

Read `references/encryption.md` for storage encryption, TLS settings, PQ status, actions and sources.
