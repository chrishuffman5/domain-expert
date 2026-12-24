# Workers Projects: Config, Build, Deploy

Read this for `cloudflare.config.ts` and for `cf init`, `cf dev`, `cf build`, `cf deploy` and `cf previews`.

## Creating a project

> Source: https://developers.cloudflare.com/cf/get-started/first-worker/

| Start from | Command |
|---|---|
| Nothing | `cf init my-worker --package-manager npm` |
| Existing app without Wrangler | `cf init .`, review the diff, commit |
| Existing Wrangler project | `cf migrate` (see `wrangler-migration.md`) |
| A Worker that is only deployed | `cf init --from-worker my-worker` |

- `--from-worker` does not support Python Workers, static assets, container-backed Durable Objects or Node.js compatibility v1. It does not download secret values.
- For existing apps, `cf init .` does not add `.cloudflare/` to `.gitignore`. Add it yourself.
- `cf dev`, `cf build` and `cf deploy` run the same setup when `cloudflare.config.ts` is missing. In CI they apply it without asking.

## Minimal config

> Source: https://developers.cloudflare.com/cf/projects/cloudflare-config/

```ts
import { bindings, defineConfig, exports, triggers } from "cf/config";
import * as entrypoint from "./src/index.ts" with { type: "cf-worker" };

export default defineConfig(({ mode, isPreview }) => {
	// Anything that is not a production build gets separate data and no production triggers.
	const staging = mode === "staging" || isPreview;
	return {
		accountId: "<ACCOUNT_ID>",
		worker: {
			name: staging ? "orders-api-staging" : "orders-api",
			entrypoint,
			compatibilityDate: "2026-12-01",
			env: {
				LOG_LEVEL: bindings.text(isPreview ? "debug" : "info"),
				DB: bindings.d1({ id: staging ? "<STAGING_DB_ID>" : "<PROD_DB_ID>" }),
				JOBS: bindings.queue({ name: staging ? "jobs-staging" : "jobs" }),
				API_KEY: bindings.secret(),
			},
			exports: {
				Counter: exports.durableObject({ storage: "sqlite" }),
			},
			triggers: staging
				? []
				: [
						triggers.fetch({ pattern: "api.example.com/*", zone: "example.com" }),
						triggers.scheduled({ schedule: "0 * * * *" }),
					],
		},
	};
});
```

- Make routes and cron schedules depend on the mode as well as the data bindings. A staging Worker that keeps the production `pattern` takes over the production route.
- `worker.name` and `compatibilityDate` are required, and `entrypoint` for a Worker that runs code.
- Set `"type": "module"` in `package.json`. With `"commonjs"`, the file does not load.
- Import other config files with their `.ts` extension. A missing extension breaks every `cf` command in that directory, not only builds.
- Use builders (`bindings.*`, `triggers.*`, `exports.*`), not hand-written `type` fields.
- `worker.domains` is for custom domains. `triggers.fetch()` is for routes.
- There is no `assets.directory` field. Vite projects use Vite's output; Wrangler-built projects set it in `wrangler.config.ts`.
- `bindings.secret()` declares a secret. It never contains the value.
- Keep the file free of side effects and of code that can fail. API commands execute it too.

## Modes

> Source: https://developers.cloudflare.com/cf/projects/#modes

| Command | Mode without `--mode` |
|---|---|
| `cf dev` with Vite | `development` |
| `cf build`, `cf deploy` with Vite | `production` |
| Builds through Wrangler | undefined |
| API commands | undefined |

- Modes do not merge. Return a complete configuration for each.
- A mode deploys to a separate Worker only when it returns a different `name`.
- Handle undefined as production or as an error, never as staging.
- Of the framework commands, only Vite and Astro accept `--mode`.
- `CLOUDFLARE_ENV` is ignored.

## Build and deploy

> Source: https://developers.cloudflare.com/cf/projects/#deploy

```sh
cf build --mode staging
cf deploy --prebuilt --dry-run
cf deploy --prebuilt --no-provision --message "Fix header parsing" --tag v1.2.0
```

