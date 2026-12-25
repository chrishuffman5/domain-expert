# Command Map

Read this to go from a task to a command. Names and flags were checked against `cf` 1.4.0 on 2026-12-24. The generated surface changes between releases, so confirm with `<command> --help` before a change that matters.

## Shape

> Source: https://github.com/cloudflare/cf/blob/main/packages/cli/README.md

`cf <product> [group...] <operation> [id] [flags]`

| Verb | Usual meaning |
|---|---|
| `list`, `get` | Read |
| `create` | New object |
| `edit` | Partial change |
| `update`, `replace` | Often a full overwrite. Read `--help` |
| `bulk-*` | Many items in one request |
| `delete` | Asks first; needs `--force` without a terminal |

Global flags: `--zone/-z`, `--profile`, `--mode/-m`, `--local`, `--persist-to`, `--quiet/-q`. Add `:file` to a long option to read its value from a UTF-8 file: `--body:file request.json`.

## Zones and DNS

> Source: https://developers.cloudflare.com/cf/get-started/resources/

| Task | Command |
|---|---|
| Find a zone | `cf zones list --name example.com` |
| Add a zone (starts pending) | `cf zones create` |
| Re-check nameservers | `cf zones activation-check activate --zone <ZONE_ID>` |
| List records | `cf dns records list --zone example.com --type A` |
| Create a record | `cf dns records create --zone <ZONE_ID> --body '<JSON>'` |
| Change some fields | `cf dns records edit <RECORD_ID> --zone <ZONE_ID> --body '<JSON>'` |
| Overwrite a record | `cf dns records update <RECORD_ID> --zone <ZONE_ID> --body '<JSON>'` |
| Many changes at once | `cf dns records bulk-apply --zone <ZONE_ID> --body:file changes.json` |
| Back up a zone | `cf dns records export --zone example.com > zone.txt` |
| Import a zone file | `cf dns records import --zone <ZONE_ID> --file zone.txt` |
| DNSSEC, settings, transfers | `cf dns dnssec`, `cf dns settings`, `cf dns zone-transfers` |

- Before every bulk change, save both the export and the JSON from `cf dns records list` (all pages, with IDs). There is no undo: importing a zone file does not remove added records or revert edits, so write the reverse batch from that JSON.
- `bulk-apply` runs deletes, then patches, puts and posts, in one database transaction. Propagation to the edge is not atomic.
- Export leaves out records that Workers manage.

For DNS work, use the `cloudflare-dns` skill in the networking plugin. It has the full `cf` workflows for records, bulk changes with a rollback script, DNSSEC, settings and zone transfers, and the design rules.

## Zone settings, TLS and cache

> Source: https://developers.cloudflare.com/cache/how-to/purge-cache/

| Task | Command |
|---|---|
| Read a setting | `cf zones settings get min_tls_version --zone <ZONE_ID>` |
| Change a setting | `cf zones settings edit min_tls_version --zone <ZONE_ID> --body '{"value":"1.2"}'` |
| Certificates | `cf ssl certificate-packs`, `cf ssl custom-certificates`, `cf ssl universal settings` |
| Automatic key exchange to origin | `cf ssl auto-origin-tls-kex get --zone <ZONE_ID>` |
| Required key exchange to origin | `cf zones origin-tls-compliance-modes` |
| Purge URLs | `cf cache purge --zone <ZONE_ID> --body '{"files":["https://example.com/a.css"]}'` |
| Mark stale, revalidate | `cf cache invalidate --zone <ZONE_ID> --body '{"tags":["release"]}'` |

- Prefer `invalidate` after a deploy, when most content is unchanged. Use `purge` when content must not be served again.
- `{"purge_everything":true}` sends all traffic to the origin. Ask before running it.

## Rules and security

| Task | Command |
|---|---|
| List rulesets | `cf rulesets list --zone <ZONE_ID>` |
| Custom WAF rules in force | `cf rulesets entrypoint get http_request_firewall_custom --zone <ZONE_ID>` |
| Add one rule | `cf rulesets rules create <RULESET_ID> --zone <ZONE_ID> --body:file rule.json --validate-only` |
| Zero Trust objects | `cf zero-trust access`, `cf zero-trust gateway`, `cf zero-trust devices` |
| Reach an Access-protected app | `cf access login <URL>`, `cf access curl <URL>` |
| Audit log | `cf audit-logs list` |

- Pass `--zone` on every `cf rulesets` command meant for a zone. Without it the command acts on the account, and `CLOUDFLARE_ZONE_ID` is ignored.
- `cf rulesets entrypoint replace` replaces the whole list of rules. Add single rules with `cf rulesets rules create`.
- `--validate-only` asks the API to check the rule without saving it. `--dry-run` never reaches the API.

Rule design belongs to `cloudflare-waf` and `cloudflare-zt` in the security plugin.

## Storage and data

