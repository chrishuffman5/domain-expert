---
name: nuxt
description: "Covers Nuxt 4 (plus end-of-life 3 and the 5 alpha): the Nitro server engine, auto-imports, file-based routing, data fetching (useFetch, useAsyncData, $fetch), hybrid rendering (SSR/SSG/ISR/SPA), modules ecosystem, server routes with H3, runtime config, TypeScript, Nuxt DevTools, and migration strategies. Use for \"Nuxt\", \"nuxt\", \"Nitro\", \"useFetch\", \"useAsyncData\", \"Nuxt 3\", \"Nuxt 4\", \"Nuxt 5\", \"nuxt.config\", \"Nuxt modules\", \"server routes Nuxt\" questions."
license: MIT
---

# Nuxt

As of 2026-12-25:

- **Nuxt 4.7.1** is current. Node `^22.22.3 || ^24.15.0 || >=26.0.0`. Ships Vite 8, Vue 3.5, vue-router 5, Nitro 2.
- **Nuxt 3 reached end of life on 2026-07-31** (extended from 2026-01-31). No more bug or security fixes; upgrade.
- **Nuxt 5 is alpha** (5.0.0-alpha.1, npm tag `alpha`). Do not recommend it for production.
- **Nitro 2** (`nitropack`) is the default. **Nitro 3** (`nitro`) is a release candidate, opt-in from Nuxt 4.7 and highly experimental.

This skill covers Nuxt 4.x, migration from 3.x, and Nuxt 5 preparation, including:

- Nitro server engine: H3 event handlers, server routes, server middleware, deployment presets (15+ targets), `routeRules` for hybrid rendering
- Auto-imports: components, composables, utils, Vue core, Nuxt core -- scan directories, extend/disable
- File-based routing: dynamic params, catch-all, optional, route groups, nested layouts, route middleware
- Data fetching: `useFetch`, `useAsyncData`, `$fetch`, SSR deduplication, `pick`/`transform`, lazy mode, `enabled`, custom factories, parallel fetches
- Hybrid rendering: SSR, SSG (`nuxt generate`), ISR, SPA mode, per-route `routeRules`
- Modules ecosystem: `@nuxt/image`, `@nuxt/content`, `@nuxt/ui`, `@pinia/nuxt`, `@nuxtjs/i18n`, `defineNuxtModule`
- Runtime config: server-only vs public, environment variables, type safety
- TypeScript: strict mode, auto-generated types, separate tsconfig projects
- Nuxt DevTools: pages, components, imports, payload, runtime config, performance panels
- SSR: streaming, hydration, `<ClientOnly>`, `useState` for SSR-safe state
- Deployment: Node.js, Docker, Vercel, Netlify, Cloudflare, AWS Lambda, Deno, Bun

When a question is version-specific, read the matching file under `references/versions/`. When the version is unknown, give general guidance and note where behavior differs.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Data Fetching** -- Load `references/patterns/data-fetching.md`
   - **Server Routes / API** -- Load `references/patterns/server-routes.md`
   - **Architecture / Design** -- Load `references/architecture.md`
   - **Deployment / Performance** -- Load `references/best-practices.md`
   - **Configuration** -- Reference `assets/nuxt.config.ts`

2. **Identify version** -- Check the installed `nuxt` version: many features are minor-gated (see `references/versions/4.md`). On 3.x, say it is end of life. If unclear, ask.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Nuxt-specific reasoning. Consider SSR implications, auto-import behavior, Nitro server context, and hybrid rendering modes.

5. **Recommend** -- Provide actionable guidance with code examples. Prefer idiomatic Nuxt patterns (`useFetch` over raw `$fetch` in setup, `useState` over module-level `ref` for shared SSR state).

6. **Verify** -- Suggest validation steps (Nuxt DevTools payload panel, `nuxt prepare`, `nuxt typecheck`, build logs).

## Core Expertise

### Nitro Server Engine

Nitro compiles server code into a single deployable output with zero external runtime dependencies (`.output/`), portable across 15+ hosting targets. Every handler is an H3 event handler.

```ts
// server/api/hello.get.ts
export default defineEventHandler((event) => {
  const query = getQuery(event)
  return { message: `Hello ${query.name}` }
})
```

