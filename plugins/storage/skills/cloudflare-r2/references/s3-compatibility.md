# R2 S3 API Compatibility

Read before pointing an existing S3 application, backup tool or Terraform module at R2. The S3 skill for the source side is `aws-s3`.

## Endpoint, region and signing

> Source: https://developers.cloudflare.com/r2/api/s3/api/

- Endpoint: `https://<ACCOUNT_ID>.r2.cloudflarestorage.com`. For a bucket in a jurisdiction: `https://<ACCOUNT_ID>.<eu|us|fedramp>.r2.cloudflarestorage.com`.
- Region is `auto`. An empty value and `us-east-1` are aliases for it, for tools that insist on a region. The same applies to `LocationConstraint` on `CreateBucket`, which also takes a location hint such as `WNAM`.
- Authentication is AWS Signature Version 4 with an access key pair from an R2 API token. Path-style and virtual-hosted-style addresses both work.

> Source: https://developers.cloudflare.com/r2/platform/release-notes/

- `GetBucketLocation` always returns `auto` (note of 2022-05-16), so tools cannot learn the real location from it.

## Not implemented, and what to use instead

> Source: https://developers.cloudflare.com/r2/api/s3/api/

| S3 feature | R2 status | Use instead |
|---|---|---|
| Versioning (`PutBucketVersioning`, `GetBucketVersioning`), MFA delete | Not implemented | Bucket locks, unique keys per write, or a second bucket |
| Object Lock (`PutObjectLockConfiguration`, retention and legal-hold headers) | Not implemented | Bucket locks: per bucket and prefix, not per object |
| Replication (`PutBucketReplication`) | Not implemented | Copy with event notifications and a Worker, or a scheduled sync |
| Bucket policy, ACLs, ownership controls, public access block | Not implemented | API token scopes; custom domain and `r2.dev` settings |
| Object and bucket tagging, `x-amz-tagging` | Not implemented | Key prefixes or custom metadata; lifecycle and locks match prefixes only |
| SSE-KMS: `x-amz-server-side-encryption`, `-aws-kms-key-id`, `-context`, `-bucket-key-enabled` (the SSE-C `-customer-*` headers do work) | Not implemented | Automatic encryption, or SSE-C |
| `PutBucketNotification*` | Not implemented | R2 event notifications to Cloudflare Queues |
| `PutBucketLogging` | Not implemented | Data Access Logs (best effort, no failed requests) |
| Website hosting, `x-amz-website-redirect-location` | Not implemented | Custom domain plus rules or a Worker |
| Inventory, analytics, metrics, Intelligent-Tiering, acceleration, request payer | Not implemented | GraphQL analytics; one lifecycle transition to Infrequent Access; Local Uploads (beta) |
| `x-amz-expected-bucket-owner` | Not implemented on any operation | Do not rely on it as a guard against the wrong account |

> Source: https://developers.cloudflare.com/r2/platform/release-notes/

- **A successful `GetBucketVersioning` or `GetObjectLockConfiguration` response proves nothing.** In 2022 R2 added dummy responses for these and for `GetBucketReplication`, `GetBucketTagging` and `GetBucketAcl`, imitating a new S3 bucket. The current compatibility page lists them as not implemented. Never let an audit pass on these calls.
- `x-amz-acl: public-read` is accepted without an error (note of 2022-11-30) and the ACL feature is not implemented. An upload that "sets" public access stays private.
- `CreateBucket` with `x-amz-bucket-object-lock-enabled: true` is rejected; `false` is accepted.
- Unsupported search parameters on `ListObjects` and `ListObjectsV2` return `501 Not Implemented`.

## Implemented operations

> Source: https://developers.cloudflare.com/r2/api/s3/api/

| Level | Operations |
|---|---|
| Bucket | `ListBuckets`, `HeadBucket`, `CreateBucket`, `DeleteBucket`, `GetBucketLocation`, `GetBucketEncryption`; get, put and delete CORS; get and put lifecycle configuration |
| Object | `HeadObject`, `GetObject`, `PutObject`, `CopyObject`, `DeleteObject`, `DeleteObjects`, `ListObjects`, `ListObjectsV2` |
| Multipart | `CreateMultipartUpload`, `UploadPart`, `UploadPartCopy`, `CompleteMultipartUpload`, `AbortMultipartUpload`, `ListMultipartUploads`, `ListParts` |

