---
name: cloudflare-dns
description: "Cloudflare DNS design, operation and troubleshooting, with the cf CLI for the hands-on work: zone setups, DNS records and bulk changes, proxied vs DNS-only, CNAME flattening, DNSSEC, nameservers, Foundation DNS, zone transfers, Internal DNS, DNS Firewall, 1.1.1.1. WHEN: \"Cloudflare DNS\", \"orange cloud\", \"grey cloud\", \"cf dns records\", \"bulk update DNS records on Cloudflare\", \"move my domain to Cloudflare\", \"pending nameserver update\", \"Foundation DNS\", \"1.1.1.1\". Do NOT use for cf installation, sign-in, tokens or CI (cf-cli), WAF rules (cloudflare-waf), Tunnel and Access (cloudflare-zt), Workers and storage products (cloudflare), or comparing DNS vendors (dns)."
license: MIT
---

# Cloudflare DNS

Use `cf`, Cloudflare's own CLI, for DNS work in a terminal or script. It covers records, DNSSEC, DNS settings, zone transfers, Internal DNS views and DNS Firewall. Use Terraform where the zone is already managed as code, and never mix the two on the same records.

Facts come from Cloudflare's docs as of 2026-12-24. Commands were checked against `cf` 1.4.0.

## Task Routing

| Request | Load |
|---|---|
| Any change or lookup with `cf`: records, bulk changes, rollback, import, DNSSEC, settings, transfers | `references/cf-workflows.md` |
| Zone setups, nameservers, proxying, flattening, DNSSEC design, Foundation DNS, Internal DNS, DNS Firewall, limits | `references/architecture.md` |
| Encryption, resolver privacy, post-quantum status | `references/encryption.md` |
| Installing `cf`, sign-in, tokens, profiles, output, CI, errors | `cf-cli` skill in the cli-scripting plugin |
| WAF, bots, rate limits on proxied names | `cloudflare-waf` skill in the security plugin |
| Tunnel, Access, Gateway policy | `cloudflare-zt` skill in the security plugin |
| Cloudflare compared with other DNS vendors | `dns` skill in this plugin |

Before you change anything, find out: the zone and account, the plan, the setup type (full, partial or secondary), whether DNSSEC is active, and who else writes to the zone (Terraform, ExternalDNS, a hosting partner).

## Working with cf

```bash
export CLOUDFLARE_API_TOKEN=<TOKEN>      # limited to the zone; or: cf auth login
export CLOUDFLARE_ACCOUNT_ID=<ACCOUNT_ID>

cf zones list --name example.com                       # ID, status, plan, nameservers
cf dns records list --zone example.com --type A --name www.example.com
cf dns records create --zone example.com \
  --body '{"type":"A","name":"www","content":"192.0.2.10","ttl":1,"proxied":true}' --dry-run
cf dns records edit <RECORD_ID> --zone example.com --body '{"content":"192.0.2.20"}'
cf dns records bulk-apply --zone example.com --body:file changes.json
```

- Check the tool first: `cf --help` must say "The Cloudflare CLI". Cloud Foundry has a different `cf`.
- `--zone` takes a domain name or an ID. For writes, use the ID, so that a name found in the wrong account cannot match.
- **`--dry-run` prints the request and sends nothing.** It does not check that the zone, record or token is valid.
- `edit` changes only the fields you send. `update` overwrites the record, and every field you leave out returns to its default, including `proxied` to `false`.
- Zone-level DNS settings use the account command with `--zone`: `cf dns settings account edit --zone <ZONE_ID>`. **Without `--zone` the same command changes the whole account**, and it ignores `CLOUDFLARE_ZONE_ID`.
- List commands return one page. Read every page before you compare, back up or delete. The `cf-cli` skill has a tested loop.
- Run read-only commands freely. Get explicit approval before you change records, DNSSEC, nameservers or account settings.

### Safe change procedure

1. Save the current state: the records as JSON with IDs, and a zone file from `cf dns records export`.
2. If a cutover is planned, lower the TTL of DNS-only records at least one old TTL in advance.
3. Write the change as one `bulk-apply` file, and build its reverse with `scripts/New-DnsRollbackBatch.ps1`. If the change creates records, build the reverse right after step 4, because it needs their new IDs.
4. Show the dry run to the owner, then apply.
5. Verify at the zone's own nameservers with `dig`, then at a public resolver.

