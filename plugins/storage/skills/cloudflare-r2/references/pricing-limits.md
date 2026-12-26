# R2 Pricing and Limits

Prices checked (this file, unless noted) 2026-12-26: https://developers.cloudflare.com/r2/pricing/

Read before giving a cost figure or sizing a workload. Prices in US dollars.

## Prices

> Source: https://developers.cloudflare.com/r2/pricing/

| | Standard | Infrequent Access |
|---|---|---|
| Storage per GB-month | **$0.015 now, $0.0185 in 2027** (dates below) | $0.01 |
| Class A operations, per million | $4.50 | $9.00 |
| Class B operations, per million | $0.36 | $0.90 |
| Retrieval, per GB | None | $0.01 |
| Egress to the Internet | Free | Free |
| Minimum storage time | None | 30 days |
| Free each month | 10 GB-month, 1M Class A, 10M Class B | None |

- There is one public price table for pay-as-you-go accounts. It does not vary with the zone plan or the Workers plan. Contract customers pay their contract rates.
- You need an R2 subscription on the account before you can create API tokens.
- Buckets: the first 100,000 are included, then $0.10 per bucket per month.

## The 2027 Standard storage increase

> Source: https://developers.cloudflare.com/changelog/post/2026-12-08-r2-pricing-update/

| Customer | $0.0185 per GB-month applies from |
|---|---|
| New pay-as-you-go, or re-subscribing on or after 2027-01-01 | The start of the subscription |
| Existing pay-as-you-go, subscribed before 2027-01-01 | 2027-03-15 |
| Contract | The next renewal |

- Only Standard storage changes. Operations, retrieval, Infrequent Access and egress stay the same.
- Do not cancel and re-subscribe in early 2027: it ends the old rate at once.
- The pricing page already shows $0.0185 in its table and examples. Until the dates above, bills use $0.015.
- The increase is about 23%. 100 TB (100,000 GB) goes from $1,500 to $1,850 a month before the free tier (derived).

## What counts as what

> Source: https://developers.cloudflare.com/r2/pricing/

| Class | Operations |
|---|---|
| A | `ListBuckets`, `PutBucket`, `ListObjects`, `PutObject`, `CopyObject`, all multipart create, part, copy, complete and list calls, lifecycle transitions, writes of CORS, lifecycle and encryption settings |
| B | `GetObject`, `HeadObject`, `HeadBucket`, reads of bucket settings, `UsageSummary` |
| Free | `DeleteObject`, `DeleteBucket`, `AbortMultipartUpload` |

- **Listing is Class A**, 12.5 times the price of a read (derived). Keep an index in a database instead of listing in request paths, and check sync tools that list on every run.
- Failed authentication and authorization (401, 403) are not billed. A request that passes and then fails is: a `PutObject` with 412 or 400 counts as Class A.
- Data Access Logs are billed separately, under Cloudflare Observability.
- A custom domain with caching cuts Class B charges, because hits do not reach R2.

## Rounding

> Source: https://developers.cloudflare.com/r2/pricing/

- Usage is rounded **up** to the next unit: one million operations, 1 GB-month, 1 GB retrieved. 1,000,001 operations bill as two million.
- Storage is the average of each day's **peak** over 30 days, so a short-lived spike counts for its full day.
- Infrequent Access has no free tier, so a few writes and reads cost a full unit of each: $9.00 plus $0.90. Cloudflare's own example charges $9.00 for 1,000 writes. Do not use it for small buckets.

## Infrequent Access or Standard

> Source: https://developers.cloudflare.com/r2/buckets/storage-classes/

Derived from the prices above, storage and retrieval only:

| Standard price | Saving per GB-month | Infrequent Access loses when you read more than |
|---|---|---|
| $0.015 | $0.005 | 50% of the stored data per month |
| $0.0185 | $0.0085 | 85% of the stored data per month |