| Task | Command |
|---|---|
| Create a bucket | `cf r2 buckets create --name media --location-hint weur` |
| Upload, download | `cf r2 objects put <KEY> --bucket-name media --file ./a.png`, `cf r2 objects get <KEY> --bucket-name media > a.png` |
| Lifecycle rules | `cf r2 buckets lifecycle get media`, `cf r2 buckets lifecycle replace media --body:file rules.json` |
| Short-lived S3 credentials | `cf r2 temporary-credentials create` |
| Create a D1 database | `cf d1 create --name orders --jurisdiction eu` |
| Query D1 | `cf d1 query <DATABASE_ID> --sql "SELECT 1"` |
| D1 migrations | `cf d1 migrations create`, `cf d1 migrations list <DATABASE_ID>`, `cf d1 migrations apply <DATABASE_ID>` |
| D1 point-in-time restore | `cf d1 time-travel get-bookmark <DATABASE_ID>`, `cf d1 time-travel restore <DATABASE_ID>` |
| KV namespace | `cf kv namespaces create --title config` |
| KV values | `cf kv keys put <KEY> --namespace-id <ID> --body "value"`, `cf kv keys get <KEY> --namespace-id <ID>` |
| Hyperdrive | `cf hyperdrive list`, `cf hyperdrive create --body:file hyperdrive.json` |
| Vectorize | `cf vectorize create`, `cf vectorize vectors query` |

- `cf r2 objects put` goes through the API and is limited to 300 MB per object. Use the S3-compatible API or a Worker for larger files or bulk transfer.
- Jurisdiction is chosen at creation. For a bucket in a jurisdiction, pass `--cf-r2-jurisdiction` on every later object command.
- Take a D1 bookmark before a migration, so you can restore to it.
- `cf d1 migrations apply` uses `./migrations` and the `d1_migrations` table unless you pass `--dir`, `--pattern` or `--table`.

## Workers operations

> Source: https://developers.cloudflare.com/cf/projects/

| Task | Command |
|---|---|
| List or inspect | `cf workers list`, `cf workers get <WORKER>` |
| Versions | `cf workers versions list --worker <WORKER>` |
| Upload without traffic | `cf workers versions create` |
| Shift traffic or roll back | `cf workers deployments create --worker <WORKER> --strategy percentage --versions '<JSON>'` |
| Apply routes and schedules only | `cf workers triggers deploy` |
| Live events | `cf observability tail --worker <WORKER>` |
| Startup profile | `cf workers check` |
| Secrets | `cf workers secrets list --worker <WORKER>`, `cf workers secrets bulk-edit` |
| Delete | `cf workers delete <WORKER>` |

- Percentages in `--versions` must add up to 100.
- `cf observability tail` needs Workers Logs turned on. It prints one JSON event per line, and each user can run one tail per Worker.
- `cf workers delete --force` skips only the prompt. A Worker that others reference also needs `--delete-with-references`.
- Inside a project, these commands use `worker.name` from the config when `--worker` is omitted. Pass it explicitly in scripts.

## Messaging, workflows, containers

| Task | Command |
|---|---|
| Create a queue | `cf queues create --queue-name jobs` |
| Look at messages | `cf queues messages peek <QUEUE_ID>` |
| Drop all pending messages (cannot be undone; ask first) | `cf queues purge start <QUEUE_ID> --delete-messages-permanently` |
| Start a workflow | `cf workflows instances create <WORKFLOW> --body '{"params":{"id":"1"}}'` |
| Workflow status | `cf workflows instances get <INSTANCE_ID> --workflow-name <WORKFLOW>` |
| Containers | `cf containers applications`, `cf containers ssh <ID>` |

- On `cf workflows instances create`, `--params` sends a string even when it is valid JSON. Use `--body` to send an object.

## Tunnels

| Task | Command |
|---|---|
| Create | `cf tunnels create --name office --config-source cloudflare` |
| Get the run token | `cf tunnels token get <TUNNEL_ID>` |
| Run | `cf tunnels run <NAME>` |
| Share a local port for a demo | `cf tunnels quick-start http://localhost:3000 --allowed-mail user@example.com` |
| Remote logs | `cf tunnels tail <TUNNEL_ID>` |

A tunnel token lets its holder run the tunnel. Handle it as a secret.

## AI

| Task | Command |
|---|---|
| Models and their inputs | `cf ai models list`, `cf ai get-model-schema`, `cf ai run <MODEL> --help` |
| Run a model | `cf ai run <MODEL> --body '<JSON>'` |
| Gateways | `cf ai-gateway gateways list` |

Workers AI model names start with `@cf/`. That is a literal value, not a file reference.

## Account, tokens, billing

> Source: https://developers.cloudflare.com/changelog/post/2026-11-13-spend-management/

| Task | Command |
|---|---|
| Accounts | `cf accounts list` |
| Account-owned tokens | `cf accounts tokens list`, `cf accounts tokens create` |
| Spending limit | see below |

```sh
cf billing spend-policies create --name 'Workers $50 limit' --product-id workers \
  --enabled true --threshold-cents 5000 --action usage_block
```

- `usage_block` stops the product for the whole account when it triggers. Ask before setting it on a production account.
- Several `cf billing usage` operations are marked alpha or restricted in their help text. Do not build reports on them.

## Sources

- https://developers.cloudflare.com/cf/get-started/resources/
- https://developers.cloudflare.com/cf/projects/
- https://developers.cloudflare.com/cf/agents/
- https://developers.cloudflare.com/cf/known-issues/
- https://developers.cloudflare.com/cache/how-to/purge-cache/
- https://developers.cloudflare.com/changelog/post/2026-11-13-spend-management/
- https://github.com/cloudflare/cf/blob/main/packages/cli/README.md
- `cf` 1.4.0 `--help` output

Fetched: 2026-12-24
