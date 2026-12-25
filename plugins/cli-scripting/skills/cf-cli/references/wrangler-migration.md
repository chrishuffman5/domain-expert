# Moving from Wrangler

Read this when a project has a Wrangler configuration file and someone wants to use `cf` for it.

## Decide first

> Source: https://developers.cloudflare.com/cf/wrangler/

Migrate for typed configuration, one CLI, or build-once deploys. Otherwise keep Wrangler for the project and use `cf` for account and resource work. Nothing in the docs read forces an immediate move.

## Procedure

> Source: https://developers.cloudflare.com/cf/wrangler/migrate/

```sh
git status --short                      # must be clean; 1.4.0 no longer checks for you
npm install                             # the Wrangler bundler must be installed locally
cf migrate --dry-run                    # lists files and follow-up items
cf migrate
git diff
cf build && cf deploy --dry-run         # repeat with --mode for each environment
```

1. Work on a branch. `cf migrate` creates `cloudflare.config.ts` and never overwrites an existing one.
2. Resolve every `TODO(@cloudflare)` and then delete the `throw` at the top of the file. Ask the user about choices the tool could not make.
3. Change `package.json` scripts and CI from `wrangler` to `cf`.
4. Add `.cloudflare/` to `.gitignore`, and set `"type": "module"`.
5. Deploy to a non-production mode first and compare bindings, routes and cron schedules.
6. Delete the Wrangler file only after a `cf` deploy has worked and no script uses Wrangler.

- Exit code 1 with `[required]` items is expected. It means work remains, not that the migration failed.
- With several Wrangler files, choose one with `--wrangler-config <PATH>`.

## Bundler

> Source: https://developers.cloudflare.com/cf/wrangler/migrate/#choose-a-bundler

| Project | Result |
|---|---|
| Framework detected | Framework setup chooses the bundler |
| `@cloudflare/vite-plugin` declared | Vite; move build settings to `vite.config.ts` yourself |
| Neither | Wrangler's bundler; settings go to `wrangler.config.ts`, which Cloudflare calls experimental |

Changing the bundler is a separate step with its own risk. Migrate first, then switch.

## Items that always need a person

> Source: https://developers.cloudflare.com/cf/wrangler/reference/

- **Durable Objects:** declare every live class under `worker.exports`, with `sqlite` for `new_sqlite_classes` and `legacy-kv` for `new_classes`. Do not copy old renames or deletions. The wrong storage type or a missing class puts data at risk.
- **Workflows and Containers:** rewrite as `exports.workflow()` and `defineContainer()`.
- **Environments:** each `env.<NAME>` becomes a complete `case` in `switch (ctx.mode)`. Rename an environment called `production` or `development` when building with Vite, because those are Vite's default modes.
- **`routes` with `zone_id`** and **`previews` blocks:** review the result.
- **`site`:** not supported. Move to static assets.

## Command equivalents

> Source: https://developers.cloudflare.com/cf/wrangler/reference/#commands

| Wrangler | `cf` |
|---|---|
| `wrangler login` | `cf auth login` |
| `wrangler dev` | `cf dev` |
| `wrangler deploy` | `cf deploy` |
| `wrangler deploy --env staging` | `cf deploy --mode staging` |
| `wrangler types` | `cf workers types` |
| `wrangler tail <WORKER>` | `cf observability tail --worker <WORKER>` (needs Workers Logs) |
| `wrangler secret put <NAME>` | `cf workers secrets update <NAME> --worker <WORKER> --type secret_text` |
| `wrangler versions upload` | `cf workers versions create` |
| `wrangler d1 execute <DB_NAME> --remote --command "..."` | `cf d1 query <DATABASE_ID> --sql "..."` |
| `wrangler d1 migrations apply <DB_NAME>` | `cf d1 migrations apply <DATABASE_ID>` |

- Wrangler often takes names; `cf` takes the IDs the API uses.
- Some Wrangler data commands are local by default. The `cf` equivalents change **remote** data unless you add `--local`.

## Config equivalents

> Source: https://developers.cloudflare.com/cf/wrangler/reference/#configuration-fields

| Wrangler field | `cloudflare.config.ts` |
|---|---|
| `name`, `main`, `compatibility_date` | `worker.name`, `worker.entrypoint`, `worker.compatibilityDate` |
| `account_id` | top-level `accountId` |
| `vars` | `bindings.text()` or `bindings.json()` |
| `kv_namespaces`, `d1_databases`, `r2_buckets` | `bindings.kv()`, `bindings.d1()`, `bindings.r2()` |
| `services` | `bindings.worker({ worker })` |
| `queues.producers`, `queues.consumers` | `bindings.queue({ name })`, `triggers.queue({ name })` |
| `routes`, custom domains | `triggers.fetch({ pattern, zone })`, `worker.domains` |
| `triggers.crons` | `triggers.scheduled({ schedule })` |
| `migrations` | `worker.exports` (not converted) |
| `env.<NAME>` | a branch on `mode` |
| D1 `migrations_dir`, `migrations_table` | `--dir`, `--table` on `cf d1 migrations apply` |

## Sources

- https://developers.cloudflare.com/cf/wrangler/
- https://developers.cloudflare.com/cf/wrangler/migrate/
- https://developers.cloudflare.com/cf/wrangler/reference/
- https://github.com/cloudflare/cf/blob/main/packages/cli/CHANGELOG.md

Fetched: 2026-12-24
