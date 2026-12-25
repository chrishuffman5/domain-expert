# Svelte/SvelteKit Diagnostics Reference

> Troubleshooting guide for compiler errors, SSR issues, and runes migration. Last updated: 2026-12-25. Codes are linkable as `https://svelte.dev/e/<code>`.

---

## 1. Compiler and Runtime Errors

| Code | Cause | Fix |
|---|---|---|
| `rune_outside_svelte` | rune in a plain `.js`/`.ts` file | rename to `.svelte.js`/`.svelte.ts` |
| `legacy_export_invalid`, `legacy_reactive_statement_invalid` | `export let` or `$:` in runes mode | `$props()`, `$derived`, `$effect` |
| `props_invalid_placement` | `$props()` not at component top level | move it |
| `bind_not_bindable` (runtime) | parent binds a prop the child did not mark | `let { value = $bindable() } = $props()` |
| `slot_snippet_conflict` | `<slot>` and `{@render}` in one component | use `{@render}` |
| `derived_invalid_export`, `state_invalid_export` | module exports derived or reassigned state | export an object, class instance or getter |
| `experimental_async` | `await` in markup or script without the flag | enable `compilerOptions.experimental.async`, or use a load function |
| `state_unsafe_mutation` | state written inside `$derived` or markup | move the write to an event handler |
| `effect_update_depth_exceeded` | effect reads and writes the same state | use `$derived` |

Deprecation warnings since 5.62 (`action_deprecated`, `legacy_mode_deprecated`, `const_tag_deprecated` and others) do not fail builds; see `references/versions/svelte-5.md`.

### SvelteKit 3 build errors after an upgrade

| Code | Fix |
|---|---|
| `config_file_unsupported` | delete `svelte.config.js`; pass options to `sveltekit()` |
| `config_option_removed_check_origin` | use `csrf.trustedOrigins` |

---

## 2. SSR Issues

### window/document Access

These globals do not exist in Node.js:

```svelte
<script>
  import { browser } from '$app/env'; // Kit 2: $app/environment

  // Safe: $effect runs only in browser
  $effect(() => {
    window.addEventListener('resize', handler);
    return () => window.removeEventListener('resize', handler);
  });

  // Safe: explicit guard
  if (browser) {
    localStorage.setItem('key', 'value');
  }
</script>
```

### Browser-Only Libraries

Dynamic import inside `onMount`:

```svelte
<script>
  import { onMount } from 'svelte';

  onMount(async () => {
    const { default: Chart } = await import('chart.js/auto');
    // initialize chart
  });
</script>
```

`onMount` never runs during SSR.

### Hydration Mismatches

Logged as `hydration_mismatch`. Common causes:
- `Date.now()` / `Math.random()` during render
- Browser extension DOM modifications
- Different locale formatting on server vs client

Fix: move non-deterministic values into `$effect` or `onMount`.

---

## 3. Runes Migration Pitfalls

### $: Removed in Runes Mode

```svelte
<!-- Svelte 4 -->
<script>
  let count = 0;
  $: doubled = count * 2;
  $: { console.log(count); }
</script>

<!-- Svelte 5 (runes) -->
<script>
  let count = $state(0);
  let doubled = $derived(count * 2);
  $effect(() => { console.log(count); });
</script>
```

### Object Mutation Now Works

In Svelte 4, `obj.prop = x` was not reactive (required reassignment). In Svelte 5, `$state` objects have deep reactive proxies:

```svelte
<script>
  // Svelte 4: obj = { ...obj, prop: x }  (had to reassign)
  // Svelte 5: obj.prop = x               (tracked automatically)
  let user = $state({ name: 'Alice' });
  user.name = 'Bob';                      // reactive!
</script>
```

### Effect Cycles

Reading and writing the same `$state` in a `$effect` creates an infinite loop:

```svelte
<script>
  let count = $state(0);

  // BAD: infinite loop
  $effect(() => { count = count + 1; });

  // GOOD: use $derived for computed values
  let doubled = $derived(count * 2);
</script>
```

### Store $ Shorthand

Auto-subscription `$myStore` still works but may not behave as expected inside rune expressions. Prefer `.svelte.ts` module-level `$state` for new shared state.

### Effect Timing

`$effect` fires after DOM update. For pre-DOM reads (measuring dimensions), use `$effect.pre`.

### Migration Table

| Svelte 4 | Svelte 5 |
|---|---|
| `let count = 0` | `let count = $state(0)` |
| `export let value` | `let { value } = $props()` |
| `$: doubled = count * 2` | `let doubled = $derived(count * 2)` |
| `$: { doEffect(count); }` | `$effect(() => { doEffect(count); })` |
| `<svelte:component this={C} />` | `<C />` (dynamic component) |
| `<slot />` | `{@render children()}` (snippets) |
| Stores as primary state | `.svelte.ts` module-level `$state` preferred |

---

## 4. SvelteKit Common Issues

| Issue | Cause | Fix |
|---|---|---|
| 404 on direct URL access (static) | No HTML file for client route | `adapter({ fallback: '200.html' })` |
| CSRF error on form POST | Origin mismatch, often behind a proxy | `paths.origin` or `ORIGIN`; `csrf.trustedOrigins` for other callers |
| Stale `PageData` types | Generated types out of date | Restart dev server or `npx svelte-kit sync` |
| Load not re-running | Params/URL unchanged | Use `depends()` + `invalidate()`, or `invalidateAll()` |
| "Cannot import server-only module" | client code imports a `server` module | move the import into a load function, action or endpoint |
| `fetch` relative URL in server load | Server has no origin context | Use absolute URL or SvelteKit's `fetch` argument |

### Error Pages

```svelte
<!-- src/routes/+error.svelte -->
<script>
  import { page } from '$app/state'; // $app/stores is removed in Kit 3
</script>

<h1>{page.status}</h1>
<p>{page.error?.message}</p>
```

### Debug Techniques

1. **Compiler warnings:** (`npx svelte-check` in CI) Check terminal output during dev for Svelte warnings
2. **Type generation:** Run `npx svelte-kit sync` to refresh `./$types`
3. **SSR output:** View page source to verify server-rendered HTML
4. **Network tab:** Check that load data arrives as JSON payload, not full page reload
5. **`$inspect`:** Add `$inspect(variable)` for reactive debugging (dev only)
