# Cloudflare DNS Architecture and Behavior

Read this for design questions and to explain an answer that looks wrong. Commands are in `cf-workflows.md`.

## Network

> Source: https://developers.cloudflare.com/dns/foundation-dns/advanced-nameservers/

Every Cloudflare nameserver address is anycast, so a query goes to a nearby data center. Anycast protects the DNS service. It does not fail over your origin: use Load Balancing with health checks for that.

| Nameservers | Names | Advertised from |
|---|---|---|
| Standard | Two, `<name>.ns.cloudflare.com` | All data centers |
| Secondary zones | Two, `<name>.secondary.cloudflare.com` | Not stated |
| Advanced (Foundation DNS) | Three, `<color>.foundationdns.com`, `.net`, `.org` | Two groups from separate sets of data centers, and a third group from all |
| Custom | Your own names | Depends on the type; nameserver sets (beta) can use the advanced groups |

- A parent zone and a zone directly below it cannot share a nameserver set.
- Legacy zone, account and tenant custom nameservers do not work with advanced nameservers.
- Domains at Cloudflare Registrar must stay on Cloudflare nameservers. Support makes the change to advanced nameservers for them.
- Standard nameservers keep answering after a zone moves to advanced ones, so the registrar change needs no downtime.

## Zone Lifecycle

> Source: https://developers.cloudflare.com/dns/zone-setups/reference/domain-status/

| Status | Meaning | Next |
|---|---|---|
| Initializing | Added in the dashboard, no plan chosen | Deleted after 28 days |
| Pending | Waiting for nameservers or the verification TXT | Deleted after 28 days; answers queries, but does not proxy |
| Active | Verified | |
| Moved | Nameservers no longer point to Cloudflare | Deleted after 7 days |
| Deleted | Removed | Purged after 7 days, with all settings |

The times can differ for zones with a paid subscription.

A partial zone proves ownership with a TXT record at `cloudflare-verify.<domain>`. Keep it for as long as the zone exists. DDoS protection for DNS itself covers only zones that use Cloudflare's nameservers, so a partial zone does not have it. The last account to finish a partial setup gets the zone, so use zone holds in large organizations.

## Proxied Answers

> Source: https://developers.cloudflare.com/dns/proxy-status/

- A proxied name returns shared Cloudflare addresses with a TTL of 300 seconds.
- The proxy also applies when a later name in a CNAME chain is proxied, within one account.
- With HTTP/2 or HTTP/3 and Universal SSL on, Cloudflare creates HTTPS records for proxied names. They do not appear in the record list.
- Some CNAME targets, mostly DKIM and certificate validation names, are refused as proxied.
- `_acme-challenge` TXT answers that are not in the record list belong to Cloudflare's edge certificates.

### What `enforce_dns_only` changes

> Source: https://developers.cloudflare.com/dns/proxy-status/enforce-dns-only/

| Affected | Not affected |
|---|---|
| Proxied A, AAAA and CNAME records, Load Balancing, records with Worker routes, SaaS fallback origins | Tunnel CNAMEs, R2 and Workers custom domains, Spectrum, Web3 gateways |

Prepare before you need it: publicly trusted certificates on the origins, enough origin capacity, and a review of the addresses that become public.

## Delegation and Shadowed Records

> Source: https://developers.cloudflare.com/dns/manage-dns-records/reference/shadowed-records/

An NS record at `sub.example.com` gives away `sub.example.com` and everything below it. Records that remain there are **shadowed**: they are listed, but Cloudflare does not answer with them. Nothing reports an error when you create one.

| Metadata | Meaning | Action |
|---|---|---|
| `shadowed_by` | IDs of the NS records that hide this record | Move the record to the delegated zone, or remove the delegation |
| `is_glue` | Address of a nameserver inside the delegated zone | Keep it |
| `dead_glue` | Glue that a higher delegation hides | Remove it after you check the delegated zone |

## DNSSEC Behavior

> Source: https://developers.cloudflare.com/dns/dnssec/dnssec-states/

| State | DS at the parent | Zone signed |
|---|---|---|
| `pending` | No | Yes |
| `active` | Yes | Yes |
| `pending-disabled` | Yes | Yes |
| `disabled` | No | Yes |
| Deleted (`disabled` with `modified_on: null`) | No | No |

Cloudflare keeps signing after you disable DNSSEC, so that a DS record still in caches does not break the domain.

**Secondary zones** have three options: multi-signer; live signing by Cloudflare, only with a hidden primary; or pre-signed by your primary. Pre-signed turns every record into DNS-only and excludes Load Balancing.

**Foundation DNS** can use a key pair that is unique to your account. The account team turns it on, and it then covers all zones in the account.

## Multi-Provider DNS

> Source: https://developers.cloudflare.com/dns/nameservers/nameserver-options/#multi-provider-dns

- On a primary zone, turn on `multi_provider`. Otherwise Cloudflare ignores NS records at the apex.
- A secondary zone never proxies by default. With Secondary DNS Override and another provider still delegated, about half of the traffic misses the proxy. Use a hidden primary.
- Cloudflare uses the refresh interval set on the secondary zone, not the SOA value. Send NOTIFY for fast updates.

