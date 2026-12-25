# DNS Work with the cf CLI

Read this before you run or script a DNS change on Cloudflare. Installation, sign-in, tokens, profiles, error handling and CI are in the `cf-cli` skill (cli-scripting plugin). Every command here was checked against `cf` 1.4.0 with `--help` or `--dry-run`, not against a live zone.

## Before You Start

> Source: https://developers.cloudflare.com/cf/get-started/

```bash
npm install --global cf        # needs Node.js 22.19 or later
cf auth login                  # or CLOUDFLARE_API_TOKEN for scripts
cf auth whoami --json          # require tokenValid: true; the exit code is 0 even when signed out
```

- Give a DNS job a token for one zone. Records need DNS edit. `cf dns settings` commands also need DNS Settings edit. Creating zones needs an account-level permission, because the zone does not exist yet. Internal DNS views need the account permission "DNS Views".
- Set `CLOUDFLARE_ACCOUNT_ID` in scripts, so that `cf` never has to choose an account.
- Data goes to stdout as JSON. Page information and errors go to stderr.
- Discover more with `cf cli search "<task>"` and `cf schema dns records create`.

## Zones

> Source: https://developers.cloudflare.com/dns/zone-setups/full-setup/setup/

| Task | Command |
|---|---|
| Find a zone | `cf zones list --name example.com` |
| Status and assigned nameservers | `cf zones get --zone <ZONE_ID>` |
| Add a full zone | `cf zones create --name example.com --account-id <ACCOUNT_ID> --type full` |
| Add a partial zone | the same with `--type partial` |
| Check nameservers again | `cf zones activation-check activate --zone <ZONE_ID>` |
| Record usage and quota | `cf dns usage account get --zone <ZONE_ID>` |

**Move a domain to Cloudflare:**

1. Create the zone and note its nameservers.
2. Import a zone file from the old provider. Use the scan only to find gaps, because it checks common names only:

```bash
cf dns records import --zone <ZONE_ID> --file zone.txt --proxied false
cf dns records scan-trigger --zone <ZONE_ID>
cf dns records scan-list --zone <ZONE_ID>       # nothing is added until you accept it with scan-review
```

3. Compare the answers of the new nameservers with the old ones, name by name.
4. Remove the DS record at the registrar if the domain is signed, and wait for its TTL.
5. Change the nameservers. Wait for the status `active`, then proxy web records and enable DNSSEC.

Do not use `cf dns records scan`. It adds what it finds straight to the zone.

## Records

> Source: https://developers.cloudflare.com/dns/manage-dns-records/how-to/create-dns-records/

```bash
Z=<ZONE_ID>
cf dns records list --zone $Z --name-endswith .dev.example.com
cf dns records list --zone $Z --content 192.0.2.10          # everything that points to one address
cf dns records list --zone $Z --proxied false --type A      # possible origin exposure
cf dns records list --zone $Z --include-shadow-metadata true
cf dns records create --zone $Z --body '{"type":"MX","name":"@","content":"mail.example.com","priority":10,"ttl":3600}'
cf dns records edit <RECORD_ID> --zone $Z --body '{"proxied":true}'
cf dns records delete <RECORD_ID> --zone $Z
```

- `"ttl": 1` means automatic. Proxied records always use it.
- `create` never replaces a record. Running it twice on a name can leave two addresses in rotation. Look the record up first.
- Add a `comment` to records that a script owns, and a tag on paid plans (`--tag team:web` filters by it).

**Create or update one record** in PowerShell 7:

```powershell
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true      # stop when cf fails
$zone = $env:CLOUDFLARE_ZONE_ID
$want = @{ type = 'A'; name = 'app.example.com'; content = '192.0.2.10'; ttl = 1; proxied = $true }

$found = @(cf dns records list --zone $zone --type $want.type --name $want.name | ConvertFrom-Json)
if ($found.Count -gt 1) { throw "$($want.name) has $($found.Count) records; decide which one to change" }

$file = New-TemporaryFile
$want | ConvertTo-Json | Set-Content -LiteralPath $file
if ($found.Count -eq 1) { cf dns records edit $found[0].id --zone $zone --body:file $file }
else { cf dns records create --zone $zone --body:file $file }
Remove-Item -LiteralPath $file
```

## Bulk Changes with a Rollback

> Source: https://developers.cloudflare.com/dns/manage-dns-records/how-to/batch-record-changes/

`bulk-apply` runs one database transaction: deletes, then patches, puts and posts. If one item fails, nothing changes. Propagation to the edge is not atomic. The maximum is 200 changes per batch on Free and 3,500 on paid plans.

