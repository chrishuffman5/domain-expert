# R2 Operations and Migration

Read for lifecycle rules, storage class changes, deleting data, caching, uploads, events, monitoring and moving data in or out. Command syntax and authentication for `cf` belong to the `cf-cli` skill in the cli-scripting plugin.

## Protecting data without versioning

> Source: https://developers.cloudflare.com/r2/objects/delete-objects/

R2 has no versioning, no undelete and no replication feature in its docs. **A delete or an overwrite is final and visible worldwide at once.** Plan for that:

| Risk | Control |
|---|---|
| Accidental delete or overwrite | Bucket lock on the prefix; write unique keys (hash, UUID or date) and keep the current name in a database |
| Two writers on one key | `If-Match` with the ETag; `If-None-Match: *` for create-once |
| Bad lifecycle rule | Review the full rule set before each replace; keep it in source control |
| Stolen or misused token | Object token per bucket; a second copy in another account |
| Loss of a region or account | Copy to a second bucket or provider; nothing does this for you |

> Source: https://developers.cloudflare.com/r2/reference/durability/

- The design durability is 99.999999999% per year, with copies spread over several data centers in one region. It does not protect against deletion. The availability SLA is 99.9%.

## Lifecycle rules

> Source: https://developers.cloudflare.com/r2/buckets/object-lifecycles/

- Actions: delete, move to Infrequent Access, abort unfinished multipart uploads. Conditions: age or date, and prefix. Up to 1,000 rules. No filter on tag or size is documented.
- Every bucket starts with one rule that aborts multipart uploads after seven days.
- Deletion usually happens within 24 hours of expiry, later on large buckets. Existing objects may take longer to pick up a new rule.
- If delete and transition fall within 24 hours of each other, delete wins.
- Each transition costs one Class A operation per object.
- **`cf r2 buckets lifecycle replace` overwrites the whole set.** Leave out a rule and it is gone, including the multipart rule.

> Source: https://developers.cloudflare.com/r2/buckets/delete-buckets/

```bash
cf r2 buckets lifecycle get my-bucket > lifecycle.json      # keep a copy, then edit "rules"
cf r2 buckets lifecycle replace my-bucket --body:file lifecycle.json --dry-run
cf r2 buckets lifecycle replace my-bucket --body:file lifecycle.json
```

```json
{"id": "expire-tmp", "enabled": true, "conditions": {"prefix": "tmp/"},
 "deleteObjectsTransition": {"condition": {"type": "Age", "maxAge": 604800}}}
```

- **`maxAge` is in seconds** in this format: the docs use 86400 for one day. The S3 API uses `Days`. Writing `30` here instead of 2592000 makes objects expire almost at once.
- An empty `prefix` matches every object. Check it twice on any rule with `deleteObjectsTransition`.
- `--dry-run` shows the request. It does not list the objects a rule would delete, so list the prefix yourself.
- A lifecycle rule also deletes new uploads that match, which matters when one is used to empty a bucket.

## Changing storage class

> Source: https://developers.cloudflare.com/r2/buckets/storage-classes/

| Change | How |
|---|---|
| New objects | `cf r2 buckets edit <bucket> --cf-r2-storage-class InfrequentAccess`, or per upload |
| Standard to Infrequent Access, by age | Lifecycle rule |
| Infrequent Access to Standard | Not possible with lifecycle. `CopyObject` onto itself with `x-amz-storage-class: STANDARD`, or a bucket job |

- Changing the bucket default does not touch existing objects.
- `cf` 1.4.0 also has `cf r2 buckets jobs create <bucket> --job-type storageClassMigration --source-storage-class InfrequentAccess --destination-storage-class Standard`, which moves **every** object in the bucket. It appears only in the tool's help, not in the R2 docs.
- Reading or copying out of Infrequent Access costs a retrieval fee, and the 30-day minimum still applies.

## Emptying and deleting

> Source: https://developers.cloudflare.com/r2/buckets/delete-buckets/

- Simplest: the dashboard's **Empty** button, or a background job. Both are irreversible.

```bash
cf r2 buckets jobs create my-bucket --job-type prefixDelete --prefix "tmp/" --dry-run   # prefix must end in /
cf r2 buckets jobs get <JOB_ID> --bucket-name my-bucket
```

