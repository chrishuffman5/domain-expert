# SvelteKit 3

## Status
- Current major. 3.0.0 released 2026-10-01; 3.7.0 (2026-12-22) is latest as of 2026-12-25.
- SvelteKit and every first-party adapter moved to new majors together.

## Requirements
| Dependency | Minimum |
|---|---|
| Node.js | 22.17 |
| Svelte | 5.57.1 |
| Vite | 8.0.12 |
| `@sveltejs/vite-plugin-svelte` | 7 |
| TypeScript | 6.0, or 7.1+ (7.x support arrived in Kit 3.5) |

## Adapters (as of 2026-12-25)
| Package | Version | Note |
|---|---|---|
| `@sveltejs/adapter-auto` | 10.0.0 | needs Kit 3.4+ |
| `@sveltejs/adapter-node` | 6.0.8 | bundles with Rolldown |
| `@sveltejs/adapter-static` | 4.0.2 | |
| `@sveltejs/adapter-vercel` | 7.0.5 | no `edge` runtime |
| `@sveltejs/adapter-netlify` | 7.1.2 | |
| `@sveltejs/adapter-cloudflare` | 10.1.0 | needs Kit 3.4+; Workers only, `cloudflare.config.ts` |
| `@sveltejs/adapter-bun` | 1.0.4 | needs Bun 1.4+ |

## What is new
- Configuration is passed to the `sveltekit()` Vite plugin; former `kit.*` options are top level.
- Explicit environment variables: `src/env.ts` with `defineEnvVars`, imported from `$app/env/private` and `$app/env/public`.
- `#lib` subpath imports, `$app/env`, `$app/manifest`, `$app/service-worker`, `$app/tsconfig`.
- Param matchers in one `src/params.ts` (`defineParams`), as functions or Standard Schemas.
- `goto(url, { shallow: true, state })` for shallow routing; `refreshAll()`.
- `handleError` sees every error, with a `kind`: `'app'`, `'framework'`, `'validation'` (server), `'unknown'`.
- Rendering errors go to `+error.svelte` boundaries.
- 3.7.0: `{@attach enhance()}` from `$app/forms` replaces `use:enhance`.

## Migration
1. Upgrade to the latest 2.x and fix its deprecation warnings.
2. Run `npx sv migrate sveltekit-3` on a clean branch.
3. Work through the generated `MIGRATION_TASKS.md`, then delete it.
4. Check the versions the tool wrote. With `sv` 1.12.1 it pinned `@sveltejs/adapter-auto` to `^8.0.0`; set the adapter from the table above.
5. Fix what the tool left (seen on a test project): remove `csrf.checkOrigin` (build error), replace `alias` entries with `package.json` `imports` (deprecation warning), and change `use:enhance` to `{@attach enhance()}`.
6. Run `svelte-check`, tests and a production build.

## Breaking changes to check
| SvelteKit 2 | SvelteKit 3 |
|---|---|
| `svelte.config.js` | `sveltekit({...})` in `vite.config.ts`; the old file fails the build |
| `$lib` | `#lib` declared in `package.json` `imports`, with file extensions (`#lib/db.js`) |
| `$app/environment` | `$app/env` |
| `$app/stores` | removed; `$app/state` |
| `$env/*` | deprecated (removal in Kit 4); `$app/env/*` |
| `$service-worker` | removed; `$app/env`, `$app/manifest`, `$app/paths` |
| `base`, `assets`, `resolveRoute` | removed; `resolve()`, `asset()` (paths without leading `/`) |
| `csrf.checkOrigin` | removed; `csrf.trustedOrigins` |
| `prerender.origin` | `paths.origin` |
| `pushState` / `replaceState` | deprecated; `goto(..., { shallow: true, replace })` |
| `invalidateAll` | deprecated; `refreshAll` (keeps `page.state`) |
| `goto` options `keepFocus` + `noScroll`, `replaceState` | `reset: false`, `replace` |
| `json()`, `text()` | deprecated; `Response.json()`, `new Response()` |
| `error(status, { message, code })` | `error(status, message, { code })` |
| `handleValidationError` | removed; `handleError` with `kind === 'validation'` |
| `Handle`, `HandleServerError` types from `@sveltejs/kit` | from `@sveltejs/kit/hooks` |
| `src/params/*.js` | `src/params.ts` |
| `*.server.ts`, `$lib/server/` | any `server` filename segment or `server/` directory (outside `routes`, `static`) |
| `redirect` to another origin | needs `{ external: true }` or an allow list |
| `data-sveltekit-*="off"` | `"false"` |
| `tsconfig` extends `./.svelte-kit/tsconfig.json` | extends `$app/tsconfig`, with own `include` |

