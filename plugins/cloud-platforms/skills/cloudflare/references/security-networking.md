# Cloudflare Accounts, Secrets, Connectivity and Data Localization

Read this when planning account structure, credentials, private connectivity or residency for the developer platform. DNS records belong to `cloudflare-dns` in the `networking` plugin. WAF, bots and rate limiting belong to `cloudflare-waf`, and Access, Gateway and device clients to `cloudflare-zt`, both in the `security` plugin.

## Accounts and zones

> Source: https://developers.cloudflare.com/fundamentals/concepts/accounts-and-zones/

- An account owns zones (domains) and account-level products. Workers, KV, D1, R2, Queues and the rest of the developer platform are account-level. Cache, DNS and load balancing settings are per zone.
- Plans are separate: Workers Free or Paid is per account, while Free, Pro, Business or Enterprise is per zone. Request body size, for example, follows the zone's plan.

> Source: https://developers.cloudflare.com/workers/platform/spend-management/

- Use a separate account for production when you can. Worker limits and the Workers spending limit are account-wide, so a test Worker can stop production in the same account.

> Source: https://developers.cloudflare.com/fundamentals/organizations/

- Organizations group several accounts under shared administration. Check plan availability first: the docs limit them to Enterprise customers and to managed service and distributor partners.

## API tokens and roles

> Source: https://developers.cloudflare.com/fundamentals/api/get-started/account-owned-tokens/

| Credential | Use for |
|---|---|
| Account API token | CI, integrations, anything that must survive someone leaving |
| User API token | One person's own scripts |
| Global API key | Avoid: it carries the user's full access |

- Scope each token to one job and to named resources (specific Workers, buckets or gateways) where the permission allows it.
- Creating account tokens needs Super Administrator or a role that can provision API tokens.

> Source: https://developers.cloudflare.com/fundamentals/api/reference/limits/

- The API allows 1,200 requests per 5 minutes per user, then blocks calls for 5 minutes. Use bindings from Workers, not the REST API, on any request path.

## Secrets

> Source: https://developers.cloudflare.com/workers/configuration/secrets/

| Option | Scope | Choose when |
|---|---|---|
| Worker secret | One Worker | Default |
| Secrets Store (open beta) | Account | Several Workers or AI Gateway share a credential |
| Federated credentials (beta) | Per Worker identity | The target accepts OIDC, so no stored key is needed |

- Never put a credential in plain environment variables or in the configuration file. They are readable in the dashboard and the repository.

> Source: https://developers.cloudflare.com/secrets-store/

- Secrets Store integrates with Workers and AI Gateway only.

> Source: https://developers.cloudflare.com/secrets-store/manage-secrets/

- Limits: one store and 100 secrets per account. A value cannot be read back after it is saved, so keep the original in your own vault.

> Source: https://developers.cloudflare.com/workers/configuration/federated-credentials/

- Prefer federated credentials to long-lived cloud keys when a beta is acceptable. AWS, Google Cloud, Anthropic and OpenAI have built-in support. Other targets that accept OIDC use the token binding.

## Reaching private systems

> Source: https://developers.cloudflare.com/workers-vpc/choose-a-connector/

| Need | Choose |
|---|---|
| Worker calls one private host and port | Workers VPC service |
| Worker needs a whole private network | Workers VPC network |
| Worker queries private Postgres or MySQL | Hyperdrive over Workers VPC |
| Publish an internal HTTP app on a hostname | Cloudflare Tunnel |
| Connect devices, servers and sites both ways | Cloudflare Mesh (beta) |
| Connect whole sites with existing routers | Cloudflare WAN |

> Source: https://developers.cloudflare.com/workers-vpc/

- Workers VPC is in beta and free on all Workers plans during the beta. APIs may change.

> Source: https://developers.cloudflare.com/workers-vpc/configuration/vpc-services/

- Prefer a VPC service over a VPC network. A service pins the host and port, so a Worker tricked into calling an arbitrary address cannot reach the rest of the network.

> Source: https://developers.cloudflare.com/tunnel/

- Tunnel makes four outbound-only connections to at least two data centers. The origin needs no public address or inbound rule. Run two or more replicas for host failure.

