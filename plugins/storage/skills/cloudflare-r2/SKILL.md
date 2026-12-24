---
name: cloudflare-r2
description: "Cloudflare R2 object storage administration and design: S3 API compatibility gaps, consistency, Standard and Infrequent Access classes, lifecycle rules, bucket locks, API tokens, temporary credentials, presigned URLs, public buckets and custom domains, jurisdictions, caching, event notifications, Super Slurper and Sippy migration, pricing. Use for \"Cloudflare R2\", \"R2 bucket\", \"r2.dev\", \"r2.cloudflarestorage.com\", \"S3 to R2\", \"Super Slurper\", \"Sippy\", \"R2 lifecycle\", \"bucket lock\", \"R2 presigned URL\", \"R2 pricing\", \"zero egress storage\". Do NOT use for choosing between Cloudflare products (cloudflare in cloud-platforms), cf or Wrangler command usage (cf-cli in cli-scripting), Amazon S3 (aws-s3), Google Cloud Storage (gcs), Azure Blob (azure-blob), self-hosted S3 (minio), or DNS and WAF rules (cloudflare-dns in networking, cloudflare-waf in security)."
license: MIT
---

# Cloudflare R2

R2 is S3-compatible object storage with free egress. Two facts shape every design:

1. **It has no versioning, no undelete and no replication.** A delete or overwrite is final.
2. **It speaks the S3 API, but not all of it.** Policies, ACLs, tags, Object Lock, KMS keys and archive classes are missing.

Facts here come from Cloudflare's docs as of 2026-12-24. Commands were checked against `cf` 1.4.0.

## Task Routing

| Request | Load |
|---|---|
| "Will my S3 app, SDK or backup tool work?", signature errors, multipart, checksums | `references/s3-compatibility.md` |
| Tokens, presigned URLs, public access, locks, CORS, logs, residency | `references/security-access.md` |
| Lifecycle, deletes, caching, events, monitoring, migration | `references/operations-migration.md` |
| Cost estimates, the 2027 price change, quotas | `references/pricing-limits.md` |
| Keys, TLS, compliance review, post-quantum | `references/encryption.md` |
| R2 or KV, D1, Durable Objects? | `cloudflare` skill in the cloud-platforms plugin |
| `cf` login, output, scripting | `cf-cli` skill in the cli-scripting plugin |
| Comparison across storage vendors | `overview` skill in this plugin |

Before you recommend anything, find out: stored size and object count, reads and writes per month, egress per month, object sizes, residency needs, and which S3 features the application calls.

## Architecture and Consistency

| Part | Role |
|---|---|
| Gateway | Entry point at every Cloudflare location; authenticates and routes |
| Metadata service | Built on Durable Objects; makes operations strongly consistent |
| Tiered read cache | Speeds up reads in front of storage |
| Storage | Encrypted data, spread over several data centers **in one region** |

- Reads, writes, deletes, metadata changes and lists are strongly consistent worldwide. A 200 means the data is on disk.
- Two things are not: permission changes (up to a minute), and anything served through a **custom domain with cache**, which can return old, deleted or missing objects until expiry or purge.
- The last writer to complete wins. Use `If-Match` or `If-None-Match: *` when writers compete.
- After a timed-out write, a 404 does not prove failure: the write can still commit. Retry conditionally.
- Design durability is 99.999999999% per year; the availability SLA is 99.9%.
- Keys are NFC-normalized, so two byte-different Unicode names can be one object.

| Interface | Use for |
|---|---|
| S3 API | Applications, SDKs, bulk transfer |
| Worker binding | Code on Cloudflare in the same account; no keys |
| REST API (`cf`, dashboard) | Configuration only: 1,200 requests per 5 minutes per account, about 300 MB per upload |
| Custom domain | Public or cached reads |

## Creating a Bucket

```bash
cf r2 buckets create --name media --location-hint weur            # best effort placement
cf r2 buckets create --name records --cf-r2-jurisdiction eu       # guaranteed residency
```

- **Location is permanent.** A jurisdiction cannot be changed, and a deleted and recreated name returns to its original location. Decide first, or migrate later.
- A location hint is a performance setting. Only a jurisdiction (`eu`, `us`, or `fedramp` for Enterprise) meets a residency requirement.
- A jurisdictional bucket has its own S3 endpoint (`<ACCOUNT_ID>.eu.r2.cloudflarestorage.com`), and every `cf r2 buckets`, `objects` and `temporary-credentials` command needs `--cf-r2-jurisdiction`. Super Slurper uses `--source-jurisdiction` and `--target-jurisdiction` instead. The same name can exist in two jurisdictions, so leaving out the flag can act on the wrong bucket.
- A jurisdiction rules out Local Uploads and Data Access Logs. Check the table in `references/security-access.md` first.

