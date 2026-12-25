# R2 Security and Access

Read for tokens, temporary credentials, presigned URLs, public access, locks, CORS, audit and data residency. Encryption is in `encryption.md`.

## API tokens

> Source: https://developers.cloudflare.com/r2/api/tokens/

| Permission | Buckets | Objects | Bucket scope | Works with |
|---|---|---|---|---|
| Admin Read & Write | Create, list, delete, configure | Read, write, list | Whole account | S3 API and REST API |
| Admin Read only | List, view configuration | Read, list | Whole account | S3 API and REST API |
| Object Read & Write | None | Read, write, list | Optional: selected buckets | **S3 API only** |
| Object Read only | None | Read, list | Optional: selected buckets | **S3 API only** |

- Give applications an Object token limited to named buckets. An Admin token can remove bucket locks and lifecycle rules in the whole account.
- Prefer Account API tokens for services. A User token stops working when that person leaves the account.
- The secret is shown once. For a token created through the API, the access key ID is the token `id`, and the secret access key is the **SHA-256 hex digest of the token value**. Using the raw value gives `SignatureDoesNotMatch`, which looks like a permission problem.
- **Do not roll a token that is in use.** Rolling invalidates the old secret at once, and temporary credentials made from it. Create a second token, move clients, then revoke the first.
- Name buckets in a token policy as `com.cloudflare.edge.r2.bucket.<ACCOUNT_ID>_<JURISDICTION>_<BUCKET_NAME>`, with `default` when there is no jurisdiction.

> Source: https://developers.cloudflare.com/r2/reference/consistency/

- A new or changed permission can take up to a minute to apply everywhere. Do not treat the first 403 after a change as a wrong policy.

> Source: https://developers.cloudflare.com/r2/platform/troubleshooting/

- An Object token against `api.cloudflare.com` fails: 401 code 10002 for an all-bucket token, 403 code 10000 for a bucket-scoped one.

## Temporary credentials

> Source: https://developers.cloudflare.com/r2/api/s3/temporary-credentials/

- Use them when a client needs several S3 operations for a short time: one bucket, a permission level or action list, and optional prefixes and objects. Three values are returned; the client must send the session token.
- They cannot exceed the parent token, and revoking the parent ends them immediately.
- Set exactly one of `scope` (called `permission` in the API) or `actions`. Both or neither returns `400 InvalidArgument`.
- Local signing: build a JWT, sign it with HS256 using the parent secret. The secret key is the SHA-256 hex digest of the JWT, and the session token is `base64("jwt/" + jwt)`. Sign only on a trusted server. The docs provide a full example.

> Source: https://developers.cloudflare.com/r2/examples/authenticate-r2-temp-credentials/

```bash
cf r2 temporary-credentials create --bucket my-bucket \
  --parent-access-key-id <PARENT_ACCESS_KEY_ID> \
  --permission object-read-write --prefixes uploads/user-123/ --ttl-seconds 900
```

- `cf` help gives a maximum lifetime of 604,800 seconds (7 days). For a jurisdictional bucket pass `--cf-r2-jurisdiction`; the credentials then work only on that endpoint.
- **For writers that must not read or delete, use `actions`** (for example `PutObject`; large files also need `CreateMultipartUpload`, `UploadPart`, `CompleteMultipartUpload` and `AbortMultipartUpload`). `object-read-write` also reads and lists. `PutObject` still overwrites existing keys, so pair it with a bucket lock.
- Docs and tool disagree: the concept page says `actions` works with local signing only, while `cf` 1.4.0 has an `--actions` flag for the API. Test before relying on the API form.

## Presigned URLs

> Source: https://developers.cloudflare.com/r2/api/s3/presigned-urls/

| Rule | Detail |
|---|---|
| Methods | `GET`, `HEAD`, `PUT`, `DELETE`. HTML form `POST` is not supported |
| Lifetime | 1 second to 7 days (604,800 seconds) |
| Host | The S3 endpoint only. **They do not work on a custom domain** |
| Reuse | Unlimited until expiry. Treat the URL as a bearer token |