> Source: https://developers.cloudflare.com/hyperdrive/configuration/connect-to-private-database-vpc/

- Use Workers VPC for a private database behind Hyperdrive. Tunnel with Access is the older route.

> Source: https://developers.cloudflare.com/hyperdrive/configuration/firewall-and-networking-configuration/

- Do not treat an allowlist of Hyperdrive's addresses as authentication. They are shared Cloudflare ranges. Combine TLS verification with strong database credentials, or use a private connection.

## Worker exposure checklist

> Source: https://developers.cloudflare.com/workers/configuration/routing/workers-dev/

- Turn off `workers.dev` and preview URLs for production Workers, or protect them with Access. Otherwise they bypass the rules on your custom domain.
- Expose internal Workers through service bindings only, with no route.
- Remember that zone rules (WAF, rate limiting) run before the Worker, and only on hostnames in that zone.

## Residency tools

> Source: https://developers.cloudflare.com/data-localization/

| Tool | Controls | Plan |
|---|---|---|
| Jurisdiction on KV, D1, Durable Objects, R2, Queues, Workflows | Where data is stored | Set at creation; R2 `fedramp` needs Enterprise |
| Regional Services | Where traffic to a hostname is decrypted and processed | Enterprise add-on |
| Customer Metadata Boundary | Where logs and metrics go (EU or US) | Enterprise add-on |
| Geo Key Manager | Where TLS private keys are held | Enterprise add-on |

> Source: https://developers.cloudflare.com/data-localization/how-to/workers/

- Regional Services covers requests to the regionalized custom domain. It does not cover subrequests, Queues or Cron. Worker code and secrets are still deployed worldwide.
- Storing data in a jurisdiction does not keep processing there. A Worker elsewhere can still read it. Combine both tools for a real residency requirement.

> Source: https://developers.cloudflare.com/data-localization/compatibility/

- Not compatible with Regional Services: `workers.dev`, Workers KV, Workers AI, AI Gateway, AI Search, Vectorize and Smart Placement. Vectorize is not compatible with the Metadata Boundary either.
- Conflict in the docs: this page still says KV and D1 have no storage jurisdictions, while the KV and D1 data location pages document them. Follow the product pages, and confirm with Cloudflare before signing a residency commitment.

> Source: https://developers.cloudflare.com/kv/reference/data-location/

- A KV jurisdiction covers durable storage. Cached copies can leave it. Do not put regulated data in KV when cached copies count.

> Source: https://developers.cloudflare.com/durable-objects/reference/data-location/

- Durable Object IDs are logged outside the jurisdiction for billing and debugging. Keep personal data out of object names as a precaution.

## Sources

- https://developers.cloudflare.com/fundamentals/concepts/accounts-and-zones/
- https://developers.cloudflare.com/fundamentals/organizations/
- https://developers.cloudflare.com/fundamentals/api/get-started/account-owned-tokens/
- https://developers.cloudflare.com/fundamentals/api/reference/limits/
- https://developers.cloudflare.com/workers/platform/spend-management/
- https://developers.cloudflare.com/workers/configuration/secrets/
- https://developers.cloudflare.com/workers/configuration/federated-credentials/
- https://developers.cloudflare.com/workers/configuration/routing/workers-dev/
- https://developers.cloudflare.com/secrets-store/
- https://developers.cloudflare.com/secrets-store/manage-secrets/
- https://developers.cloudflare.com/workers-vpc/
- https://developers.cloudflare.com/workers-vpc/choose-a-connector/
- https://developers.cloudflare.com/workers-vpc/configuration/vpc-services/
- https://developers.cloudflare.com/tunnel/
- https://developers.cloudflare.com/hyperdrive/configuration/connect-to-private-database-vpc/
- https://developers.cloudflare.com/hyperdrive/configuration/firewall-and-networking-configuration/
- https://developers.cloudflare.com/data-localization/
- https://developers.cloudflare.com/data-localization/how-to/workers/
- https://developers.cloudflare.com/data-localization/compatibility/
- https://developers.cloudflare.com/kv/reference/data-location/
- https://developers.cloudflare.com/durable-objects/reference/data-location/

Fetched: 2026-12-24