| Flag on `cf deploy` | Use it when |
|---|---|
| `--prebuilt` | The build already ran. Skips automatic setup too |
| `--no-provision` | Production. Missing resource IDs fail instead of creating resources |
| `--secrets-file <PATH>` | Shipping secrets with the version (JSON or `.env`) |
| `--worker <NAME>` | The build holds several Workers |
| `--force` | You mean to replace a traffic split or override remote changes |
| `--containers-rollout <immediate\|gradual\|none>` | Containers are part of the project |

- Build output lives in `.cloudflare/output/v1/`. Move that whole directory between CI jobs.
- A prebuilt deploy reuses the recorded mode. A different `--mode` is rejected.
- `cf deploy ./dist` uploads a finished static folder. It fails when the project has a Worker entrypoint.

## Gradual rollout

> Source: https://developers.cloudflare.com/cf/projects/#upload-a-version

```sh
cf workers versions create --prebuilt --message "v1.3.0"
cf workers deployments create --worker orders-api --strategy percentage \
  --versions '[{"version_id":"<NEW>","percentage":10},{"version_id":"<OLD>","percentage":90}]'
```

- Finish or remove a split before the next `cf deploy`. That command asks before replacing a split with 100% of the new version, and stops without a terminal unless you pass `--force`.
- `cf workers versions create` does not apply triggers. Run `cf workers triggers deploy` for routes, domains, cron, queue consumers and Workflows.

## Durable Object lifecycle

> Source: https://developers.cloudflare.com/cf/projects/cloudflare-config/#manage-durable-object-lifecycle

`worker.exports` replaces Wrangler's `migrations` list. Declare every live class.

| Change | Entry |
|---|---|
| New or live class | `Counter: exports.durableObject({ storage: "sqlite" })` |
| Class created with old KV storage | `storage: "legacy-kv"` |
| Rename | Old name: `{ state: "renamed", renamedTo: "Counter" }`, plus the new live entry |
| Delete, **with its data** | `{ state: "deleted" }`, after removing the class and its bindings |
| Move to another Worker | Deploy the destination with `expecting-transfer`, then the source with `transferred` |

- Get explicit approval before `state: "deleted"`. It retires the namespace.
- Ship lifecycle changes with `cf deploy` at 100%. Versions that disagree about `exports` cannot share traffic, and you cannot roll back across the change.
- Remove a tombstone only after a deploy reports it as stale.

## Previews

> Source: https://developers.cloudflare.com/cf/projects/#deploy-a-preview

`cf previews deploy` builds with `isPreview` set to true and names the preview after the branch.

- Previews use the bindings the config returns. Return separate databases and queues when `isPreview` is true, or previews write to production data.
- A named `bindings.durableObject()` binding points at the **deployed** Worker, even from a preview. Use `ctx.exports` to give each preview its own objects.
- Durable Object-managed Containers are not supported in previews.
- A preview build cannot be deployed to production, and the reverse is also refused.

## Local development

> Source: https://developers.cloudflare.com/cf/projects/#start-development

- `cf dev -- --port 8788` passes flags to the underlying server.
- Local Explorer is at `/cdn-cgi/local/explorer` on the dev URL. It shows local binding data, logs and cron triggers.
- Local secrets come from `.dev.vars` or `.env`. With `.dev.vars` present, Wrangler-built projects ignore `.env`.
- `--local` commands and the Vite dev server share `.cloudflare/state/v3`, so you can seed local data:

```sh
cf d1 migrations apply <DATABASE_ID> --local
cf kv keys put greeting --namespace-id <NAMESPACE_ID> --body "hello" --local
```

- `cf workers types` writes `.cloudflare/types/index.d.ts`. Include that path explicitly in `tsconfig.json`, because wildcards skip dot directories.

## Sources

- https://developers.cloudflare.com/cf/projects/
- https://developers.cloudflare.com/cf/projects/cloudflare-config/
- https://developers.cloudflare.com/cf/projects/config-explorer/
- https://developers.cloudflare.com/cf/get-started/first-worker/
- https://developers.cloudflare.com/changelog/post/2026-12-17-import-a-deployed-worker/
- https://github.com/cloudflare/cf/blob/main/packages/cli/README.md

Fetched: 2026-12-24