**There is no undo.** Do not count on importing the old zone file: an import adds records, and it does not remove the ones you added.

## Zone Setups

| Setup | Plan | How it works |
|---|---|---|
| Full (primary) | All | Cloudflare is authoritative; nameservers change at the registrar |
| Partial (CNAME) | Business, Enterprise | DNS stays elsewhere; each proxied name is a CNAME to `<hostname>.cdn.cloudflare.net` |
| Secondary | Enterprise | Cloudflare pulls the zone from your primary |
| Primary with outgoing transfers | Enterprise | Cloudflare pushes the zone to other providers |
| Subdomain | Enterprise | A delegated subdomain is its own zone |

- A pending zone does not proxy anything, so its records show origin addresses.
- Free zones that stay pending for 28 days are deleted. A zone removed for 7 days is purged, with its settings.
- Create the zone **before** you point the registrar at Cloudflare. Otherwise the zone gets a different set of nameservers.
- A zone that is removed and added again gets other nameservers. Never reuse names from an earlier zone.

## Proxied or DNS-Only

| Record | Setting |
|---|---|
| A, AAAA or CNAME that serves HTTP or HTTPS | Proxied |
| Mail host names, DKIM and domain-verification CNAMEs | DNS-only |
| SSH, databases, any other protocol | DNS-only, or Spectrum |
| MX, TXT, SRV, CAA, NS and others | Always DNS-only |

- Proxying works on HTTP ports 80, 8080, 8880, 2052, 2082, 2086, 2095 and HTTPS ports 443, 2053, 2083, 2087, 2096, 8443.
- If one A or AAAA record on a name is proxied, **all** A and AAAA records on that name are.
- Proxied records always have a TTL of 300 seconds.
- A DNS-only record that shares the origin's address reveals it. Put mail on a separate address and restrict the origin to Cloudflare's ranges.
- NTLM and Kerberos do not work through the proxy.
- `enforce_dns_only` is an account-wide emergency switch. It exposes the origins behind all proxied records, in every zone, and removes their WAF, DDoS protection and caching. Origin CA certificates then fail in browsers. Never use it without the account owner's approval.

## CNAME Flattening

- A CNAME at the zone apex works on every plan, because Cloudflare answers with the final addresses.
- Paid plans can flatten all CNAMEs (`flatten_all_cnames`) or single ones (`"settings":{"flatten_cname":true}`).
- Flattening hides the CNAME, so it breaks services that verify a domain by reading it.
- A CNAME to a name in another Cloudflare account returns error 1014, unless that service uses Cloudflare for SaaS.
- A target without an address gives an empty answer, which looks like slow propagation.

## DNSSEC

Order matters more than any setting. A wrong order gives SERVFAIL at validating resolvers.

| Task | Order |
|---|---|
| Enable | Zone active, then `cf dns dnssec edit --status active`, then the DS record at the registrar |
| Disable | Remove the DS at the registrar, wait for its TTL, then disable in Cloudflare |
| Move a signed domain to Cloudflare | Remove the DS, wait until its TTL has passed, change nameservers, then enable again |
| Move without an unsigned period | Multi-signer DNSSEC, if the old provider can publish external DNSKEY records |

- Cloudflare signs with algorithm 13 (ECDSA P-256). The registrar and the TLD must support it.
- Cloudflare publishes CDS and CDNSKEY. Registrars that read them, Cloudflare Registrar among them, set the DS by themselves. Check with `dig DS example.com`.
- `pending` means that the DS is missing at the parent. `active` means that it is there.
- NSEC3 is Enterprise only and needed only for compliance. The default denial method already prevents zone walking.
- Two active providers need multi-signer DNSSEC.

## Nameservers and Foundation DNS (Enterprise)

- Standard zones get two `*.ns.cloudflare.com` names. Nobody can choose or change them, including Support.
- Foundation DNS adds advanced nameservers: three names on `foundationdns.com`, `.net` and `.org`, in three anycast groups, with a slower release process. Both advanced nameservers and account-specific DNSSEC keys are opt-in.
- Turn on advanced nameservers with `nameservers.type: "cloudflare.advanced"`. The old `foundation_dns` boolean was removed from 2026-11-23, and requests that send it are rejected.
- Nameserver sets (**beta**, Enterprise) give several zones the same custom names, and can use the advanced anycast groups.
- With advanced nameservers, a wildcard does not cover an empty non-terminal. Test wildcards before you switch.