## Storage Classes and Lifecycle

| Class | S3 value | Minimum time | Retrieval fee | Use for |
|---|---|---|---|---|
| Standard | `STANDARD` | None | None | Default; anything read often or rewritten |
| Infrequent Access | `STANDARD_IA` | 30 days | $0.01 per GB | Large objects kept for months and rarely read |

- There is no archive class. For data that is almost never read, compare with the archive tiers in `aws-s3`, `azure-blob` and `gcs`.
- Lifecycle rules delete, move Standard to Infrequent Access, or abort multipart uploads. They match by prefix and by age or date. They cannot move objects back.
- Every bucket starts with a rule that aborts unfinished uploads after 7 days.
- **`replace` overwrites the whole rule set.** Fetch, edit, apply:

```bash
cf r2 buckets lifecycle get media > lifecycle.json
cf r2 buckets lifecycle replace media --body:file lifecycle.json --dry-run
cf r2 buckets lifecycle replace media --body:file lifecycle.json
```

- In this JSON `maxAge` is in **seconds** (86400 is one day). The S3 API uses days. A `30` in the wrong format deletes objects almost at once.
- An empty prefix matches the whole bucket. Never apply a delete rule without reading its prefix aloud to the person who owns the data.

## S3 Differences That Break Applications

| Difference | Consequence | Do this |
|---|---|---|
| Multipart parts must be **equal size**, except the last | Upload fails at completion with `InvalidPart` | Fix the part size in the client |
| Region is `auto` (`us-east-1` and empty also work) | Other regions fail signing | Set `auto` and the R2 endpoint |
| Streaming SigV4 is not supported (documented for the .NET and Java SDKs) | 403 `SignatureDoesNotMatch` | Turn off chunked encoding or payload signing |
| No versioning | "Restore previous version" does not exist | Locks and unique keys |
| No Object Lock | Backup tools that need S3 immutability fail | Bucket locks; confirm support with the tool's vendor |
| No bucket policies or ACLs | `public-read` uploads stay private, without an error | Tokens, custom domains |
| No tags | Tag-based lifecycle and access rules do nothing | Prefixes |
| No SSE-KMS | No customer key policy or key audit | SSE-C or client-side encryption |
| Notifications go to Queues only | No SNS, SQS or Lambda targets | Worker or HTTP pull consumer |
| Five checksum types; only CRC-64/NVME covers a whole multipart object | Whole-object SHA-256 checks fail | Use CRC-64/NVME, or store a hash as metadata |

**Do not trust the S3 "get" calls for governance.** Release notes describe dummy responses for calls such as `GetBucketVersioning` and `GetObjectLockConfiguration`. Success there does not show that a feature exists.

The full tables and SDK settings are in `references/s3-compatibility.md`.

## Access Model

| Need | Use | Watch for |
|---|---|---|
| A service reads or writes some buckets | Account API token, Object permission, named buckets | S3 API only; never an Admin token |
| Managing buckets | Admin token | Covers the whole account and can remove locks |
| A client needs several operations for a short time | Temporary credentials with a prefix | Up to 7 days; ends when the parent is revoked |
| One upload or download | Presigned URL | 1 second to 7 days; S3 endpoint only, not a custom domain; no `POST` forms |
| Public files | Custom domain | Connecting it makes the bucket public |
| Staff only | Custom domain behind Cloudflare Access | Create the Access application **first** |
| Signed links on your own domain | WAF HMAC validation | Pro plan or above; see `cloudflare-waf` |
| Quick test | `r2.dev` | Rate-limited; no cache, WAF or Access |

- **Turn off `r2.dev` whenever a custom domain is protected.** The two are independent, and the bucket stays open through the other address:

```bash
cf r2 buckets domains managed replace media --enabled false
```

- An access key secret made from an API token is the SHA-256 hex digest of the token value, not the value.
- Rolling a token breaks every client at once. Create a second token, move clients, then revoke.
- Protected objects can stay in cache after you change a policy. Send `Cache-Control: private` or `no-store`, and purge before you loosen a rule.

### Bucket locks

- A lock stops overwrite and delete by prefix, for a time, until a date, or indefinitely. It covers existing objects and beats lifecycle rules.
- It is **not** compliance-mode WORM: anyone with bucket configuration rights can remove the rule, and the published audit log events do not include lock changes.
- `cf r2 buckets locks replace` also replaces the whole set.
- `DeleteObjects` returns 200 even when locked keys were refused. Check the errors in the body.

## Performance and Caching