- Sign `Content-Type` on uploads. A client that sends another type gets `403 SignatureDoesNotMatch`. With `aws4fetch`, set `allHeaders: true` or the header is not signed.
- A Worker binding cannot create presigned URLs. Sign with `aws4fetch` or an SDK.
- For signed links on your own domain, use WAF HMAC token validation (Pro plan or above): the `cloudflare-waf` skill in the security plugin.
- No setting to limit upload size in a presigned PUT was found in the docs. Check the size after upload, or send uploads through a Worker.

## Public access

> Source: https://developers.cloudflare.com/r2/buckets/public-buckets/

| | Custom domain | `r2.dev` |
|---|---|---|
| Purpose | Production | Testing only |
| Limits | Account bandwidth | Variable rate limit (hundreds of requests per second), then 429; bandwidth may be throttled |
| Cache, WAF, Access, bot rules | Yes | No |
| TLS minimum | Set with `minTLS` | Not configurable in the docs |

- Buckets are private until you turn on one of the two. They are independent, so **turning on Access or WAF does not close `r2.dev`**. Turn it off explicitly.
- Never point a CNAME at `r2.dev`; it is an unsupported path.
- The domain must be a zone in the same account as the bucket. An Enterprise zone hold blocks activation until released.
- Public buckets do not list their contents at the root.

> Source: https://developers.cloudflare.com/r2/tutorials/cloudflare-access/

- Create the Access application **before** you connect the custom domain. Connecting a domain makes the bucket public.

```bash
cf r2 buckets domains managed get my-bucket                       # is r2.dev on?
cf r2 buckets domains managed replace my-bucket --enabled false
cf r2 buckets domains custom list --bucket-name my-bucket
cf r2 buckets domains custom edit assets.example.com --bucket-name my-bucket --min-tls 1.2
```

> Source: https://developers.cloudflare.com/changelog/post/2026-12-07-r2-legacy-custom-domain-routes-deprecated/

- Move scripts off the REST path `/custom_domains` before 2027-06-30, when it stops working. The new path is `/domains/custom`. Send `enabled` on purpose: the old route never enabled the domain, and `cf` help says an omitted value enables it.

### Cached copies outlive access changes

> Source: https://developers.cloudflare.com/r2/buckets/public-buckets/

- Access and WAF run before the cache, but the policy is not part of the cache key. Authorized responses are cached like any other. Remove or loosen the policy, and cached protected files become readable, including versions already deleted or overwritten.
- Set `Cache-Control: private` or `no-store` on protected objects, and check that no cache rule overrides it.
- To loosen a policy safely: set the header, purge, then change the policy.
- Disabling or removing a custom domain does not purge the cache. Purge by hostname as well.

## Bucket locks

> Source: https://developers.cloudflare.com/r2/buckets/bucket-locks/

- A lock rule stops overwrite and delete for a number of seconds, until a date, or indefinitely. It covers existing and new objects under a prefix; no prefix means the whole bucket. Up to 1,000 rules; the longest retention wins.
- Locks beat lifecycle rules, and block completion of uploads that started earlier.
- New keys can still be created. For append-only data, lock the prefix and write unique keys.
- **A bucket lock is not compliance-mode Object Lock.** Anyone who can edit bucket configuration can remove the rule, and the docs describe no mode that prevents that. Restrict Admin tokens, and keep a second copy in another account for ransomware protection.
- `cf r2 buckets locks replace` replaces every rule, so a file with one rule removes the others. Read the current rules first.

```bash
cf r2 buckets locks get my-bucket > locks.json      # edit: add your rule to "rules"
cf r2 buckets locks replace my-bucket --body:file locks.json --dry-run
cf r2 buckets locks replace my-bucket --body:file locks.json
```

```json
{"rules": [
  {"id": "logs-7d", "enabled": true, "prefix": "logs/",
   "condition": {"type": "Age", "maxAgeSeconds": 604800}},
  {"id": "legal", "enabled": true, "prefix": "legal/",
   "condition": {"type": "Indefinite"}}
]}
```

- Blocked single requests return `409 ObjectLockedByBucketPolicy`. `DeleteObjects` returns **200** with the error per key in the body. Read the body.
- A bucket with any lock rule cannot be emptied, even outside the locked prefix.

## CORS

> Source: https://developers.cloudflare.com/r2/buckets/cors/