These auto-imported helpers are h3 v1 (Nitro 2). From Nuxt 4.6, code that must also run on Nuxt 5 can import explicitly from `nuxt/server` (see `references/patterns/server-routes.md`).

Server routes are auto-registered from `server/api/` and `server/routes/`. HTTP method is inferred from filename suffix (`.get.ts`, `.post.ts`, `.delete.ts`).

### Hybrid Rendering with routeRules

Mix SSR, SSG, ISR, and SPA per route:

```ts
routeRules: {
  '/':             { prerender: true },      // SSG at build time
  '/blog/**':      { swr: 60 },              // stale-while-revalidate (isr: CDN cache on Vercel/Netlify)
  '/dashboard/**': { ssr: true },            // always SSR
  '/account/**':   { ssr: false },           // SPA (client-only)
  '/api/**':       { cors: true, headers: { 'cache-control': 's-maxage=60' } },
}
```

### Auto-Imports

Nuxt scans specific directories and makes exports globally available:

| Source | What is imported |
|---|---|
| `components/` | Vue SFCs as components |
| `app/composables/`, `app/utils/` | Exports of top-level files (and `*/index`) |
| `shared/utils/`, `shared/types/` | Available in app and server |
| Nuxt core | `useFetch`, `useState`, `useRoute`, `navigateTo`, etc. |
| Vue core | `ref`, `reactive`, `computed`, `watch`, `onMounted`, etc. |

Component naming: `components/base/Button.vue` becomes `<BaseButton>` (path flattened to PascalCase).

### Data Fetching

Three options with different SSR behaviors:

| | `useFetch` | `useAsyncData` | `$fetch` |
|---|---|---|---|
| SSR dedup | Yes | Yes | No |
| Key | Auto per call site, or `key` | Auto per call site, or explicit | N/A |
| Best for | Simple URL fetches | Custom async logic | Mutations, event handlers |

```ts
// useFetch -- simple, SSR-safe. Refs in URL/query/body are watched automatically
const { data, status, error, refresh } = await useFetch('/api/users', {
  query: { page: currentPage },           // pass the ref, not .value
  transform: (res) => res.users,
})
// data and error default to undefined; data is a shallowRef

// useAsyncData -- custom logic; a getter key refetches when it changes
const { data: user } = await useAsyncData(
  () => `user-${userId.value}`,
  (_nuxtApp, { signal }) => $fetch(`/api/users/${userId.value}`, { signal })
)

// $fetch -- event handlers and mutations only
async function submitForm() {
  await $fetch('/api/contact', { method: 'POST', body: formData.value })
}
```

### File-Based Routing

```
app/pages/
  index.vue              -> /
  about.vue              -> /about
  blog/[slug].vue        -> /blog/:slug
  blog/[...path].vue     -> /blog/* (catch-all)
  [[...opt]].vue         -> optional catch-all
```

Route middleware:
```ts
// app/middleware/auth.ts
export default defineNuxtRouteMiddleware((to) => {
  const user = useState('user')
  if (!user.value) return navigateTo('/login')
})
```

### Runtime Config

```ts
// nuxt.config.ts
runtimeConfig: {
  databaseUrl: '',          // server-only; set NUXT_DATABASE_URL at runtime
  jwtSecret: '',            // NUXT_JWT_SECRET
  public: {                 // exposed to client
    apiBase: '/api',        // NUXT_PUBLIC_API_BASE
  }
}

// Usage in composable
const config = useRuntimeConfig()
config.databaseUrl        // server-only (undefined on client)
config.public.apiBase     // available everywhere
```

### Nuxt DevTools

Enable with `devtools: { enabled: true }`. It shows pages, components, imports, payload and runtime config, and has a component inspector.

## Common Pitfalls

**1. Double-fetch in SSR**
Using bare `$fetch` at the top of `<script setup>` fetches on server AND client. Always use `useFetch`/`useAsyncData` in `<script setup>` for SSR-safe data.

**2. Using `ref` instead of `useState` for SSR state**
`ref` initializes independently on server and client. `useState` transfers state via SSR payload, preventing hydration mismatches.

**3. Key collisions**
Calls with the same key share `data`, `error` and `status`. Use unique keys, and keep `handler`, `deep`, `transform`, `pick`, `getCachedData` and `default` identical for a shared key.