| Purpose | Address |
|---|---|
| Source of Cloudflare's transfer requests and NOTIFY | `104.30.167.163`, `104.30.167.173`, `2a09:bac0:1000:c47::/64` |
| Where your secondary requests a transfer | `172.65.64.6` |
| Where your primary sends NOTIFY | `172.65.30.82`, `172.65.50.145`, `2606:4700:60:0:317:26ee:3bdf:5774`, `2606:4700:60:0:35a:4be3:4144:c5ee` |

The old source ranges `198.41.144.240/28`, `198.41.150.240/28`, `2a06:98c0:3601::/48` and `2a06:98c0:1401::/48` stop working on 2027-03-31.

When Cloudflare is primary, a proxied record is transferred as two A and two AAAA records with Cloudflare addresses. CAA records, certificate validation TXT records and DNS-only Load Balancing records are not transferred.

## Internal DNS

> Source: https://developers.cloudflare.com/dns/internal-dns/

A query goes from the client to Gateway, a resolver policy selects a **view**, and the view selects the zone with the longest matching name.

- Any name works, even a single label or the root, and a zone can have the same name as a public one.
- Internal zones have no public nameservers and no proxying. CNAME flattening is always on.
- A zone can name a reference zone, which is searched when it has no matching record.
- Without "Fallback through public DNS", a name that is not found stays unresolved.

## DNS Firewall

> Source: https://developers.cloudflare.com/dns/dns-firewall/setup/

It stands in front of nameservers that you run. You point the glue records at the cluster addresses.

- Suggested cache times are 30 seconds minimum and 4 hours maximum. Keep ANY queries off.
- The rate limit applies to uncached queries **per data center**. Above it, uncached names get REFUSED.
- Expired answers are served while your nameservers are down, as long as they are still in memory.
- EDNS Client Subnet splits the cache and lowers the hit rate.
- Allow only Cloudflare addresses to reach your nameservers, and change addresses that were public before.

## 1.1.1.1 Resolver

> Source: https://developers.cloudflare.com/1.1.1.1/encryption/

| Filter | IPv4 | IPv6 |
|---|---|---|
| None | `1.1.1.1`, `1.0.0.1` | `2606:4700:4700::1111`, `2606:4700:4700::1001` |
| Malware | `1.1.1.2`, `1.0.0.2` | `2606:4700:4700::1112`, `2606:4700:4700::1002` |
| Malware and adult content | `1.1.1.3`, `1.0.0.3` | `2606:4700:4700::1113`, `2606:4700:4700::1003` |

- DoH: `https://cloudflare-dns.com/dns-query`. DoT: port 853, host name `one.one.one.one`. ODoH also exists.
- Public resolver logs are deleted within 25 hours, except for limited sampled data and aggregates, and a top-four accounting firm audits the privacy commitments.
- It is a public service without your policies. For company filtering, use Gateway.

## Analytics

> Source: https://developers.cloudflare.com/dns/additional-options/analytics/

| | Free | Pro, Business | Enterprise |
|---|---|---|---|
| Zone history | 31 days | 31 days | 62 days |
| Account history | 8 days | 8 days | 62 days |

Enterprise can also send DNS logs with Logpush.

## Sources

- https://developers.cloudflare.com/dns/foundation-dns/
- https://developers.cloudflare.com/dns/foundation-dns/advanced-nameservers/
- https://developers.cloudflare.com/dns/foundation-dns/setup/
- https://developers.cloudflare.com/dns/foundation-dns/dnssec-keys/
- https://developers.cloudflare.com/dns/nameservers/nameserver-options/
- https://developers.cloudflare.com/dns/zone-setups/reference/domain-status/
- https://developers.cloudflare.com/dns/zone-setups/partial-setup/
- https://developers.cloudflare.com/dns/proxy-status/
- https://developers.cloudflare.com/dns/proxy-status/limitations/
- https://developers.cloudflare.com/dns/proxy-status/enforce-dns-only/
- https://developers.cloudflare.com/dns/manage-dns-records/reference/shadowed-records/
- https://developers.cloudflare.com/dns/manage-dns-records/troubleshooting/unexpected-dns-records/
- https://developers.cloudflare.com/dns/dnssec/dnssec-states/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/cloudflare-as-primary/transfer-criteria/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/cloudflare-as-secondary/dnssec-for-secondary/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/cloudflare-as-secondary/proxy-traffic/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/access-control-lists/cloudflare-ip-addresses/
- https://developers.cloudflare.com/dns/internal-dns/
- https://developers.cloudflare.com/dns/dns-firewall/setup/
- https://developers.cloudflare.com/dns/dns-firewall/faq/
- https://developers.cloudflare.com/dns/additional-options/analytics/
- https://developers.cloudflare.com/1.1.1.1/ip-addresses/
- https://developers.cloudflare.com/1.1.1.1/encryption/
- https://developers.cloudflare.com/1.1.1.1/privacy/public-dns-resolver/

Fetched: 2026-12-24