- Put the bucket near its writers. For writers in many regions, test Local Uploads (**beta**).
- Serve reads through a custom domain with Smart Tiered Cache. Files over 512 MB are not cached below Enterprise, and HTML and JSON need a Cache Rule.
- Put a version or hash in the key. It avoids purges, stale overwrites and cached 404s.
- One key accepts one write per second. Never use an object as a counter, lock or append log.
- 5xx errors mean too much concurrency on one bucket: back off, then shard over several buckets.
- Bandwidth is 100 Gbps up and 100 Gbps down **per account** by default, so sharding does not raise it.

## Event Notifications

```bash
cf r2 buckets event-notifications create <QUEUE_ID> --bucket-name media \
  --rules '[{"actions":["PutObject","CopyObject","CompleteMultipartUpload"],"prefix":"incoming/"}]'
```

- Always list all three create actions, or large multipart files arrive without an event.
- Delivery is at least once. Make consumers idempotent.
- Limits: 100 rules per bucket, 5,000 messages per second per queue. Overlapping rules are rejected.
- Never let a consumer write under a prefix that triggers it.

## Migration

| Situation | Approach |
|---|---|
| Source is live | Sippy on, move the application to R2, then Super Slurper with **skip existing**; delete in both places until Sippy is off |
| Source is rarely read | Super Slurper first, then Sippy for late arrivals |
| Azure Blob source | Sippy, or rclone for a bulk copy; Super Slurper does not list Azure |
| Objects over 1 TB, or in Glacier | rclone, after a restore; Super Slurper skips them |
| Leaving R2 | rclone or the S3 API; egress is free |

- **Super Slurper overwrites by default.** After cutover that replaces new R2 objects with old source copies, for good. Pass `--overwrite false`.
- **With Sippy on, a delete only in R2 is undone by the next read.** Delete in the source too.
- During Sippy, `ListObjects` shows only copied objects. Do not reconcile or clean up from a listing until the bulk copy is done.
- Sippy carries only `x-amz-meta-*` metadata. Check `Content-Type` before serving.
- Verify by size and your own hash. ETags can differ for identical content.

## Cost Rules

1. **Quote the right storage price.** Standard is $0.015 per GB-month. It becomes $0.0185 on 2027-01-01 for new pay-as-you-go subscriptions, on 2027-03-15 for existing ones, and at renewal for contracts. Nothing else changes.
2. Prices are the same on every Cloudflare plan. The free tier (10 GB-month, 1M Class A, 10M Class B) covers Standard only.
3. Egress is free on every path. Model operations: $4.50 per million Class A, $0.36 per million Class B.
4. **Listing is a Class A operation**, 12.5 times the price of a read. Keep an index in a database.
5. Usage rounds up to whole units, and Infrequent Access has no free tier. A few writes there cost $9.00.
6. Choose Infrequent Access only when less than about half of the data is read per month (derived at $0.015), objects are large, and they stay 30 days.
7. Raise the multipart part size: each part is a Class A operation.
8. Deletes are free, but an Infrequent Access object deleted early still bills 30 days.

### When R2 is the wrong choice

| Requirement | Better |
|---|---|
| Version history, undelete, or managed cross-region replication | `aws-s3`, `gcs` or `azure-blob` |
| Compliance-mode WORM that no administrator can remove | `aws-s3` Object Lock or `azure-blob` immutability |
| Customer-managed KMS keys with key policy and audit | `aws-s3`, `gcs` or `azure-blob` |
| Deep archive pricing | Archive tiers of those three |
| Fine-grained IAM conditions, tags or bucket policies | `aws-s3` |
| Compute in one cloud region reading the same data all day, little egress | That cloud's own object storage |
| Data must stay on your own hardware | `minio` or `ceph` |
| Complete access logs, including denied requests | A provider with full request logging; R2's log is best effort |
| File system or block semantics, or frequent small updates | File or block storage |

## Pitfalls

**A protected bucket is still public**
- Cause: `r2.dev` is on, or a cached copy survives. Access and WAF protect only the custom domain.
- Fix: turn off `r2.dev`, send `Cache-Control: no-store`, purge the hostname.

**`SignatureDoesNotMatch` with the right key**
- Cause: the raw token value used as the secret, chunked signing in the SDK, a different `Content-Type` from the signed one, or a rolled token.
- Fix: hash the token value with SHA-256, apply the SDK settings, sign and send the same header.

**An uploaded file does not appear on the site**
- Cause: a 404 was cached (3 minutes by default), or an older version was.
- Fix: purge, and use versioned keys.

**Deleted objects come back**
- Cause: Sippy copies them again from the source.
- Fix: delete at the source, or finish the migration and disable Sippy.

**Multipart upload fails at the last step**
- Cause: parts of different sizes, or a failed re-upload of a part.
- Fix: use one fixed part size. Upload the lost part again.

