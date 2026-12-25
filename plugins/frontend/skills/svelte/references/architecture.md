# Svelte/SvelteKit Architecture Reference

> Covers Svelte 5 and SvelteKit 3; Kit 2 differences are marked. Last updated: 2026-12-25.

---

## 1. Compiler Model

Svelte is a **compiler**, not a runtime framework. There is no virtual DOM. `.svelte` files compile at build time into optimized vanilla JavaScript that surgically updates the DOM via fine-grained event listeners and direct DOM mutation calls -- no diffing, no reconciliation.

The compiler traces which reactive values flow into which DOM expressions and generates minimal update code per expression. A state variable used in three template locations produces three independent update paths; only affected DOM nodes are touched on change.

**Module modes:**
- `.svelte` -- component files compiled by `@sveltejs/vite-plugin-svelte`
- `.svelte.ts` / `.svelte.js` -- non-component modules that can use runes (shared reactive state)

**Compiler outputs:** `generate: 'client'` (default) or `'server'`; `css: 'injected'` puts styles in the JavaScript.

---

## 2. Runes System (Svelte 5)

Runes are `$`-prefixed compiler directives that declare reactivity. They replace Svelte 4's implicit reactivity.

### $state -- Reactive State

```svelte
<script>
  let count = $state(0);
  let user = $state({ name: 'Alice', age: 30 });   // deep reactive proxy
  let items = $state([]);                            // array mutations tracked

  // Opt out of deep reactivity for large immutable data:
  let data = $state.raw(hugeArray);
</script>
```

Objects and arrays are wrapped in a deep reactive proxy -- nested mutations (`user.age = 31`, `items.push(x)`) are tracked automatically.

### $derived -- Computed Values

```svelte
<script>
  let count = $state(0);
  let doubled = $derived(count * 2);              // single expression
  let label = $derived.by(() => {                 // multi-line
    return count > 10 ? 'high' : 'low';
  });
</script>
```

Lazily computed and cached. Re-runs only when reactive dependencies change. Never cause side effects inside `$derived`.

### $effect -- Side Effects

```svelte
<script>
  $effect(() => {
    const controller = new AbortController();
    fetch(`/api/search?q=${query}`, { signal: controller.signal });
    return () => controller.abort();              // cleanup
  });
</script>
```

Runs **after** DOM update. Dependencies auto-tracked. `$effect.pre` runs before the DOM update.

### $props -- Component Props

```svelte
<script lang="ts">
  let { name, age = 18, ...rest }: { name: string; age?: number } = $props();
</script>
```

Spread `...rest` captures forwarded attributes.

### $bindable -- Two-Way Bindable Props

```svelte
<!-- Child.svelte -->
<script>
  let { value = $bindable('') } = $props();
</script>
<input bind:value />

<!-- Parent: <Child bind:value={myVar} /> -->
```

Without `$bindable`, `bind:` on a prop throws `bind_not_bindable` at runtime.

### Other Runes

- **$inspect(value)** -- dev-only console logging when value changes (stripped in production)
- **$host()** -- accesses host element in custom element mode
- **$state.deep / $derived.deep** (5.63) -- explicit deep proxy

Attachments (`{@attach fn}`) replace actions (`use:`, deprecated in 5.62); see `references/versions/svelte-5.md`.

---

## 3. Snippets

Svelte 5 replaces `<slot />` with snippets and `{@render}`:

```svelte
<!-- Child.svelte -->
<script lang="ts">
  let { children, header }: {
    children: () => any;
    header?: () => any;
  } = $props();
</script>

{#if header}{@render header()}{/if}
<div class="content">
  {@render children()}
</div>
```

```svelte
<!-- Parent usage -->
<Child>
  {#snippet header()}<h1>Title</h1>{/snippet}
  <p>Default content (children)</p>
</Child>
```

Snippets are typed, composable, and can accept parameters.

---

## 4. SvelteKit Routing

Filesystem-based routing under `src/routes/`.

### Special Files

| File | Purpose |
|---|---|
| `+page.svelte` | Page UI component |
| `+page.js` | Universal load (server + client) |
| `+page.server.js` | Server-only load + form actions |
| `+layout.svelte` | Shared UI wrapper for child routes |
| `+layout.js` / `+layout.server.js` | Layout load functions |
| `+server.js` | API endpoint (GET, POST, PUT, DELETE) |
| `+error.svelte` | Error UI for this route segment |

### Route Syntax

```
src/routes/
  blog/[slug]/+page.svelte         -> /blog/any-slug        (params.slug)
  blog/[...rest]/+page.svelte      -> /blog/a/b/c           (params.rest = 'a/b/c')
  blog/[[optional]]/+page.svelte   -> /blog or /blog/value
  (group)/admin/+page.svelte       -> /admin                 (no URL segment)
```

**Route matchers:** used as `[id=integer]`. Kit 3: `src/params.ts` exports `params = defineParams({ integer: ... })` from `@sveltejs/kit/params`. Kit 2: `src/params/integer.js` exports `match(value)`.

---

## 5. Load Functions

### Universal Load (+page.js)