- Storage class values are `STANDARD` and `STANDARD_IA` only. Remove Glacier and One Zone classes from ported lifecycle rules and upload code.
- `UploadPartCopy` ignores source conditions: the `x-amz-copy-source-if-*` headers are not implemented there. They work on `CopyObject`.
- Prefer `ListObjectsV2`. `DeleteObjects` takes up to 1,000 keys.

## Client settings that prevent 403 errors

> Source: https://developers.cloudflare.com/r2/examples/aws/

| Client | Required setting | Without it |
|---|---|---|
| AWS CLI, boto3, JavaScript, Go | Endpoint URL and region `auto` | The request goes to AWS |
| Java SDK v2 | `S3Configuration.builder().chunkedEncodingEnabled(false)`; the example also sets path-style access | HTTP 403 signature mismatch on `putObject` |
| .NET SDK v3 | `DisablePayloadSigning = true` and `DisableDefaultChecksumValidation = true` on each upload | R2 does not support the streaming SigV4 that the SDK uses |
| rclone | v1.59 or later, `provider = Cloudflare`; add `no_check_bucket = true` with an object-level token | HTTP 401 on old versions; bucket-check errors with scoped tokens |
| JavaScript SDK v3 inside a Worker | `nodejs_compat`; XML-parsing calls can still fail with `DOMParser is not defined` | Prefer the R2 binding |

```bash
aws s3api list-objects-v2 --bucket my-bucket \
  --endpoint-url https://<ACCOUNT_ID>.r2.cloudflarestorage.com
```

```ini
[r2]
type = s3
provider = Cloudflare
access_key_id = <ACCESS_KEY_ID>
secret_access_key = <SECRET_ACCESS_KEY>
endpoint = https://<ACCOUNT_ID>.r2.cloudflarestorage.com
acl = private
no_check_bucket = true
```

- When a new SDK version suddenly returns signature or checksum errors, look first at its default payload signing and checksum behavior. The table lists only clients that need a special setting. Test any other SDK with a real upload before rollout.
- The binding is the better choice inside a Worker in the same account: no keys to manage.

## Checksums

> Source: https://developers.cloudflare.com/r2/api/s3/api/

| Algorithm | `FULL_OBJECT` | `COMPOSITE` |
|---|---|---|
| CRC-64/NVME | Yes | No |
| CRC-32, CRC-32C, SHA-1, SHA-256 | No | Yes |

- Use CRC-64/NVME when you need one checksum for a whole multipart object. The other four give a checksum of part checksums, which changes with part size.
- `x-amz-checksum-algorithm` is not implemented on `CopyObject`, or on the CORS and lifecycle writes.
- A `Content-MD5` that does not match returns `400 BadDigest`, and the attempt is billed as a Class A operation.

## Multipart rules

> Source: https://developers.cloudflare.com/r2/objects/upload-objects/

| Rule | Value |
|---|---|
| Part size | 5 MiB to 5 GiB; the last part may be smaller |
| Parts | Up to 10,000 |
| **Equal parts** | Every part except the last must be the same size |
| Unfinished uploads | Aborted after 7 days by default |

- **Equal part size is the rule that breaks ported code.** Since 2022-10-28 it is checked at completion, so the whole upload runs and then fails with `InvalidPart` (10048). Buffer adaptive or stream-driven uploaders to a fixed part size.
- Size parts for the largest object: 10,000 parts of 5 MiB hold about 48.8 GiB. Bigger objects need bigger parts.
- Uploading the same part number again replaces the part. If the second attempt fails, the first copy is lost too: upload that part again before completing.
- A multipart ETag is the MD5 of the concatenated part MD5s, then a hyphen and the part count. Never compare it with a file's MD5.

> Source: https://developers.cloudflare.com/r2/examples/rclone/

- A multipart upload costs at least three Class A operations. Raise `--s3-upload-cutoff` and `--s3-chunk-size` together (for example `100M`) to cut the count, at the price of larger retries.