- **`--prefix ""` empties the whole bucket.** In scripts, refuse to run when the prefix variable is empty.
- Stop writes and abort multipart uploads first. A bucket with event notifications returns 409 (10083) when you try to empty it, and any lock rule blocks emptying.
- On a bucket with an Iceberg catalog, never delete files directly: it can corrupt the catalog. The `--cf-r2-data-catalog-check` option is meant to make the job refuse such a bucket, but it takes a value that the docs do not state. Do not rely on it: check for a catalog yourself first.
- Deleting a bucket needs it empty, and removes its CORS, lifecycle, notifications and custom domains. Remove the custom domain yourself to avoid a dangling DNS record. `cf` help adds that unfinished uploads and notification rules make the delete fail, while the docs say notifications are removed with the bucket.

## Performance and caching

> Source: https://developers.cloudflare.com/r2/how-r2-works/

- Reads go gateway, metadata, tiered read cache, then storage in the bucket's region. Put the bucket near its writers and its uncached readers.
- Custom domain with cache: hits skip the R2 gateway. Turn on Smart Tiered Cache so that one upper tier near the bucket absorbs misses.

> Source: https://developers.cloudflare.com/cache/interaction-cloudflare-products/r2/

| Cache fact | Value |
|---|---|
| Largest cached file | 512 MB on Free, Pro and Business; 5 GB on Enterprise, 200 GB with Origin Range Requests |
| File types | A default list of extensions. HTML and JSON need a Cache Rule |
| Default edge lifetime | 200: 120 minutes; 404: 3 minutes, when no `Cache-Control` is sent |

- A cached 404 hides a new upload for that time. A cached object survives delete and overwrite. Version the key in the URL, or purge.
- The S3 API and Worker bindings do not use this cache, so they always see the current object.

> Source: https://developers.cloudflare.com/r2/platform/troubleshooting/

- 5xx errors usually mean too many concurrent requests on one bucket, and can slow every request to it. Back off with jitter, lower concurrency, then shard over several buckets by key hash. No requests-per-second figure per bucket is published.
- One key takes one write per second; more returns 429. Never use one object as a counter, lock or log.

> Source: https://developers.cloudflare.com/r2/buckets/local-uploads/

- **Local Uploads (beta)** writes near the client, then copies to the bucket's region. The object is readable at once. It suits writers in many regions, costs nothing extra, and is not available in a jurisdiction. Reads near the bucket can be slower until the copy finishes.

> Source: https://developers.cloudflare.com/r2/examples/aws/boto3/

- With boto3 and files of several gigabytes, call the low-level multipart API with a thread pool. `max_concurrency` gains little beyond about 10 threads. The example uses 16 MiB parts and 10 workers.

## Event notifications

> Source: https://developers.cloudflare.com/r2/buckets/event-notifications/

- Notifications go to Cloudflare Queues only. Consume with a Worker, or over HTTP pull from outside Cloudflare.

| Limit | Value |
|---|---|
| Rules per bucket | 100 |
| Messages per queue | 5,000 per second. Split rules over queues above that |

```bash
cf r2 buckets event-notifications create <QUEUE_ID> --bucket-name my-bucket \
  --rules '[{"actions":["PutObject","CopyObject","CompleteMultipartUpload"],"prefix":"incoming/"}]'
```

- Always list all three create actions. With `PutObject` alone, large files arrive silently, because they finish with `CompleteMultipartUpload`.
- Delete events come from `DeleteObject` and `LifecycleDeletion`, and carry no size or ETag.
- Overlapping rules for the same action are rejected.
- Queues deliver at least once. Make the consumer idempotent on bucket, key and ETag. Write results to another bucket or an excluded prefix, or the consumer triggers itself.
- `event-notifications delete` without `--rule-ids` removes all rules for that bucket and queue.

## Monitoring

> Source: https://developers.cloudflare.com/r2/platform/metrics-analytics/

- GraphQL datasets: `r2OperationsAdaptiveGroups` (by action and status code), `r2StorageAdaptiveGroups` (size, objects, pending uploads), `r2BandwidthUsageAdaptiveGroups` (bytes and the account limit). One query covers up to 31 days.
- Alert on 429 and 5xx, on a falling `objectCount`, and on a rising `uploadCount` (unfinished uploads).
- Bandwidth data leaves out transfers under 100 KiB. Prefix the bucket name with the jurisdiction (`eu_my-bucket`).

## Migrating to R2

> Source: https://developers.cloudflare.com/r2/data-migration/

