# Nuxt Diagnostics Reference

> Troubleshooting guide for build errors, hydration mismatches, and data fetching issues. Checked 2026-12-25. Nuxt 4.5+ prints codes such as `NUXT_E1001` with a fix; look them up under https://nuxt.com/docs.

---

## 1. Build Errors

| Error | Fix |
|---|---|
| `Cannot find module` | Run `nuxt prepare` to regenerate types |
| Unknown composable/component | Ensure file is in scanned directory; run `nuxt dev` |
| Circular dependency | Break cycle -- move shared logic to a third file |
| Vite plugin conflict | Check module order; use `nuxt.hook('vite:extendConfig')` |
| `TypeScript error in .vue file` | Run `nuxt typecheck` with `vue-tsc` and `typescript@~6.0` (vue-tsc does not run on plain TypeScript 7) |
| `appSecret is not set` when using `nuxt/server` sessions | Set `NUXT_APP_SECRET` (32+ characters) |
| `Nuxt Content requires better-sqlite3` | Install it, or configure the native SQLite connector |
| Module compatibility error | Check module supports your Nuxt version; update module |

### nuxt prepare

Run `nuxt prepare` after:
- Adding/removing files in scanned directories
- Changing `nuxt.config.ts` module list
- Updating Nuxt or module versions
- Changing TypeScript configuration

This regenerates the types in `.nuxt/` which power auto-import IntelliSense.

---

## 2. Hydration Mismatches

**Symptom:** `[Vue warn]: Hydration mismatch` -- server DOM differs from client render.

| Cause | Fix |
|---|---|
| `Date.now()` / `Math.random()` in render | Seed with `useState` server-side |
| `localStorage` / `window` in setup | Wrap in `onMounted` or `if (import.meta.client)` |
| Inconsistent server/client data | Ensure `useFetch` key is stable |
| Third-party components | Wrap in `<ClientOnly>` |
| Browser extensions modifying DOM | Not a bug; ignore or add `data-allow-mismatch` |

```vue
<ClientOnly>
  <BrowserOnlyComponent />
  <template #fallback>Loading...</template>
</ClientOnly>
```

### Debugging Steps

1. Open browser DevTools console -- Vue shows the mismatch diff
2. Check Nuxt DevTools Payload panel for SSR data consistency
3. Compare server-rendered HTML (view source) with client render
4. Wrap suspect components in `<ClientOnly>` to isolate

---

## 3. Data Fetching Gotchas

| Issue | Cause | Fix |
|---|---|---|
| Data never refetches | Option passed as `ref.value` | Pass the ref, or a getter URL |
| Key collision | Same key in two calls | Use unique keys |
| `data` undefined in setup | `server: false` fetches after hydration | Render from `status` |
| Body in GET | `readBody` on GET handler | Use `getQuery` for GET params |
| Double fetch | Bare `$fetch` in setup | Replace with `useFetch` |
| Type errors on data | Missing generic type | `useFetch<MyType>('/api/...')` |

### Common Patterns

```ts
// Pending state handling
const { data, status } = await useFetch('/api/items', { lazy: true })
// status: 'idle' | 'pending' | 'success' | 'error'

// Conditional fetch
const { data } = await useFetch('/api/user', {
  server: false,      // client-only
  lazy: true,         // non-blocking
  immediate: false,   // don't fetch on mount
})
// Manually trigger: await refresh()
```

---

## 4. Runtime Errors

| Error | Cause | Fix |
|---|---|---|
| `useState` key mismatch | Different keys on server/client | Ensure consistent key strings |
| Redirect ignored in middleware | `navigateTo` result not returned | `return navigateTo(...)` |
| Module `setup()` error | Module throws during initialization | Check module logs; update module |
| `createError` not caught | Missing error boundary | Add `error.vue` page |

### Error Handling

```vue
<!-- error.vue (app-level error page) -->
<script setup>
const error = useError()
const handleClear = () => clearError({ redirect: '/' })
</script>

<template>
  <div>
    <h1>{{ error.status }}</h1>
    <p>{{ error.message }}</p>
    <button @click="handleClear">Go Home</button>
  </div>
</template>
```

### showError vs createError

- `createError` -- throw in server routes for HTTP errors
- `showError` -- trigger error page from client-side code
- `clearError` -- dismiss error and optionally redirect
- Inside `<NuxtErrorBoundary>`, the slot prop is `clearBoundaryError` from 4.7 (`clearError` there is the old name)

---

## 5. Deployment Issues

| Issue | Fix |
|---|---|
| Missing env vars in production | Use `NUXT_*` prefix for runtime override |
| Wrong preset auto-detected | Set `NITRO_PRESET` (for example `node-server`) |
| Static assets 404 | Check `app.baseURL` in config |
| Edge runtime incompatible code | Avoid Node.js-only APIs (fs, path) in server routes |
| Large `.output` size | Enable `nitro: { minify: true, compressPublicAssets: true }` |
