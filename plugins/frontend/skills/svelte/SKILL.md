---
name: svelte
description: "Covers Svelte 5 and SvelteKit 3 (and 2): the compiler model (no virtual DOM), runes reactivity system ($state, $derived, $effect, $props, $bindable), SvelteKit routing (+page, +layout, +server, load functions, form actions, remote functions), attachments, async Svelte, SSR/hydration, adapters, snippets, testing, and migration from Svelte 4 or SvelteKit 2. Use for \"Svelte\", \"svelte\", \"SvelteKit\", \"runes\", \"$state\", \"$derived\", \"$effect\", \"$props\", \"Svelte 5\", \"+page.svelte\", \"load function Svelte\", \"form actions Svelte\" questions."
license: MIT
---

# Svelte / SvelteKit

This skill covers Svelte 5 and SvelteKit 3, with SvelteKit 2 for existing apps.

## Versions (as of 2026-12-25)

| Package | Latest | Notes | File |
|---|---|---|---|
| `svelte` | 5.63.0 | current major; runes | `references/versions/svelte-5.md` |
| `@sveltejs/kit` | 3.7.0 | 3.0 released 2026-10-01; Node 22.17+, Svelte 5.57.1+, Vite 8.0.12+, TypeScript 6 or 7.1+ | `references/versions/sveltekit-3.md` |
| `@sveltejs/kit` 2.x | 2.70.4 | previous major; no published end date | `references/versions/sveltekit-2.md` |

Feature stability:

| Feature | Status |
|---|---|
| Runes, snippets, attachments (`{@attach}`, 5.29+) | stable |
| Actions (`use:`), `class:`, legacy (non-runes) mode | deprecated since Svelte 5.62 |
| `await` in components (`compilerOptions.experimental.async`) | experimental until Svelte 6 |
| Remote functions (`experimental.remoteFunctions`) | experimental |

Check the project's installed majors first. Kit 2 and 3 differ in config file, import paths and adapter versions.

Areas covered: runes, snippets, attachments, routing, load functions, form actions, remote functions, rendering modes, adapters, hooks, environment variables, testing, deployment, migration.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Routing / Data Flow** -- Load `references/patterns/routing.md`
   - **Runes / Reactivity** -- Load `references/patterns/runes.md`
   - **Architecture / Design** -- Load `references/architecture.md`
   - **Deployment** -- Load `references/patterns/deployment.md`
   - **Best Practices** -- Load `references/best-practices.md`
   - **Configuration** -- `assets/vite.config.ts` (Kit 3) or `assets/svelte.config.js` (Kit 2)
   - **Upgrade / version question** -- Load the matching file in `references/versions/`

2. **Identify context** -- Determine if the question is about Svelte components, SvelteKit routing/data, or server-side features. These have different APIs and patterns.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Svelte-specific reasoning. Consider the compiler model (no runtime framework), runes semantics, and SvelteKit's server/client boundary.

5. **Recommend** -- Provide actionable guidance with code examples. Use Svelte 5 runes syntax (not Svelte 4 patterns) unless explicitly migrating.

6. **Verify** -- Suggest validation steps (Svelte compiler warnings, SvelteKit type generation, test assertions).

## Core Expertise

### Compiler Model

Svelte is a compiler, not a runtime framework. There is no virtual DOM. `.svelte` files compile at build time into optimized vanilla JavaScript that surgically updates the DOM via direct DOM mutation calls.

The compiler traces which reactive values flow into which DOM expressions and generates minimal update code per expression. A state variable used in three template locations produces three independent update paths.

**Module modes:**
- `.svelte` -- component files compiled by `@sveltejs/vite-plugin-svelte`
- `.svelte.ts` / `.svelte.js` -- non-component modules that can use runes (shared reactive state)

### Runes System (Svelte 5)

Runes are `$`-prefixed compiler directives that declare reactivity.