| List | Needs | Fields you leave out |
|---|---|---|
| `deletes` | `id` | Ignored |
| `patches` | `id` and the changed fields | Stay as they are |
| `puts` | `id`, `name`, `type`, `content` | Return to the default, so `proxied` becomes `false` |
| `posts` | A full record | Default |

**1. Save the current state.** The default page has 100 records. This example asks for 5,000. Compare the count with `total_count` in the `result_info:` line on stderr. If they differ, use the pagination loop in the `cf-cli` skill.

```bash
Z=<ZONE_ID>
cf dns records list --zone $Z --per-page 5000 > before.json || exit 1
jq length before.json
cf dns records export --zone $Z > before.zone
```

**2. Write the change** from that file, not by hand. This one moves every record from one address to another:

```bash
jq --arg old 192.0.2.10 --arg new 192.0.2.20 \
  '{patches: [.[] | select(.type == "A" and .content == $old) | {id, content: $new}]}' before.json > changes.json
jq '.patches | length' changes.json
```

**3. Preview, get approval, apply.** Keep the reply, because it holds the IDs of new records:

```bash
cf dns records bulk-apply --zone $Z --body:file changes.json --dry-run
cf dns records bulk-apply --zone $Z --body:file changes.json > result.json
```

**4. Build the reverse** and keep it with the change ticket:

```bash
pwsh scripts/New-DnsRollbackBatch.ps1 -Before before.json -Changes changes.json -Result result.json > rollback.json
```

Review the file before you apply it with `bulk-apply`. It is right only if nobody else has changed those records since. A deleted record comes back with a new ID, so Terraform state that pointed to the old ID needs a new import.

## Import and Export

> Source: https://developers.cloudflare.com/dns/manage-dns-records/how-to/import-and-export/

- `cf dns records export --zone <ZONE_ID>` writes a BIND zone file. It leaves out records that Workers manage.
- In the file, the tag `cf-proxied:true` or `cf-proxied:false` decides the proxy status and beats `--proxied` on import.
- Names inside CNAME, MX, NS, PTR and SRV content need a trailing dot. `$INCLUDE` is not supported.
- Use import to move a zone, not to restore one. It does not remove records that are missing from the file.

## DNSSEC

> Source: https://developers.cloudflare.com/dns/dnssec/

```bash
cf dns dnssec edit --zone <ZONE_ID> --status active
cf dns dnssec get --zone <ZONE_ID>              # status and DS values for the registrar
cf dns dnssec edit --zone <ZONE_ID> --body '{"dnssec_multi_signer":true}'
cf dns dnssec zsks list --zone <ZONE_ID>        # keys to publish at the other provider
cf dns dnssec edit --zone <ZONE_ID> --body '{"status":"active","dnssec_use_nsec3":true}'   # Enterprise
```

To disable: remove the DS at the registrar, wait for its TTL, and only then use `--status disabled`. `cf dns dnssec delete` works only from the `disabled` state.

## DNS Settings

> Source: https://developers.cloudflare.com/dns/nameservers/nameserver-options/

One command serves two scopes. **With `--zone` it changes one zone. Without it, it changes the account.**

```bash
cf dns settings account get --zone <ZONE_ID>
cf dns settings account edit --zone <ZONE_ID> --body '{"flatten_all_cnames":true}'
cf dns settings account edit --zone <ZONE_ID> --body '{"nameservers":{"type":"cloudflare.advanced"}}'
cf dns settings account edit --zone <ZONE_ID> --body '{"multi_provider":true}'
```

- After a change to advanced nameservers, set the three new names at the registrar. Never send `foundation_dns`, because the API rejects it.
- `multi_provider` makes Cloudflare serve NS records at the apex. Without it they are ignored.
- Nameserver sets: `cf dns settings account nameserver-sets create`, then assign the set to a zone.

**Emergency only:** `cf dns settings account edit --body '{"enforce_dns_only":true}'` turns off the proxy for A, AAAA and CNAME records in every zone of the account and exposes their origins. `architecture.md` lists what stays proxied. Resolvers can keep the old answers for five minutes. Set it to `false` to go back. Get the account owner's approval each time.

## Zone Transfers (Enterprise)

> Source: https://developers.cloudflare.com/dns/zone-setups/zone-transfers/cloudflare-as-secondary/setup/

The account team must enable zone transfers first. Both directions start with a TSIG key and a peer:

```bash
cf dns zone-transfers tsigs create --body:file tsig.json      # name, algo, secret
cf dns zone-transfers peers create --name ns1-provider        # note the peer ID
cf dns zone-transfers peers update <PEER_ID> \
  --body '{"name":"ns1-provider","ip":"192.0.2.53","port":53,"tsig_id":"<TSIG_ID>"}'
```

