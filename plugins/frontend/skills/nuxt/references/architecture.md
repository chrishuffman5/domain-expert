# Nuxt Architecture Reference

> Covers Nuxt 4.x (4.7.1) with Nitro 2. Checked 2026-12-25. Paths under `app/` are Nuxt 4 layout.

---

## 1. Nitro Server Engine

Nitro is the server engine bundled with Nuxt. It compiles server code into a single deployable output with zero external runtime dependencies (`.output/`), portable across 15+ hosting targets.

### H3 -- The HTTP Framework

Every handler is an H3 event handler:

```ts
// server/api/hello.get.ts
export default defineEventHandler((event) => {
  const query = getQuery(event)
  return { message: `Hello ${query.name}` }
})
```

Key H3 utilities: `getQuery`, `readBody`, `getHeaders`, `getCookie`, `setCookie`, `sendRedirect`, `createError`, `setResponseStatus`.

Nitro 2 uses h3 v1; Nitro 3 (opt-in, RC) uses h3 v2 with a different event shape.

### Server Routes

Files in `server/api/` and `server/routes/` are auto-registered. HTTP method is inferred from filename suffix:

```
server/
  api/
    users.get.ts          -> GET  /api/users
    users.post.ts         -> POST /api/users
    users/[id].get.ts     -> GET  /api/users/:id
    users/[id].delete.ts  -> DELETE /api/users/:id
  routes/
    sitemap.xml.ts        -> GET /sitemap.xml (no /api prefix)
  middleware/
    auth.ts               -> runs on every request
```

### Server Middleware

```ts
// server/middleware/auth.ts
export default defineEventHandler((event) => {
  const token = getHeader(event, 'Authorization')
  if (!token && event.path.startsWith('/api/protected')) {
    throw createError({ status: 401, statusText: 'Unauthorized' })
  }
})
```

Prefix with numbers for deterministic order: `01.log.ts`, `02.auth.ts`.

### Deployment Presets

| Preset (`NITRO_PRESET`) | Notes |
|---|---|
| `node-server` | Default Node.js server |
| `node-cluster` | Multi-process Node |
| `vercel` | Auto-detected on Vercel |
| `netlify` / `netlify-edge` | Netlify functions / edge |
| `cloudflare-module` | Cloudflare Workers |
| `cloudflare-pages` | Cloudflare Pages |
| `aws-lambda`, `azure-swa` | AWS Lambda, Azure Static Web Apps |
| `deno-server`, `bun` | Deno, Bun runtimes |
| `static` | Pre-rendered files |

Leave the preset unset where the host is auto-detected.

### routeRules -- Hybrid Rendering

Mix SSR, SSG, ISR, and SPA per route:

```ts
routeRules: {
  '/':             { prerender: true },
  '/blog/**':      { swr: 60 },
  '/dashboard/**': { ssr: true },
  '/account/**':   { ssr: false },
  '/api/**':       { cors: true, headers: { 'cache-control': 's-maxage=60' } },
  '/old-page':     { redirect: '/new-page' }
}
```

`swr` works on a Node server; `isr` adds CDN caching on platforms that support it (Vercel, Netlify). Route rules are not a security boundary. `appLayout` (4.3) and `appMiddleware` apply inside the Vue app.

---

## 2. Auto-Imports

Nuxt scans specific directories and makes exports globally available -- no `import` statements needed.

| Source | What is imported |
|---|---|
| `components/` | Vue SFCs as components |
| `app/composables/`, `app/utils/` | Exports of top-level files (and `*/index`) |
| Nuxt core | `useFetch`, `useState`, `useRoute`, `navigateTo`, etc. |
| Vue core | `ref`, `reactive`, `computed`, `watch`, `onMounted`, etc. |

**Component naming:** `components/base/Button.vue` becomes `<BaseButton>` (path flattened to PascalCase).

**Extend or disable:**
```ts
imports: {
  dirs: ['composables/**'],  // also scan nested files
  // autoImport: false       // disable globally
}
```

Run `nuxt prepare` to regenerate `.nuxt/types/` for IDE auto-completion.

---

## 3. File-Based Routing

```
pages/
  index.vue              -> /
  about.vue              -> /about
  blog/[slug].vue        -> /blog/:slug
  blog/[...path].vue     -> /blog/* (catch-all)
  users/[id]/index.vue   -> /users/:id
  [[...opt]].vue         -> optional catch-all
```

**Nested Layouts:**
```vue
<!-- app/pages/dashboard.vue -->
<script setup>
definePageMeta({ layout: 'admin' })
</script>
```
```vue
<!-- app/layouts/admin.vue -->
<template>
  <div class="admin-shell"><AdminSidebar /><slot /></div>
</template>
```