## Conditional writes

> Source: https://developers.cloudflare.com/r2/api/s3/conditional-operations/

- `If-Match`, `If-None-Match`, `If-Modified-Since` and `If-Unmodified-Since` work on `PutObject` and `CompleteMultipartUpload`, evaluated atomically with the commit. `If-None-Match: *` gives create-once semantics.
- Always send the condition on `CompleteMultipartUpload`. On `CreateMultipartUpload` it is only checked at the start, and the finished upload can still overwrite an object created in between.
- A failed condition on completion aborts the upload and discards its parts. A `409 ObjectLockedByBucketPolicy` does not.
- To make `CopyObject` conditional on the destination, use the R2 headers `cf-copy-destination-if-match`, `-if-none-match`, `-if-modified-since` and `-if-unmodified-since`. **Beta**, and not atomic with the source conditions.
- After a timeout, do not trust a 404. The write may still commit. For creates, send `If-None-Match: *` and a unique `x-amz-meta-write-id` on the **first** attempt, retry with the same headers, and compare that value if you get 412. This does not work for overwrites, where the existing object always gives 412.

## R2 extensions

> Source: https://developers.cloudflare.com/r2/api/s3/extensions/

- `cf-create-bucket-if-missing: true` on `PutObject` or `CreateMultipartUpload` creates the bucket implicitly. Avoid it in production clients: a typo in the bucket name creates a new bucket instead of failing.
- `x-amz-metadata-directive: MERGE` keeps source metadata and overrides the keys you send. It cannot remove a key; use `REPLACE`.
- `ListBuckets` pages at 1,000 and accepts `prefix`, `start-after`, `continuation-token` and `max-keys`, or the same as `cf-` headers.
- Metadata values may be Unicode through RFC 2047 encoding. Metadata **keys** with Unicode are dropped from S3 responses, and `x-amz-missing-meta` gives the number dropped.
- HTTP `100 Continue` is not supported.

> Source: https://developers.cloudflare.com/r2/reference/unicode-interoperability/

- Keys are NFC-normalized, so two keys that S3 keeps apart by byte sequence become one object in R2. Check for collisions before migrating names from Linux or macOS file systems. Byte-oriented keys need a request to the account team.

## Terraform

> Source: https://developers.cloudflare.com/r2/examples/terraform-aws/

- With the AWS provider, set `skip_credentials_validation`, `skip_region_validation` and `skip_requesting_account_id` to `true`, and set `endpoints.s3`. It manages the bucket, CORS and lifecycle.
- The Cloudflare provider example (`cloudflare_r2_bucket`, provider `~> 4`) says it manages buckets only. That page was last reviewed in 2022, so check the provider's own reference first.

## Gaps

- Whether SSE-KMS or tagging headers are rejected or silently ignored is not stated. Test, and never assume an encryption header took effect.
- Release notes (2022-05-05) and the price list mention `PutBucketEncryption` with `AES256`; the compatibility page lists it as not implemented.
- Streaming SigV4 (`aws-chunked`) support is only discussed on the Java and .NET pages.

## Sources

- https://developers.cloudflare.com/r2/api/s3/api/
- https://developers.cloudflare.com/r2/api/s3/conditional-operations/
- https://developers.cloudflare.com/r2/api/s3/extensions/
- https://developers.cloudflare.com/r2/api/error-codes/
- https://developers.cloudflare.com/r2/objects/upload-objects/
- https://developers.cloudflare.com/r2/platform/release-notes/
- https://developers.cloudflare.com/r2/reference/unicode-interoperability/
- https://developers.cloudflare.com/r2/examples/aws/aws-sdk-java/
- https://developers.cloudflare.com/r2/examples/aws/aws-sdk-net/
- https://developers.cloudflare.com/r2/examples/aws/aws-sdk-js-v3/
- https://developers.cloudflare.com/r2/examples/rclone/
- https://developers.cloudflare.com/r2/examples/terraform/
- https://developers.cloudflare.com/r2/examples/terraform-aws/

Fetched: 2026-12-24