Keep the TSIG secret in the file, so it does not appear in the process list or shell history. Delete the file afterwards.

**Cloudflare as secondary:**

```bash
cf zones create --name example.com --account-id <ACCOUNT_ID> --type secondary
cf dns zone-transfers incoming create --zone <ZONE_ID> \
  --body '{"name":"example.com.","auto_refresh_seconds":86400,"peers":["<PEER_ID>"]}'
cf dns zone-transfers force-axfr --zone <ZONE_ID>
cf dns records list --zone <ZONE_ID>            # check the content before you delegate
```

**Cloudflare as primary:**

```bash
cf dns zone-transfers outgoing create --zone <ZONE_ID> --body '{"name":"example.com.","peers":["<PEER_ID>"]}'
cf dns zone-transfers outgoing enable --zone <ZONE_ID>
cf dns zone-transfers outgoing status --zone <ZONE_ID>
```

The peer address is where Cloudflare sends NOTIFY. To let the other provider answer the public too, add its nameservers as NS records at the apex, turn on `multi_provider`, and add them at the registrar. Leave these out to keep it as a hidden backup. The addresses to allow on both sides are in `architecture.md`.

## Internal DNS and DNS Firewall (Enterprise)

> Source: https://developers.cloudflare.com/dns/internal-dns/get-started/

```bash
cf zones create --name corp.internal --account-id <ACCOUNT_ID> --type internal
cf dns records create --zone <INTERNAL_ZONE_ID> --body '{"type":"A","name":"git","content":"10.0.0.10"}'
cf dns views create --body '{"name":"office","zones":["<INTERNAL_ZONE_ID>"]}'
cf dns-firewall list
cf dns-firewall get <CLUSTER_ID>
```

The view answers nothing until a Gateway resolver policy selects it. Policies belong to the `cloudflare-zt` skill. Deleting a DNS Firewall cluster loses its addresses for good.

## Verify with dig

> Source: https://developers.cloudflare.com/dns/troubleshooting/dns-debug-endpoints/

```bash
dig www.example.com A @<ASSIGNED_NAMESERVER> +short       # what Cloudflare serves now
dig www.example.com A @1.1.1.1 +short                     # what a resolver has cached
dig +trace example.com NS +noall +authority +nodnssec     # what the parent zone delegates to
dig DS example.com +short                                 # DS at the parent
dig @<ASSIGNED_NAMESERVER> chaos txt id.server +short     # which data center answered
```

A proxied name returns Cloudflare addresses, so `dig` cannot confirm its origin. Read the record with `cf` for that.

## Not in cf

- DNS query analytics by query name or response code come from the GraphQL API datasets `dnsAnalyticsAdaptive` and `dnsAnalyticsAdaptiveGroups`.
- Nameservers and DS records at another registrar are changed there.

## Sources

- https://developers.cloudflare.com/cf/get-started/
- https://developers.cloudflare.com/dns/zone-setups/full-setup/setup/
- https://developers.cloudflare.com/dns/zone-setups/reference/dns-quick-scan/
- https://developers.cloudflare.com/dns/manage-dns-records/how-to/create-dns-records/
- https://developers.cloudflare.com/dns/manage-dns-records/how-to/batch-record-changes/
- https://developers.cloudflare.com/dns/manage-dns-records/how-to/import-and-export/
- https://developers.cloudflare.com/dns/dnssec/
- https://developers.cloudflare.com/dns/dnssec/dnssec-states/
- https://developers.cloudflare.com/dns/dnssec/dnssec-active-migration/
- https://developers.cloudflare.com/dns/dnssec/enable-nsec3/
- https://developers.cloudflare.com/dns/nameservers/nameserver-options/
- https://developers.cloudflare.com/dns/nameservers/custom-nameservers/nameserver-sets/
- https://developers.cloudflare.com/dns/proxy-status/enforce-dns-only/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/cloudflare-as-primary/setup/
- https://developers.cloudflare.com/dns/zone-setups/zone-transfers/cloudflare-as-secondary/setup/
- https://developers.cloudflare.com/dns/internal-dns/get-started/
- https://developers.cloudflare.com/dns/dns-firewall/setup/
- https://developers.cloudflare.com/dns/additional-options/analytics/
- https://developers.cloudflare.com/dns/troubleshooting/dns-debug-endpoints/
- `cf` 1.4.0 help output, schema and dry runs, run locally 2026-12-24

Fetched: 2026-12-24