**Route Groups** (exposed as `route.meta.groups` from 4.3): Wrap directory in parentheses to group without affecting URL:
```
pages/(marketing)/index.vue   -> /
pages/(app)/dashboard.vue     -> /dashboard
```

**Route Middleware:**
```ts
// app/middleware/auth.ts
export default defineNuxtRouteMiddleware((to) => {
  const user = useState('user')
  if (!user.value) return navigateTo('/login')
})
```
Apply with `definePageMeta({ middleware: ['auth'] })`. Global middleware: suffix `.global.ts`.

---

## 4. Data Fetching

### The Three Options

| | `useFetch` | `useAsyncData` | `$fetch` |
|---|---|---|---|
| SSR dedup | Yes | Yes | No |
| Key | Auto per call site, or `key` | Auto per call site, or explicit | N/A |
| Best for | Simple URL fetches | Custom async logic | Mutations, event handlers |

### useFetch

```ts
const { data, status, error, refresh } = await useFetch('/api/users', {
  method: 'GET',
  query: { page: currentPage },   // a ref here is watched automatically
  lazy: false,
  server: true,
  pick: ['id', 'name'],
  transform: (res) => res.users,
})
```

### useAsyncData

```ts
const { data: user } = await useAsyncData(
  'user-profile',
  () => $fetch(`/api/users/${userId.value}`),
  { watch: [userId], transform: (u) => u }
)
```

Reactive key as function (re-fetches when `userId` changes):
```ts
useAsyncData(
  () => `user-${userId.value}`,
  () => $fetch(`/api/users/${userId.value}`)
)
```

### $fetch

Use in event handlers or mutations -- no SSR deduplication:
```ts
async function submitForm() {
  await $fetch('/api/contact', { method: 'POST', body: formData.value })
}
```

### Parallel Fetches

```ts
const [{ data: user }, { data: posts }] = await Promise.all([
  useFetch('/api/user'),
  useFetch('/api/posts')
])
```

---

## 5. Modules Ecosystem

### defineNuxtModule

```ts
export default defineNuxtModule<ModuleOptions>({
  meta: { name: 'my-module', configKey: 'myModule', compatibility: { nuxt: '>=3.0.0' } },
  defaults: { apiUrl: '/api' },
  async setup(options, nuxt) {
    const resolver = createResolver(import.meta.url)
    addComponent({ name: 'MyWidget', filePath: resolver.resolve('./runtime/components/MyWidget.vue') })
    addImports({ name: 'useMyThing', from: resolver.resolve('./runtime/composables/useMyThing') })
    addServerHandler({ route: '/api/endpoint', handler: resolver.resolve('./runtime/server/api/endpoint.ts') })
  }
})
```

### Notable Modules

| Module | Package | Purpose |
|---|---|---|
| Image | `@nuxt/image` | Responsive images, multi-provider optimization |
| Content | `@nuxt/content` | File-based CMS with MDC and querying |
| UI | `@nuxt/ui` | Component library (Tailwind CSS + Reka UI) |
| Auth | `nuxt-auth-utils` | Sessions and OAuth (used by the Nuxt auth recipe) |
| i18n | `@nuxtjs/i18n` | Internationalization with Vue I18n |
| Pinia | `@pinia/nuxt` | State management |
| Color Mode | `@nuxtjs/color-mode` | Dark/light mode, no flash |

---

## 6. Runtime Config

```ts
// nuxt.config.ts
runtimeConfig: {
  databaseUrl: '',                          // server-only; NUXT_DATABASE_URL
  jwtSecret: '',                            // NUXT_JWT_SECRET
  public: {
    apiBase: '/api',                        // NUXT_PUBLIC_API_BASE
    appTitle: 'My App'
  }
}
```

Server-only keys are never exposed to the client bundle. Public keys are available everywhere via `useRuntimeConfig().public`.

Environment variables prefixed with `NUXT_` override matching `runtimeConfig` keys at runtime (e.g., `NUXT_DATABASE_URL` overrides `runtimeConfig.databaseUrl`).

---

## 7. Nuxt DevTools

Enable: `devtools: { enabled: true }`. Use it to inspect pages and middleware, components, auto-imports, the SSR payload and runtime config. Panel names differ between DevTools major versions; DevTools 4 is current.

---

## 8. SSR and Hydration

### SSR-Safe State

Use `useState` instead of `ref` for state that must survive SSR-to-client transfer:

```ts
// composables/useCounter.ts
export const useCounter = () => useState('counter', () => 0)
// Same key = same reactive ref on server and client; included in SSR payload
```

### ClientOnly

```vue
<ClientOnly>
  <BrowserOnlyComponent />
  <template #fallback>Loading...</template>
</ClientOnly>
```

### Conditional Server/Client Code

```ts
if (import.meta.server) { /* server-only code */ }
if (import.meta.client) { /* client-only code */ }
```