```svelte
<script lang="ts">
  // $state -- reactive state (deep proxy for objects/arrays)
  let count = $state(0);
  let user = $state({ name: 'Alice', age: 30 });
  let items = $state<string[]>([]);

  // $state.raw -- opt out of deep reactivity
  let data = $state.raw(hugeArray);

  // $derived -- computed values (lazy, cached; may be reassigned temporarily)
  let doubled = $derived(count * 2);
  let label = $derived.by(() => count > 10 ? 'high' : 'low');

  // $effect -- side effects (runs after DOM update)
  $effect(() => {
    console.log(count);           // auto-tracked
    return () => { /* cleanup */ };
  });

  // $props -- component props
  let { name, age = 18 }: { name: string; age?: number } = $props();

  // $bindable -- two-way bindable props
  let { value = $bindable('') } = $props();
</script>
```

### SvelteKit Routing

Filesystem-based routing under `src/routes/`. Every folder maps to a URL segment.

| File | Purpose |
|---|---|
| `+page.svelte` | Page UI component |
| `+page.js` | Universal load (server + client) |
| `+page.server.js` | Server-only load + form actions |
| `+layout.svelte` | Shared UI wrapper |
| `+layout.js` / `+layout.server.js` | Layout load functions |
| `+server.js` | API endpoint (GET, POST, etc.) |
| `+error.svelte` | Error UI |

Route syntax:
```
src/routes/
  blog/[slug]/+page.svelte         -> /blog/:slug
  blog/[...rest]/+page.svelte      -> /blog/a/b/c (catch-all)
  blog/[[optional]]/+page.svelte   -> /blog or /blog/value
  (group)/admin/+page.svelte       -> /admin (group adds no URL)
```

### Load Functions

```js
// +page.server.js -- server only (has access to cookies, locals, DB)
import { redirect } from '@sveltejs/kit';

export async function load({ params, locals, cookies }) {
  if (!locals.user) redirect(302, '/login');
  return { stats: await db.getUserStats(locals.user.id) };
}
```

```svelte
<!-- +page.svelte -->
<script lang="ts">
  import type { PageProps } from './$types';
  let { data }: PageProps = $props();
</script>
<h1>{data.stats.title}</h1>
```

### Form Actions

```js
// +page.server.js
import { fail, redirect } from '@sveltejs/kit';

export const actions = {
  default: async ({ request }) => {
    const data = await request.formData();
    const email = data.get('email');
    if (!email) return fail(422, { missing: true });
    await sendEmail(email);
    redirect(303, '/success');
  }
};
```

```svelte
<script>
  import { enhance } from '$app/forms';
  let { form } = $props();
</script>

<!-- Kit 3.7+. Older versions: <form method="POST" use:enhance> -->
<form method="POST" {@attach enhance()}>
  <input name="email" value={form?.email ?? ''} />
  <button>Send</button>
</form>
```

### Hooks

```js
// src/hooks.server.js
export async function handle({ event, resolve }) {
  event.locals.user = await validateSession(event.cookies.get('session'));
  return resolve(event);
}
```

## Common Pitfalls

**1. Using Svelte 4 syntax in runes mode**
`$:` reactive declarations, `export let`, and `<slot />` do not work in runes mode. Use `$derived`, `$props`, and `{@render children()}`.

**2. Effect cycles**
Reading and writing the same `$state` in a `$effect` creates an infinite loop. Use `$derived` for computed values.

**3. `$props()` outside component initialization**
`$props()` must be called at the top level of `<script>`, never inside a function.

**4. Missing `$bindable` on bound props**
Parent `bind:value` requires child to declare `let { value = $bindable() } = $props()`.

**5. `window`/`document` in SSR**
These globals do not exist on the server. Use `$effect` (browser-only) or `import { browser } from '$app/env'` (Kit 2: `$app/environment`).

**6. Browser-only libraries**
Dynamic import inside `onMount`: `onMount(async () => { const lib = await import('lib'); })`.