- Operations cost at least twice as much, so many small objects shift the balance back to Standard.
- A transition costs one Class A operation per object. At $4.50 per million and a saving of $0.0085 per GB, an object of 1 MB needs about half a month to repay it, and one of 10 KB about 53 months. The docs do not say which class's Class A price applies to a transition.
- Deleting, moving or **replacing** an object before 30 days still bills 30 days. Never use it for files that are rewritten.
- R2 has no archive class. Its lowest price is $0.01 per GB-month.

## Worked example

> Source: https://developers.cloudflare.com/r2/pricing/

1,000 objects of 1 GB, each read 1,000 times in a month:

| | Standard at $0.0185 | Standard at $0.015 (derived) |
|---|---|---|
| Storage, 990 GB-months after the free tier | $18.32 | $14.85 |
| Class A, 1,000 | $0.00 | $0.00 |
| Class B, 1 million | $0.00 | $0.00 |
| Egress, 1,000,000 GB | $0.00 | $0.00 |

The $18.32 total is Cloudflare's own example. The last row is why R2 is chosen; with little egress, the comparison is storage and operations only.

## Migration charges

> Source: https://developers.cloudflare.com/r2/pricing/

- Super Slurper and Sippy are free. You pay the operations they make in R2, and your source provider's request and egress charges.
- Super Slurper copies objects under 100 MiB in one Class A operation. Sippy does so under 200 MiB. Larger objects use multipart and cost more operations.

## Limits

> Source: https://developers.cloudflare.com/r2/platform/limits/

| Limit | Value |
|---|---|
| Storage and objects per bucket | Unlimited |
| Buckets per account | 1,000,000 by default |
| Object size | 5 TiB nominal, 4.995 TiB in practice |
| Single upload or one part | 5 GiB nominal, 4.995 GiB in practice |
| Parts per upload | 10,000 |
| Key length | 1,024 bytes |
| Metadata per object | 8,192 bytes |
| Writes to one key | 1 per second, then 429 |
| Bucket management operations | 50 per second per bucket |
| Custom domains per bucket | 100 |
| Bandwidth per account | 100 Gbps up and 100 Gbps down by default |
| Cloudflare REST API | 1,200 requests per 5 minutes, all R2 operations on the account |
| Lifecycle rules, lock rules | 1,000 each per bucket |
| Event notification rules | 100 per bucket |
| Bucket name | 3 to 63 characters: lowercase letters, digits, hyphens |

- **Bandwidth is per account, not per bucket.** Sharding buckets does not raise it. Over the limit R2 slows requests, and returns 429 to new ones only when too many run at once. Ask for more under account limits, or buy reserved bandwidth in steps of 100 Gbps.
- **Do not move bulk data through `cf r2 objects put`, the dashboard or Wrangler.** They use the REST API. `cf` help gives 300 MB per upload, the Wrangler docs 315 MB. Use the S3 API, rclone or a binding.
- A Worker in front of R2 has its own request body limit (100 MB on Free and Pro). Send large uploads directly to R2.

## Gaps

- No per-bucket or per-prefix requests-per-second figure is published.
- The pages read give no price for reserved bandwidth.
- Whether an object at exactly 5 TiB is accepted: the limits page says no (4.995 TiB), the error page says 5 TiB.

## Sources

- https://developers.cloudflare.com/r2/pricing/
- https://developers.cloudflare.com/changelog/post/2026-12-08-r2-pricing-update/
- https://developers.cloudflare.com/r2/buckets/storage-classes/
- https://developers.cloudflare.com/r2/platform/limits/
- https://developers.cloudflare.com/r2/buckets/object-lifecycles/
- https://developers.cloudflare.com/r2/buckets/bucket-locks/
- https://developers.cloudflare.com/r2/buckets/event-notifications/
- https://developers.cloudflare.com/r2/buckets/create-buckets/
- https://developers.cloudflare.com/r2/objects/upload-objects/
- https://developers.cloudflare.com/r2/api/error-codes/
- https://developers.cloudflare.com/observability/pricing/
- https://developers.cloudflare.com/workers/platform/limits/
- `cf` 1.4.0 help output, run locally 2026-12-24

Fetched: 2026-12-24
