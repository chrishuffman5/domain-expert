# SvelteKit 2

## Status
- Previous major. 2.0.0 released 2023-12-14; 2.70.4 (2026-11-05) is the newest 2.x as of 2026-12-25.
- No end-of-life or support window found in vendor sources [UNVERIFIED]. Start new work on 3 and plan the upgrade.

## Requirements (2.70.4)
Node 18.13+, Svelte 4 or 5, Vite 5 to 8, TypeScript 5.3+ or 6. PQC and current Vite need a newer Node; use an LTS release.

## Adapters
Kit 2 needs the previous adapter majors. A bare `npm i -D @sveltejs/adapter-node` installs a Kit 3 adapter.

| Package | Kit 2 version |
|---|---|
| `@sveltejs/adapter-auto` | 7 |
| `@sveltejs/adapter-node` | 5 |
| `@sveltejs/adapter-static` | 3 |
| `@sveltejs/adapter-vercel` | 6 |
| `@sveltejs/adapter-netlify` | 6 (needs Kit 2.31+) |
| `@sveltejs/adapter-cloudflare` | 7 |

## Features added during 2.x
| Version | Feature |
|---|---|
| 2.10 | `init` hooks |
| 2.11 | `transport` hook for custom types |
| 2.12 | `$app/state` |
| 2.16 | `PageProps` / `LayoutProps` types |
| 2.26 | `resolve()`, `asset()`, `$app/types` |
| 2.27 | remote functions (experimental) |
| 2.31 | OpenTelemetry tracing, `instrumentation.server.ts` (experimental) |
| 2.43 | async SSR (experimental) |
| 2.62-2.70 | explicit environment variables (experimental); `defineEnvVars` moved to `@sveltejs/kit/env` in 2.70 |

Remote functions changed shape repeatedly in 2.x (form data parsing in 2.42, removal of `buttonProps` in 2.50, removal of `.run()` in 2.61). Check the installed version before copying an example.

## Idioms that differ from 3
- Config lives in `svelte.config.js` (`kit.*`): see `assets/svelte.config.js`. The Vite config is only `plugins: [sveltekit()]`.
- `$lib`, `$app/environment`, `$env/static/*`, `$env/dynamic/*`, `json()`, `text()`, `invalidateAll()`, `pushState`.
- Matchers are `src/params/<name>.js` exporting `match`.
- `handleError` is not called for expected `error()` errors.
- `error()` and `redirect()` are called, not thrown, since 2.0.
- Enhanced forms use `use:enhance`; the attachment form needs Kit 3.7.
- Adapter Cloudflare 7 exposes bindings on `platform.env`; adapter Vercel 6 still accepts `runtime: 'edge'`.

```ts
// vite.config.ts
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({ plugins: [sveltekit()] });
```

## Pitfalls
- Svelte 5.62+ warns about `use:enhance` (`action_deprecated`) and about `{@const}` in the file Kit 2 generates (`.svelte-kit/generated/root.svelte`). The build still succeeds.
- `csrf.checkOrigin` is deprecated; use `csrf.trustedOrigins`.

## Upgrading
Go to the newest 2.x, clear warnings, then follow `references/versions/sveltekit-3.md`.

## Sources
- https://github.com/sveltejs/kit (packages/kit/CHANGELOG.md)
- https://svelte.dev/docs/kit/migrating-to-sveltekit-3
- https://svelte.dev/docs/kit/migrating-to-sveltekit-2

Fetched 2026-12-25.