Runs on server and client:

```js
import { error } from '@sveltejs/kit';

export async function load({ params, fetch }) {
  const res = await fetch(`/api/posts/${params.slug}`);
  if (!res.ok) error(404, 'Post not found');
  return { post: await res.json() };
}
```

### Server Load (+page.server.js)

Has access to `cookies`, `locals`, `platform`, `request`:

```js
import { redirect } from '@sveltejs/kit';

export async function load({ locals }) {
  if (!locals.user) redirect(302, '/login');
  return { stats: await db.getUserStats(locals.user.id) };
}
```

### Data Flow and Types

```svelte
<!-- +page.svelte -->
<script lang="ts">
  import type { PageProps } from './$types';
  let { data }: PageProps = $props();
</script>
<h1>{data.post.title}</h1>
```

Layout loads run before page loads. Child pages access layout data via `await parent()`. Use `depends('app:tag')` + `invalidate('app:tag')` for fine-grained re-fetch.

### Streaming

Return un-awaited promises from load to enable streaming:

```js
export async function load({ fetch }) {
  const critical = await fetch('/api/fast').then(r => r.json());
  const slow = fetch('/api/slow').then(r => r.json());     // not awaited
  return { critical, slow };                                 // slow streamed
}
```

---

## 6. Form Actions

Server-side form handling with progressive enhancement:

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
  },
  subscribe: async ({ request }) => {
    /* named action: <form action="?/subscribe"> */
  }
};
```

```svelte
<script>
  import { enhance } from '$app/forms';
  let { form } = $props();
  let submitting = $state(false);
</script>

<form method="POST" {@attach enhance(() => {
  submitting = true;
  return async ({ update }) => { submitting = false; await update(); };
})}>
  <input name="email" value={form?.email ?? ''} />
  <button disabled={submitting}>{submitting ? 'Sending...' : 'Send'}</button>
</form>
```

`enhance` intercepts submit, posts via `fetch`, updates the page without a full reload. Without JS: standard HTML POST. The attachment form needs Kit 3.7; earlier versions use `use:enhance`.

Remote `form` functions are the experimental alternative; see `references/versions/sveltekit-3.md`.

---

## 7. SSR and Rendering Modes

SvelteKit defaults to SSR. Per-route config in `+page.js` or `+layout.js`:

```js
export const ssr = false;        // disable SSR -> SPA behavior
export const csr = false;        // no client JS -> static HTML only
export const prerender = true;   // render at build time
```

**Prerendering with dynamic routes:**
```js
export const prerender = true;
export function entries() {
  return [{ slug: 'hello' }, { slug: 'world' }];
}
```

---

## 8. Adapters

Set in `sveltekit({ adapter })` in `vite.config.ts` (Kit 2: `svelte.config.js`). Transforms the build for a specific deployment target.

| Adapter | Package | Use |
|---|---|---|
| `adapter-auto` | `@sveltejs/adapter-auto` | Auto-detect Vercel/Netlify/Cloudflare |
| `adapter-node` | `@sveltejs/adapter-node` | Node.js / Docker |
| `adapter-static` | `@sveltejs/adapter-static` | Fully static; all routes prerendered |
| `adapter-vercel` | `@sveltejs/adapter-vercel` | Vercel functions (edge runtime: Kit 2 only) |
| `adapter-cloudflare` | `@sveltejs/adapter-cloudflare` | Cloudflare Workers (Pages support removed in adapter 9) |
| `adapter-netlify` | `@sveltejs/adapter-netlify` | Netlify Functions |
| `adapter-bun` | `@sveltejs/adapter-bun` | Bun 1.4+ server (Kit 3) |

---

## 9. Hooks

### Server Hooks (hooks.server.js)

```js
export async function handle({ event, resolve }) {
  event.locals.user = await validateSession(event.cookies.get('session'));
  return resolve(event);
}

// Kit 3 passes every error here. Return nothing to keep the safe default body.
export function handleError({ error, kind }) {
  if (kind === 'unknown') console.error(error);
}
```

### Client Hooks (hooks.client.js)

```js
export function handleError({ error, kind }) {
  if (kind === 'unknown') console.error(error);
}
```

---

## 10. Environment Variables

**Kit 3:** declare variables in `src/env.ts`; private unless `public: true`; `static: true` inlines at build time.

```ts
// src/env.ts
import { defineEnvVars } from '@sveltejs/kit/env';
import * as v from 'valibot';

export const variables = defineEnvVars({
  DATABASE_URL: {},
  PUBLIC_API_URL: { public: true, schema: v.pipe(v.string(), v.url()) }
});
```

Import from `$app/env/private` (server only) or `$app/env/public`.

**Kit 2** (deprecated in 3, removed in 4):

| Module | Visible to browser | Build-time? |
|---|---|---|
| `$env/static/private` | No | Yes |
| `$env/static/public` | Yes | Yes (`PUBLIC_` prefix) |
| `$env/dynamic/private` | No | No (runtime) |
| `$env/dynamic/public` | Yes | No (runtime) |

Importing a private module into client code fails the build.