**7. Stale `PageData` types**
After adding/changing load functions, restart dev server or run `npx svelte-kit sync`.

**8. CSRF error on form POST**
SvelteKit validates the `Origin` header. Behind a proxy, set `paths.origin` (Kit 3) or `ORIGIN` (adapter-node). Allow other origins with `csrf.trustedOrigins`; `checkOrigin` is deprecated in Kit 2 and removed in Kit 3.

**9. 404 on direct URL access (static adapter)**
Prerender the routes, or for SPA mode set `adapter({ fallback: '200.html' })`.

**10. Store `$` shorthand confusion in runes**
`$myStore` auto-subscription works in runes mode. Prefer `.svelte.ts` `$state` objects or classes for new shared state.

**11. Exporting reassigned or derived state**
A module cannot export a `$derived` value or a `$state` variable it reassigns (compile error). Export an object, a class instance or a getter function.

**12. `svelte.config.js` in a Kit 3 project**
The build fails. Move the options into `sveltekit({...})` in `vite.config.ts`.

## Official Vendor Sources
Cite and fetch only these domains for Svelte / SvelteKit; anything else needs owner vetting.
- Vendor: Svelte project; SSR runtime for `adapter-node`: Node.js project
- Domains: `svelte.dev`, `github.com/sveltejs`, `nodejs.org`
- Key pages: https://svelte.dev/docs/kit/environment-variables, https://svelte.dev/docs/kit/@sveltejs-kit, https://svelte.dev/docs/kit/migrating-to-sveltekit-3, https://svelte.dev/docs/kit/remote-functions, https://svelte.dev/docs/svelte/await-expressions, https://nodejs.org/en/blog/release/v24.9.0

## Post-Quantum Cryptography (PQC)

As of 2026-12, SvelteKit's PQC posture is its adapter's: `adapter-node` serves through Node's TLS (or the proxy in front), `adapter-vercel`/`adapter-cloudflare` through the platform edge, and `adapter-static` through whatever host serves the files. The browser decides its side of the client leg.

- Always run `adapter-node` on Node 22.20.0+/24.9.0+ (bundled OpenSSL 3.5) so the listener and server-side `load`/`+server.js` `fetch` calls both get hybrid ML-KEM; behind nginx, set the group list there.
- Never mark secrets public or encrypt them client-side; keep them private in `$app/env/private` (SvelteKit 3; the `$env/*` modules are deprecated) or `$env/static/private` (SvelteKit 2) and server modules.
- Verify the deployed origin, not the Vite dev server: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

Sources: https://svelte.dev/docs/kit/environment-variables (fetched 2026-12-05); https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Compiler model, runes, SvelteKit routing, load functions, form actions, SSR, adapters. Read for "how does X work" questions.
- `references/best-practices.md` -- Runes patterns, data flow, deployment, testing. Read for design and quality questions.
- `references/diagnostics.md` -- Compiler errors, SSR issues, runes migration pitfalls. Read when troubleshooting.
- `references/encryption.md` -- Env var privacy, cookie defaults, TLS and PQC status, sources. Read for secrets/encryption questions.

## Version Files

- `references/versions/svelte-5.md` -- Svelte 5 minors, attachments, async Svelte, 5.62 deprecations
- `references/versions/sveltekit-3.md` -- Kit 3 requirements, breaking changes, migration, remote functions, adapter majors
- `references/versions/sveltekit-2.md` -- Kit 2 adapter versions, feature history, idioms that differ

## Configuration References

- `assets/vite.config.ts` -- SvelteKit 3 configuration (all options live here) with Vitest setup
- `assets/svelte.config.js` -- SvelteKit 2 only

## Pattern Guides

- `references/patterns/runes.md` -- $state/$derived/$effect patterns, shared state, Svelte 4 migration
- `references/patterns/routing.md` -- +page, +layout, +server, load functions, form actions, hooks
- `references/patterns/deployment.md` -- Adapter selection, env variables, prerendering strategies