## Zone Transfers (Enterprise)

- **Transfer source addresses are changing.** Cloudflare's old source ranges stop working on **2027-03-31**. Allow `104.30.167.163`, `104.30.167.173` and `2a09:bac0:1000:c47::/64` at the other provider now, test, and only then remove the old ones.
- Check that the first transfer has finished before you delegate to a secondary zone. Cloudflare answers for it at once, and resolvers cache the empty answers.
- Always use TSIG. If one linked peer has it, all peers of the zone must use the same key.
- Proxying on a secondary zone needs the Secondary DNS Override add-on, and does not work with pre-signed DNSSEC.
- As primary, Cloudflare does not transfer CAA records. Create them at the other provider.

## Internal DNS, DNS Firewall and 1.1.1.1

| Product | Use for | Notes |
|---|---|---|
| Internal DNS | Private zones and split horizon | GA since 2026-07-15; included with Gateway for Enterprise; answered only through Gateway resolver policies |
| Private origins | Proxying a public name to a private address | GA since 2026-10-30; the account team enables it |
| DNS Firewall | Shielding your **own** nameservers | Enterprise add-on; caches, limits rates, serves stale answers |
| 1.1.1.1 | Public resolver | DoH, DoT and ODoH; `1.1.1.2` blocks malware, `1.1.1.3` also adult content |

Deleting a view that a resolver policy still uses makes those queries fail with SERVFAIL.

## Limits

| Limit | Free | Pro, Business | Enterprise |
|---|---|---|---|
| Records | 200 per zone (1,000 if created before 2024-09-01) | 3,500 per zone | 1,000,000 per account, public and internal counted separately |
| Changes per batch | 200 | 3,500 | 3,500 |
| Lowest DNS-only TTL | 60 s | 60 s | 30 s |
| Record tags | No | Yes | Yes |
| Zone analytics history | 31 days | 31 days | 62 days |

Imports are limited to three requests per minute per user. The docs give a 256 KiB zone file limit, but the API description in `cf` 1.4.0 says 32 MiB. Split files above 256 KiB.

## Terraform

Provider v5 renamed `cloudflare_record` to `cloudflare_dns_record`, and `value` to `content`:

```hcl
resource "cloudflare_dns_record" "www" {
  zone_id = var.zone_id
  name    = "www"
  type    = "A"
  content = "192.0.2.10"
  ttl     = 1
  proxied = true
}
```

Upgrade v4 code with Cloudflare's `tf-migrate`, and create code from an existing zone with `cf-terraforming`. For module design, use the `terraform` skill in the devops plugin.

## Pitfalls

**The zone stays in "Pending Nameserver Update"**
- Cause: the parent publishes other nameservers, a typing error, or an old DS record.
- Fix: compare `dig +trace example.com NS +noall +authority +nodnssec` with the names from `cf zones get`. Check `dig DS example.com`. Then run `cf zones activation-check activate --zone <ZONE_ID>`.

**The domain fails only at some resolvers after a move**
- Cause: SERVFAIL from an old DS record.
- Fix: remove the DS at the registrar and wait for its TTL.

**A record exists but does not resolve**
- Cause: an NS record at or above that name delegates it elsewhere.
- Fix: `cf dns records list --zone <ZONE_ID> --include-shadow-metadata true` shows `shadowed_by`. A record with `is_glue` is still needed.

**Records were missing after onboarding**
- Cause: the quick scan guesses common names. It misses unusual hosts and custom DKIM selectors.
- Fix: import a zone file from the old provider and compare the two before changing nameservers.

**A proxied record turned DNS-only after a script ran**
- Cause: `update` or a batch `puts` without `proxied`.
- Fix: use `edit` or `patches` for partial changes.

**`dig` shows a `_dc-mx` name nobody created**
- Cause: the MX record points to a proxied host, so Cloudflare adds a direct name that reveals the origin.
- Fix: give mail its own DNS-only host name, on another address if possible.

**An active zone answers REFUSED after conversion from secondary to full**
- Cause: pre-signed DNSSEC is still on.
- Fix: turn it off, then use Cloudflare's own signing.