- Browsers need a CORS policy for cross-origin requests, to presigned URLs and custom domains alike. Origins are `scheme://host[:port]` with no path and no trailing slash, and at most one `*`. `https://*.example.com` does not match `https://example.com`. Ports cannot be wildcards.
- Include every request header in `AllowedHeaders` and expose `ETag` if scripts read it.
- The dashboard and S3 API use `AllowedOrigins`; the REST API and `cf` use `rules[].allowed.origins`. The two JSON formats are not interchangeable.
- Purge the hostname after a CORS change, because cached objects keep the old headers. Rules can take up to 30 seconds to apply.
- An expired presigned URL returns 403 without CORS headers, so the browser reports a CORS error.

## Audit and logging

> Source: https://developers.cloudflare.com/r2/platform/audit-logs/

- Audit logs are always on, free and on every plan. They record bucket create and delete, custom domains, `r2.dev` visibility, default storage class, lifecycle and CORS changes. **The published list does not include bucket lock, event notification or Sippy changes.** Poll `cf r2 buckets locks get` if a lock is a control you rely on.

> Source: https://developers.cloudflare.com/r2/buckets/data-access-logs/

- Data Access Logs are per bucket, off by default, kept seven days, and billed at Cloudflare Observability rates since 2026-12-01.
- They are best effort, leave out every request with status 400 or higher, and are not available for buckets in a jurisdiction. Do not use them as proof of access or to detect denied attempts.

## Jurisdictions and residency

> Source: https://developers.cloudflare.com/r2/reference/data-location/

- A location hint (`wnam`, `enam`, `weur`, `eeur`, `apac`, `oc`) is best effort. A jurisdiction (`eu`, `us`, `fedramp`) is a guarantee for storage. Only a jurisdiction meets a residency requirement.
- Both are fixed when the bucket is created. A bucket's jurisdiction cannot be changed, and a deleted and recreated name goes back to its original location. Use a new bucket and migrate.
- `fedramp` needs an Enterprise request.
- Two buckets can share a name across jurisdictions. A tool that omits the jurisdiction acts on the default one.

| Feature in a jurisdiction | Status |
|---|---|
| S3 API | Separate endpoint and separate client |
| Worker binding | Needs `jurisdiction` |
| Event notifications, Sippy | Supported |
| Local Uploads, Data Access Logs | Not supported |
| Logpush built-in R2 destination | Not supported; use Logpush's S3-compatible destination |
| Basin Catalog (Iceberg) | FedRAMP only, in beta |
| GraphQL analytics | Bucket name becomes `eu_my-bucket` |

> Source: https://developers.cloudflare.com/data-localization/how-to/r2/

- Traffic through a custom domain can still be handled at any Cloudflare location. Add Regional Services to that hostname to keep request processing in a region. It applies only to the custom domain.

## Sources

- https://developers.cloudflare.com/r2/api/tokens/
- https://developers.cloudflare.com/r2/api/s3/temporary-credentials/
- https://developers.cloudflare.com/r2/api/s3/presigned-urls/
- https://developers.cloudflare.com/r2/examples/authenticate-r2-temp-credentials/
- https://developers.cloudflare.com/r2/buckets/public-buckets/
- https://developers.cloudflare.com/r2/buckets/bucket-locks/
- https://developers.cloudflare.com/r2/buckets/cors/
- https://developers.cloudflare.com/r2/buckets/data-access-logs/
- https://developers.cloudflare.com/r2/buckets/local-uploads/
- https://developers.cloudflare.com/r2/platform/audit-logs/
- https://developers.cloudflare.com/r2/platform/limits/
- https://developers.cloudflare.com/r2/platform/metrics-analytics/
- https://developers.cloudflare.com/r2/platform/release-notes/
- https://developers.cloudflare.com/r2/platform/troubleshooting/
- https://developers.cloudflare.com/r2/reference/consistency/
- https://developers.cloudflare.com/r2/reference/data-location/
- https://developers.cloudflare.com/r2/tutorials/cloudflare-access/
- https://developers.cloudflare.com/basin-catalog/platform/limits/
- https://developers.cloudflare.com/data-localization/how-to/r2/
- https://developers.cloudflare.com/changelog/post/2026-12-07-r2-legacy-custom-domain-routes-deprecated/
- `cf` 1.4.0 help output and dry runs, run locally 2026-12-24

Fetched: 2026-12-24
