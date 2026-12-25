# Cloudflare R2 Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the bucket's actual configuration.

## Storage encryption

> Source: https://developers.cloudflare.com/r2/reference/data-security/

- **On by default, for every object and its metadata.** AES-256, with GCM as the preferred mode. No setting turns it on or off.
- Keys are managed by Cloudflare in its internal key management systems. The gateway fetches the key and encrypts before writing to storage.
- There is **no customer-managed key service**: no SSE-KMS, no bring-your-own KMS, no key policy or key audit trail. The S3 headers for SSE-KMS are not implemented.

> Source: https://developers.cloudflare.com/r2/examples/ssec/

- **SSE-C** is available to all users through the S3 API and Worker bindings. You send a 32-byte key with each write and each read, and with every part of a multipart upload.
- **Lose the key and the object body is lost.** Cloudflare cannot recover it. Keep keys in a secrets manager with their own backup, and record which key encrypts which object.
- The MD5 that comes back identifies the key only. It plays no part in encryption.
- To rotate an SSE-C key, copy the object and give the old key in the copy-source headers and the new key in the normal ones. `CopyObject` accepts both.

> Source: https://developers.cloudflare.com/r2/buckets/local-uploads/

- With Local Uploads (beta), object data sits for a while in a location near the client, outside the bucket's region. The page does not discuss encryption of that copy.

## Transport encryption

> Source: https://developers.cloudflare.com/r2/buckets/public-buckets/

| Channel | Status | How to tighten |
|---|---|---|
| S3 endpoint (`r2.cloudflarestorage.com`) | TLS | No minimum-version setting documented; enforce it in the client |
| Custom domain | TLS; own `minTLS`, default **1.0** in `cf` help | `cf r2 buckets domains custom edit <DOMAIN> --bucket-name <BUCKET> --min-tls 1.2` (or `1.3`), and `ciphers` |
| Custom domain over plain HTTP | Reachable unless redirected | Turn on Always Use HTTPS for the zone |
| `r2.dev` | TLS as on other Cloudflare domains; no settings documented | Turn it off |
| Worker binding | Inside Cloudflare's network | None needed |
| Super Slurper to source | HTTPS | None needed |

> Source: https://developers.cloudflare.com/ssl/edge-certificates/additional-options/minimum-tls/

- **The zone's Minimum TLS Version does not apply to R2 custom domains.** A zone audit that shows 1.2 says nothing about the bucket. Set and check each domain.

> Source: https://developers.cloudflare.com/r2/reference/data-security/

- Custom domains use Cloudflare for SaaS certificates that cannot be replaced, even with Advanced Certificate Manager. (The data localization page does list Custom Certificate and Keyless SSL support for R2 custom domains. The two pages conflict: ask Cloudflare before promising a key location.)
- Custom domains speak HTTP/1.1 and HTTP/2. The zone's HTTP/3 setting does not apply to them.

## Post-quantum status

> Source: https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/

- Client to public bucket: hybrid X25519MLKEM768 is supported, over TLS 1.3 only, and used only when the client offers it. Certificates still have classical signatures; the replacement is planned.
- The S3 endpoint is not named on that page, which covers "any proxied hostname or HTTPS application behind Cloudflare". Test it with your client.
- Worker to R2: internal traffic. Most internal connections use X25519MLKEM768 and a long tail does not yet.
- At rest: AES-256 and SSE-C are symmetric, and Cloudflare's docs describe symmetric ciphers as already post-quantum secure.
- Cloudflare targets 2027 for post-quantum security across all its products, signatures included.

## Actions

1. Set `minTLS` to at least 1.2 on every R2 custom domain. Use 1.3 where all clients allow it, because post-quantum key agreement needs it.
2. Turn on Always Use HTTPS on zones that serve buckets, and turn off `r2.dev`.
3. Use a client library with ML-KEM. The docs list OpenSSL 3.5.0 and later as offering X25519MLKEM768 by default.
4. Decide on key control early. If you must hold or revoke the key, use SSE-C or encrypt in the client. If you need key policy and an audit trail, choose `aws-s3`, `azure-blob` or `gcs` instead.
5. Send SSE-C keys only from servers. The key travels in a request header that TLS alone protects.

## Verification gaps

- The lowest TLS version accepted by the S3 endpoint is not stated, nor what it does with plain HTTP.
- Whether R2 rejects or ignores an SSE-KMS header is not stated. Do not assume the header took effect.
- Whether SSE-C objects can be served through a custom domain is not stated.
- Post-quantum status of the Sippy and Super Slurper connections to the source is not stated.

## Sources

- https://developers.cloudflare.com/r2/reference/data-security/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/how-r2-works/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/examples/ssec/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/api/s3/api/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/buckets/public-buckets/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/buckets/local-uploads/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/data-migration/super-slurper/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/edge-certificates/additional-options/minimum-tls/ (fetched 2026-12-24)
- https://developers.cloudflare.com/data-localization/compatibility/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-support/ (fetched 2026-12-24)
- `cf` 1.4.0 help output, run locally 2026-12-24

Fetched: 2026-12-24