Also: `cookies.set` defaults `path` to `/`; cookie names must be ASCII; `version.pollInterval` defaults to one hour; enhanced form responses carry the `fail()` status; `getRequest`/`setResponse` are synchronous; `@sveltejs/kit/node/polyfills` is gone.

### Adapter changes
- **node:** static files are listed at build time (files added later are not served); only `GET`/`HEAD`; set `paths.origin` or the `ORIGIN` variable behind a proxy (`paths.origin` wins).
- **cloudflare:** `platform.env` and `platform.ctx` are gone; import `env` and `waitUntil` from `cloudflare:workers`, read `request.cf`. Adapter 9 removed Cloudflare Pages support and the `fallback` and `routes`-based setup; adapter 10 replaced `wrangler.jsonc` with `cloudflare.config.ts` and `platformProxy` with `persistState`/`remoteBindings`.
- **vercel:** remove `runtime: 'edge'`.
- **netlify:** the publish directory is an adapter option; Netlify CLI 17.31+.

## Experimental features (not covered by semver)
| Feature | Flags |
|---|---|
| `await` in components | `compilerOptions.experimental.async` |
| Remote functions | `experimental.remoteFunctions` plus the async flag |

```ts
// vite.config.ts
sveltekit({
  compilerOptions: { experimental: { async: true } },
  experimental: { remoteFunctions: true }
})
```

A `*.remote.ts` file without the flag fails the build.

### Remote functions
Exported from a remote module (`data.remote.ts`), always executed on the server, exposed as HTTP endpoints. Validate every argument with a Standard Schema and check authorization inside the function.

| Function | Use |
|---|---|
| `query`, `query.batch`, `query.live` | read; batched read; streaming read from an async generator |
| `form` | write through `<form {...f}>`, works without JavaScript |
| `command` | write from an event handler |
| `prerender` | data computed at build time (public) |

```ts
// src/routes/items/data.remote.ts
import * as v from 'valibot';
import { query, form } from '$app/server';
import { items } from '#lib/server/db.js';

export const getItems = query(async () => items);

export const addItem = form(v.object({ name: v.pipe(v.string(), v.nonEmpty()) }), async ({ name }) => {
  items.push(name);
  void getItems().refresh(); // single-flight update
});
```

```svelte
<script lang="ts">
  import { getItems, addItem } from './data.remote';
</script>

<svelte:boundary>
  <ul>{#each await getItems() as item}<li>{item}</li>{/each}</ul>
  {#snippet pending()}<p>Loading</p>{/snippet}
</svelte:boundary>

<form {...addItem}>
  <input {...addItem.fields.name.as('text')} />
  <button disabled={!!addItem.pending}>Add</button>
</form>
```

Form controls must take their attributes from `field.as(...)`; a hand-written `name` is rejected. Queries cannot read `event.url`, `event.params` or `event.route`, and cannot be used on a fully prerendered page. A successful `form` refreshes all queries and loads unless the handler chooses what to refresh; `command` refreshes nothing by default.

## Pitfalls
- A catch-all `handleError` that returns `{ message: 'Internal error' }` now also rewrites 404s and your own `error()` messages. Branch on `kind`, or return nothing to keep the defaults.
- `npx sv migrate` does not replace a review: see step 5.

## Sources
- https://svelte.dev/docs/kit/migrating-to-sveltekit-3
- https://svelte.dev/docs/kit/remote-functions
- https://svelte.dev/docs/kit/environment-variables
- https://svelte.dev/docs/kit/hooks
- https://svelte.dev/docs/kit/adapter-node and /adapter-cloudflare, /adapter-vercel
- https://github.com/sveltejs/kit (package CHANGELOGs)

Fetched 2026-12-25.