**A lifecycle rule vanished, or unfinished uploads pile up**
- Cause: `lifecycle replace` with a partial file.
- Fix: keep the full rule set in source control and include the multipart rule.

**The bucket cannot be emptied**
- Cause: any lock rule, or event notifications (409, 10083).
- Fix: remove those rules, or delete the objects in batches to keep the notifications.

**A script reports success but objects remain**
- Cause: `DeleteObjects` returned 200 with per-key errors.
- Fix: parse the response body.

**A cost spike without more traffic**
- Cause: a sync job that lists, tiny multipart parts, or small objects in Infrequent Access.
- Fix: group `r2OperationsAdaptiveGroups` by `actionType` and change the biggest one.

## Official Vendor Sources
Cite and fetch only these domains for Cloudflare R2; anything else needs owner vetting.
- Vendor: Cloudflare
- Domains: `developers.cloudflare.com`, `blog.cloudflare.com`
- Key pages: https://developers.cloudflare.com/r2/api/s3/api/, https://developers.cloudflare.com/r2/pricing/, https://developers.cloudflare.com/r2/reference/data-security/, https://developers.cloudflare.com/r2/buckets/bucket-locks/, https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Cloudflare accepts hybrid X25519MLKEM768 from clients to public R2 buckets over TLS 1.3, when the client offers it. Certificates still use classical signatures. Traffic from a Worker to R2 runs on Cloudflare's internal network, where most connections are hybrid and some are not yet. Objects at rest use AES-256, which this migration does not replace. Cloudflare targets 2027 for full coverage.

- Always check the S3 endpoint with your own client, because the status page names public buckets and not `r2.cloudflarestorage.com`.
- Always set `minTLS` on the R2 custom domain itself. The zone's minimum does not apply to it, and post-quantum key agreement needs TLS 1.3.
- Never send SSE-C keys over a connection you have not checked: only TLS protects the key in the header.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/s3-compatibility.md` -- Unsupported operations and replacements, SDK settings, checksums, multipart, conditional writes, extensions, Terraform. Read before porting an application.
- `references/security-access.md` -- Tokens, temporary credentials, presigned URLs, public access, locks, CORS, logging, jurisdictions. Read before exposing or locking a bucket.
- `references/operations-migration.md` -- Lifecycle, class changes, deletion, caching, events, monitoring, Super Slurper and Sippy. Read before any bulk change.
- `references/pricing-limits.md` -- Prices, the 2027 change, rounding, break-even, limits. Read before giving a cost figure.
- `references/encryption.md` -- Encryption at rest and in transit, SSE-C, post-quantum status. Read for security reviews.

## Diagnostic Script

- `scripts/01-bucket-governance-audit.sh` -- Read-only table per bucket: `r2.dev` exposure, weakest custom-domain TLS, lock rules, delete rules. Needs `cf` and `jq`. A `?` means unknown, never safe.

## Sources

- https://developers.cloudflare.com/r2/how-r2-works/
- https://developers.cloudflare.com/r2/reference/consistency/
- https://developers.cloudflare.com/r2/reference/durability/
- https://developers.cloudflare.com/r2/reference/data-location/
- https://developers.cloudflare.com/r2/api/s3/api/
- https://developers.cloudflare.com/r2/api/tokens/
- https://developers.cloudflare.com/r2/api/s3/presigned-urls/
- https://developers.cloudflare.com/r2/api/s3/temporary-credentials/
- https://developers.cloudflare.com/r2/buckets/storage-classes/
- https://developers.cloudflare.com/r2/buckets/object-lifecycles/
- https://developers.cloudflare.com/r2/buckets/bucket-locks/
- https://developers.cloudflare.com/r2/buckets/public-buckets/
- https://developers.cloudflare.com/r2/buckets/local-uploads/
- https://developers.cloudflare.com/r2/buckets/event-notifications/
- https://developers.cloudflare.com/r2/data-migration/super-slurper/
- https://developers.cloudflare.com/r2/data-migration/sippy/
- https://developers.cloudflare.com/r2/data-migration/migration-strategies/
- https://developers.cloudflare.com/r2/platform/limits/
- https://developers.cloudflare.com/r2/platform/release-notes/
- https://developers.cloudflare.com/r2/platform/troubleshooting/
- https://developers.cloudflare.com/r2/pricing/
- https://developers.cloudflare.com/changelog/post/2026-12-08-r2-pricing-update/
- https://developers.cloudflare.com/cache/interaction-cloudflare-products/r2/
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/
- `cf` 1.4.0 help output and dry runs, run locally 2026-12-24

Fetched: 2026-12-24