| | Super Slurper | Sippy | rclone |
|---|---|---|---|
| Model | One bulk job | Copy on first read | You run it |
| Sources | S3, GCS, R2, S3-compatible | S3, GCS, Azure Blob, S3-compatible | Any it supports |
| Largest object | 1 TB; larger are skipped | Not stated | R2's limit |
| Existing objects | **Overwritten by default** | Left alone | Your flags |
| Charge | Free, plus Class A operations; source egress applies | Free, plus operations; uses reads you already pay for | R2 operations; source egress applies |

> Source: https://developers.cloudflare.com/r2/data-migration/super-slurper/

- **Set overwrite off once R2 takes live writes.** The default replaces newer R2 objects with old source copies, and there is no version to restore: choose "Skip" in the dashboard, or `--overwrite false`.
- S3 Glacier objects (except Glacier Instant Retrieval) and Intelligent-Tiering Deep Archive objects are skipped and logged. Restore them first and copy separately.
- The job does not delete source objects, and may miss objects written after it lists the source.
- Run up to three jobs at once per account, split by prefix so that one failure does not stop the rest.

```bash
cf r2 super-slurper jobs create --source-vendor s3 --source-bucket old --source-region us-east-1 \
  --source-secret-access-key-id "$SRC_ID" --source-secret-secret-access-key "$SRC_KEY" \
  --target-vendor r2 --target-bucket my-bucket \
  --target-secret-access-key-id "$R2_ID" --target-secret-secret-access-key "$R2_KEY" \
  --overwrite false --dry-run
cf r2 super-slurper jobs progress <JOB_ID>
```

> Source: https://developers.cloudflare.com/r2/data-migration/sippy/

- Sippy acts on `GetObject` (copies) and `HeadObject` (reads metadata, no copy). Everything else sees R2 only, so **a listing shows only what has been copied**.
- **Deletes come back.** Delete only in R2, and the next read copies the object from the source again. Delete in both places.
- Later changes in the source are not picked up after the first copy.
- Only `x-amz-meta-*` metadata is carried over; the docs say the rest is omitted. Check `Content-Type` and `Cache-Control` before serving.
- Disabling Sippy turns every uncopied object into a 404. Finish the bulk copy first.

### Cutover with a live source

> Source: https://developers.cloudflare.com/r2/data-migration/migration-strategies/

1. Enable Sippy and send reads and writes to R2. Until step 4 is done, make every application delete in the source **and** in R2, or the object is copied back.
2. Run Super Slurper with **skip existing**.
3. Resolve skipped and failed objects from the log. Compare counts, sizes and a sample of content.
4. When the job has finished, disable Sippy. From then on, keep the source read-only until you no longer need a rollback.

If the source is rarely read, run Super Slurper first and then enable Sippy to catch late arrivals.

- **Never verify with ETags.** Both tools may use different part sizes, so ETags can differ for identical content. Compare size plus your own hash.
- Scope source keys to read-only on one bucket.
- Bucket settings are not covered in the migration docs: rebuild lifecycle, CORS, access rules and event triggers yourself.
- To leave R2, use rclone or the S3 API. Egress is free, and Super Slurper only writes to R2.

## Sources

- https://developers.cloudflare.com/r2/how-r2-works/
- https://developers.cloudflare.com/r2/reference/durability/
- https://developers.cloudflare.com/r2/buckets/object-lifecycles/
- https://developers.cloudflare.com/r2/buckets/storage-classes/
- https://developers.cloudflare.com/r2/buckets/delete-buckets/
- https://developers.cloudflare.com/r2/buckets/event-notifications/
- https://developers.cloudflare.com/r2/buckets/local-uploads/
- https://developers.cloudflare.com/r2/objects/delete-objects/
- https://developers.cloudflare.com/r2/platform/metrics-analytics/
- https://developers.cloudflare.com/r2/platform/troubleshooting/
- https://developers.cloudflare.com/r2/data-migration/
- https://developers.cloudflare.com/r2/data-migration/super-slurper/
- https://developers.cloudflare.com/r2/data-migration/sippy/
- https://developers.cloudflare.com/r2/data-migration/migration-strategies/
- https://developers.cloudflare.com/r2/examples/aws/boto3/
- https://developers.cloudflare.com/cache/interaction-cloudflare-products/r2/
- https://developers.cloudflare.com/cache/how-to/configure-cache-status-code/
- https://developers.cloudflare.com/basin-catalog/deleting-data/
- https://developers.cloudflare.com/queues/reference/delivery-guarantees/
- `cf` 1.4.0 help output and dry runs, run locally 2026-12-24

Fetched: 2026-12-24