## Official Vendor Sources
Cite and fetch only these domains for Cloudflare DNS; anything else needs owner vetting.
- Vendor: Cloudflare
- Domains: `developers.cloudflare.com`, `blog.cloudflare.com`
- Key pages: https://developers.cloudflare.com/dns/, https://developers.cloudflare.com/dns/manage-dns-records/how-to/batch-record-changes/, https://developers.cloudflare.com/dns/dnssec/, https://developers.cloudflare.com/cf/, https://developers.cloudflare.com/ssl/post-quantum-cryptography/pqc-cloudflare-products/

## Post-Quantum Cryptography (PQC)

As of 2026-12, Cloudflare's edge offers hybrid ML-KEM (`X25519MLKEM768`) by default to TLS 1.3 clients, which covers the dashboard and `api.cloudflare.com` used to manage DNS; authoritative DNSSEC signing is classical (ECDSA P-256). IANA has assigned ML-DSA-44 DNSSEC algorithm 18, and since 2026-09-10 the 1.1.1.1 resolver validates it, but Cloudflare authoritative DNS does not sign with it yet. Whether 1.1.1.1 DoH/DoT negotiate ML-KEM is not confirmed in a document checked here [UNVERIFIED] -- test it.

- **Always verify the resolver leg yourself**: `openssl s_client -connect one.one.one.one:853 -tls1_3 -groups X25519MLKEM768 -brief` (OpenSSL 3.5+ client) should report `X25519MLKEM768`; without it, DoT/DoH queries are harvest-now-decrypt-later exposed. DNSSEC signatures are not.
- **Always make API/IaC clients PQ-capable** (OpenSSL 3.5+, Go 1.24+ with go.mod >= 1.24, current browsers) so token-bearing management traffic uses the hybrid group Cloudflare already offers.
- **Keep TSIG on Secondary DNS transfers** -- HMAC is symmetric and fine; the transfer itself is plaintext AXFR, so do not put confidential names in a transferred zone. Use Internal DNS for them.
- **Never plan PQC DNSSEC signing on Cloudflare authoritative yet** -- keys are Cloudflare-managed ECDSA P-256 until Cloudflare ships ML-DSA-44 signing. See the `dns` skill for cross-platform guidance.

Read `references/encryption.md` for storage and transport encryption, PQ status (edge, origin, DNSSEC), actions and sources.

## Reference Files

- `references/cf-workflows.md` -- Tested `cf` commands for zones, records, bulk changes with rollback, import and export, DNSSEC, settings, transfers, Internal DNS and DNS Firewall. Read before running or scripting any change.
- `references/architecture.md` -- How each product behaves, with plans and limits. Read for design and troubleshooting.
- `references/encryption.md` -- Storage and transport encryption, edge and origin post-quantum key agreement, ML-DSA DNSSEC status. Read for security reviews.

## Script

- `scripts/New-DnsRollbackBatch.ps1` -- PowerShell 7.5 or later. Builds the reverse of a `bulk-apply` file from the saved records. Works offline and changes nothing. Tested with sample data, not with a live zone.

## Sources

- https://developers.cloudflare.com/dns/
- https://developers.cloudflare.com/dns/zone-setups/
- https://developers.cloudflare.com/dns/zone-setups/reference/domain-status/
- https://developers.cloudflare.com/dns/zone-setups/troubleshooting/pending-nameservers/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/access-control-lists/cloudflare-ip-addresses/
- https://developers.cloudflare.com/dns/proxy-status/
- https://developers.cloudflare.com/dns/proxy-status/enforce-dns-only/
- https://developers.cloudflare.com/dns/cname-flattening/set-up-cname-flattening/
- https://developers.cloudflare.com/dns/manage-dns-records/
- https://developers.cloudflare.com/dns/manage-dns-records/how-to/import-and-export/
- https://developers.cloudflare.com/dns/manage-dns-records/reference/shadowed-records/
- https://developers.cloudflare.com/dns/dnssec/
- https://developers.cloudflare.com/dns/foundation-dns/
- https://developers.cloudflare.com/dns/internal-dns/
- https://developers.cloudflare.com/dns/dns-firewall/
- https://developers.cloudflare.com/changelog/post/2026-11-23-remove-foundation-dns-boolean/
- https://developers.cloudflare.com/fundamentals/reference/network-ports/
- https://developers.cloudflare.com/terraform/best-practices/
- `cf` 1.4.0 help output, schema and dry runs, run locally 2026-12-24

Fetched: 2026-12-24
