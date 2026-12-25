# Cloudflare Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

> Source: https://developers.cloudflare.com/r2/reference/data-security/

| Product | At rest | Keys |
|---|---|---|
| R2 | AES-256, GCM preferred; automatic for objects and metadata | Managed by Cloudflare, or your own key per object with SSE-C |
| D1 | AES-256, GCM preferred; automatic | Managed by Cloudflare |
| KV | AES-256, GCM preferred; automatic | Managed by Cloudflare |
| Durable Objects | Encrypted disks (LUKS) with AES-256; automatic | Managed by Cloudflare |
| Secrets Store | Encrypted; values cannot be read back | Managed by Cloudflare |

- Encryption at rest cannot be turned off and needs no configuration.
- For D1, KV and Durable Objects, the pages read describe no customer-managed keys. When a control requires you to hold the key there, encrypt in the Worker before writing.

> Source: https://developers.cloudflare.com/r2/examples/ssec/

- R2 accepts a customer-provided 32-byte key on each write and read (SSE-C) through the Workers API and the S3 API. You must store the key yourself: R2 cannot return the object without it.

> Source: https://developers.cloudflare.com/workers/configuration/secrets/

- Secrets in local development files are plain text. Keep those files out of version control.

## Transport encryption

> Source: https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/

| Hop | Status | Setting |
|---|---|---|
| Client to Cloudflare | TLS 1.0 to 1.3 supported; TLS 1.0 is the default minimum | Raise Minimum TLS Version per zone |
| Client to an R2 custom domain | Has its own minimum, separate from the zone | `minTLS` on the custom domain |
| Cloudflare to origin | Depends on the zone's SSL mode | Use Full (strict) |
| Worker to KV, D1, R2, Durable Objects | TLS in transit, automatic | None |
| Hyperdrive to database | TLS required; plaintext is not supported | Use `verify-full` with your database's CA |
| Worker to private service over Workers VPC | Encrypted to the tunnel; an `http` service is plaintext inside your network | Use the `https` scheme |

- Flexible mode sends plaintext to the origin. Full accepts any certificate, so it does not prove the origin's identity.

> Source: https://developers.cloudflare.com/hyperdrive/configuration/tls-ssl-certificates-for-hyperdrive/

- `require`, the default, needs TLS and validates the certificate against public CAs. `verify-ca` validates against the CA you upload. `verify-full` also checks the hostname.

## Post-quantum status

> Source: https://developers.cloudflare.com/ssl/post-quantum-cryptography/

Status: hybrid key agreement is live, signatures are partial.

- Client to Cloudflare: X25519MLKEM768 is on for every site over TLS 1.3, including `workers.dev`, custom domains and public R2 buckets. It applies only when the client offers it. Certificates still use classical signatures.

> Source: https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/

- Cloudflare to origin: X25519MLKEM768 is supported when the origin supports it. ML-DSA is available for origin authentication through Authenticated Origin Pulls and the Custom Origin Trust Store.

> Source: https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/

- Inside Cloudflare's network, including Worker calls to D1, KV, Durable Objects, R2 and Workers AI, most connections use X25519MLKEM768 and a long tail does not yet. Tunnel uses post-quantum key agreement by default; its ML-DSA-44 authentication is in beta.
- Cloudflare's stated target for full post-quantum security, including authentication, is 2027.

Stored data uses AES-256, which is not the part of the design that post-quantum migration replaces. Prioritize key agreement for long-lived confidential traffic.

## Actions

1. Set Minimum TLS Version to 1.2 or higher on every zone, and separately on every R2 custom domain. Keep TLS 1.3 enabled, because post-quantum key agreement is negotiated only there. Raise the minimum to 1.3 only when you can drop older clients.
2. Set the SSL mode to Full (strict) and install a valid origin certificate.
3. Upgrade origins to a TLS library with ML-KEM support. The docs name OpenSSL 3.5.0 or later.
4. Set the origin key exchange preference on purpose. Before one is saved, Enterprise zones offer origins only classical groups. Enforce post-quantum hybrid only after testing: origins without support then fail with error 525, and Worker `fetch()` calls are affected too.
5. Set Hyperdrive to `verify-full` for production databases.
6. Measure before claiming coverage. The log fields `ClientTLSKeyExchangeGroup` and `OriginTLSKeyExchangeGroup` show the group each connection used.

> Source: https://developers.cloudflare.com/ssl/origin-configuration/automatic-key-exchange/

## Verification gaps

- No at-rest encryption page was found for Queues, K2, Vectorize, Workflows, Basin or Containers disks. Ask Cloudflare before making a compliance statement about them.
- The docs do not list which internal connections are still in the classical long tail, so do not claim full coverage for Worker-to-storage traffic.
- Whether Hyperdrive offers post-quantum groups to the database is not stated.
- Edge certificates with post-quantum signatures are planned, with no date found per plan.

## Sources

- https://developers.cloudflare.com/r2/reference/data-security/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/examples/ssec/ (fetched 2026-12-24)
- https://developers.cloudflare.com/d1/reference/data-security/ (fetched 2026-12-24)
- https://developers.cloudflare.com/kv/reference/data-security/ (fetched 2026-12-24)
- https://developers.cloudflare.com/durable-objects/reference/data-security/ (fetched 2026-12-24)
- https://developers.cloudflare.com/secrets-store/ (fetched 2026-12-24)
- https://developers.cloudflare.com/workers/configuration/secrets/ (fetched 2026-12-24)
- https://developers.cloudflare.com/hyperdrive/configuration/tls-ssl-certificates-for-hyperdrive/ (fetched 2026-12-24)
- https://developers.cloudflare.com/workers-vpc/configuration/vpc-services/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/reference/protocols/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/origin-configuration/ssl-modes/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/origin-configuration/automatic-key-exchange/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-to-origin/ (fetched 2026-12-24)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/ (fetched 2026-12-24)
- https://developers.cloudflare.com/r2/buckets/public-buckets/ (fetched 2026-12-24)

Fetched: 2026-12-24