**4. `server: false` data is not there in setup**
The request runs only after hydration, even if you `await` it. Render from `status`; add `lazy: true`.

**5. Body in GET requests**
`readBody` is for POST/PUT/PATCH. Use `getQuery` for GET parameters.

**6. Hydration mismatches**
`Date.now()`, `localStorage`, `window` in `<script setup>` cause mismatches. Wrap in `onMounted` or `if (import.meta.client)`.

**7. Missing auto-imports**
Files must be in scanned directories (`components/`, `composables/`, `utils/`). Only top-level files of `composables/` and `utils/` are scanned. Run `nuxt prepare` to regenerate types.

**8. Static definePageMeta**
`definePageMeta` is hoisted and statically analyzed at build time. Avoid dynamic values (computed refs, conditionals). Use `useRoute()` at runtime.

**9. Non-reactive fetch options**
`query: { page: page.value }` is a snapshot and never refetches. Pass the ref or a getter URL.

**10. Forcing the wrong preset**
Nitro auto-detects major hosts. Force one only when needed (`NITRO_PRESET` or `nitro.preset`).

**11. `process.env` in `runtimeConfig`**
It is read at build time and baked into the output. Use empty defaults and `NUXT_*` at runtime.

## Official Vendor Sources
Cite and fetch only these domains for Nuxt; anything else needs owner vetting.
- Vendor: Nuxt (NuxtLabs / Nuxt core team); runtime: Node.js
- Domains: `nuxt.com`, `github.com/nuxt`, `nodejs.org`
- Also: `nitro.build`
- Key pages: https://nuxt.com/docs/getting-started/upgrade, https://nuxt.com/docs/community/roadmap, https://nuxt.com/docs/guide/going-further/experimental-features, https://nuxt.com/docs/guide/going-further/runtime-config, https://nuxt.com/docs/guide/recipes/sessions-and-authentication, https://nuxt.com/docs/api/nuxt-config

## Post-Quantum Cryptography (PQC)

As of 2026-12, Nitro's deployment preset decides PQC: Node presets inherit Node's bundled OpenSSL (hybrid `X25519MLKEM768` by default on 22.20+/24.9+), while Vercel, Netlify, Cloudflare and AWS Lambda presets inherit the provider's edge or endpoint TLS.

- Always check both the inbound edge and `$fetch`/`useFetch` calls from server routes to backends; on serverless presets the outbound TLS follows that runtime's Node version.
- For cloud load balancers or CDNs in front of `.output/`, check PQ policy in the `cloud-platforms:aws`, `cloud-platforms:azure` or `cloud-platforms:gcp` skill.
- Never put secrets in `runtimeConfig.public` or encrypt them in the browser; keep them in private `runtimeConfig` read by server routes.

Last verified 2026-12-05. Sources: https://nuxt.com/docs/guide/going-further/runtime-config; https://nodejs.org/en/blog/release/v22.20.0; https://nodejs.org/en/blog/release/v24.9.0. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Status (2026-12-25) | Reference | What's version-specific |
|---|---|---|---|
| 5 | Alpha, not for production | `references/versions/5.md` | Nitro 3, `nuxt/server`, changed defaults |
| 4 | Current (4.7.1) | `references/versions/4.md` | `app/`, data layer changes, features 4.1-4.7, experimental flags |
| 3 | End of life 2026-07-31 | `references/versions/3.md` | Migration to 4 |

## Reference Files

- `references/architecture.md` -- Nitro, auto-imports, routing, data fetching, modules, DevTools. Read for "how does X work" questions.
- `references/best-practices.md` -- Data fetching patterns, server routes, deployment strategies, module development. Read for design and quality questions.
- `references/diagnostics.md` -- Build errors, hydration mismatches, data fetching gotchas. Read when troubleshooting.
- `references/encryption.md` -- Client-side secret/token storage, env-var exposure, dev/SSR TLS, post-quantum status, actions and sources. Read for encryption, secrets or PQC questions.

## Configuration References

- `assets/nuxt.config.ts` -- Annotated Nuxt 4 configuration

## Pattern Guides

- `references/patterns/data-fetching.md` -- useFetch vs useAsyncData vs $fetch decision tree, SSR patterns
- `references/patterns/server-routes.md` -- Nitro API routes with validation, auth, typed responses
