# SvelteKit Deployment Patterns

> Adapter selection, environment variables, prerendering strategies. Last updated: 2026-12-25. SvelteKit 3; for Kit 2 put the same adapter call under `kit.adapter` in `svelte.config.js` and use the adapter majors in `../versions/sveltekit-2.md`.

---

## 1. Adapter Selection

| Adapter | Package | When to Use |
|---|---|---|
| `adapter-auto` | `@sveltejs/adapter-auto` | Default; auto-detects Vercel/Netlify/Cloudflare |
| `adapter-node` | `@sveltejs/adapter-node` | Node.js server, Docker, VPS, Railway |
| `adapter-static` | `@sveltejs/adapter-static` | Fully static site, all routes prerendered |
| `adapter-vercel` | `@sveltejs/adapter-vercel` | Vercel with Edge/Serverless fine control |
| `adapter-cloudflare` | `@sveltejs/adapter-cloudflare` | Cloudflare Workers (no Pages) |
| `adapter-netlify` | `@sveltejs/adapter-netlify` | Netlify Functions |
| `adapter-bun` | `@sveltejs/adapter-bun` | Bun 1.4+ server |

### Node.js / Docker

```ts
// vite.config.ts
import adapter from '@sveltejs/adapter-node';
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
  plugins: [sveltekit({ adapter: adapter({ out: 'build', precompress: true }) })]
});
```

```bash
# Production start (.env files are not loaded unless asked)
ORIGIN=https://example.com PORT=3000 node --env-file=.env build
```

### Docker

```dockerfile
FROM node:24-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build && npm prune --omit=dev

FROM node:24-alpine
WORKDIR /app
COPY --from=build /app/build build/
COPY --from=build /app/package.json .
COPY --from=build /app/node_modules node_modules/
ENV PORT=3000
EXPOSE 3000
USER node
CMD ["node", "build"]
```

Pass `ORIGIN` and secrets at run time, not in the image.

### Static Site

```ts
// vite.config.ts
import adapter from '@sveltejs/adapter-static';
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
  plugins: [sveltekit({ adapter: adapter({ pages: 'build', assets: 'build', fallback: '200.html', precompress: true }) })]
});
```

Set `export const prerender = true` in the root layout. Use `fallback` only for SPA mode; without it every page and endpoint must prerender (or set `strict: false`).

---

## 2. Environment Variables

Kit 3: declare in `src/env.ts` with `defineEnvVars`, import from `$app/env/private` or `$app/env/public`. Values are read at run time unless `static: true`. See `../architecture.md` section 10. `$env/*` is Kit 2 and deprecated in 3.

### ORIGIN

`adapter-node` derives the origin from the `Host` header (assuming `https`). Behind a proxy that changes it, set `paths.origin` at build time (wins), or `ORIGIN`, or `PROTOCOL_HEADER`/`HOST_HEADER` behind a trusted proxy. A wrong origin gives 403 "Cross-site POST form submissions are forbidden".

---

## 3. Prerendering Strategies

### Per-Route Prerendering

```js
// src/routes/about/+page.js
export const prerender = true;    // prerender at build time
```

```js
// src/routes/dashboard/+page.js
export const prerender = false;   // always server-rendered
```

### Dynamic Route Prerendering

```js
// src/routes/blog/[slug]/+page.js
export const prerender = true;

// Provide entries for dynamic params
export function entries() {
  return [
    { slug: 'first-post' },
    { slug: 'second-post' },
    { slug: 'third-post' }
  ];
}
```

### Crawler-Based Discovery

```ts
// inside sveltekit({ ... }) in vite.config.ts
prerender: {
  crawl: true,                       // follow links to discover pages
  entries: ['*', '/sitemap.xml'],    // '*' = all non-dynamic routes
  handleHttpError: 'fail'            // 'warn' or 'ignore' hides broken links
}
```

### Layout-Level Prerendering

```js
// src/routes/(marketing)/+layout.js
export const prerender = true;   // all pages in (marketing) group are prerendered
```

---

## 4. Rendering Mode Reference

| Config | Effect |
|---|---|
| `export const ssr = true` | Server-render then hydrate (default) |
| `export const ssr = false` | Client-only rendering (SPA) |
| `export const csr = false` | No client JS (static HTML only) |
| `export const prerender = true` | Build-time rendering (SSG) |
| `ssr: false` + `csr: true` | Pure SPA |
| `ssr: true` + `csr: false` | Server-only, no hydration |

### Mixed Rendering

```js
// Marketing pages: prerendered
// src/routes/(marketing)/+layout.js
export const prerender = true;

// App pages: SSR with hydration
// src/routes/(app)/+layout.js
export const ssr = true;
export const prerender = false;

// Admin: client-only SPA
// src/routes/admin/+layout.js
export const ssr = false;
```

---

## 5. Platform-Specific Configuration

### Vercel

```ts
// vite.config.ts
import adapter from '@sveltejs/adapter-vercel';
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
  plugins: [sveltekit({ adapter: adapter({ runtime: 'nodejs24.x' }) })]
});
```

Per route:
```js
// src/routes/fast/+page.server.js
export const config = { split: true };
```

The `edge` runtime is not supported by adapter 7 (Kit 3).

### Cloudflare (Workers)

```ts
// vite.config.ts
import adapter from '@sveltejs/adapter-cloudflare';
import { sveltekit } from '@sveltejs/kit/vite';
import { defineConfig } from 'vite';

export default defineConfig({
  plugins: [sveltekit({ adapter: adapter() })]
});
```

Adapter 10 reads `cloudflare.config.ts` (not `wrangler.jsonc`). Preview with `vite preview`, deploy with `npx cf deploy`. Bindings come from `cloudflare:workers`; `platform.env` is gone:

```js
import { env } from 'cloudflare:workers';

export async function load() {
  return { value: await env.MY_KV.get('key') };
}
```

---

## 6. Production Checklist

1. Set `ORIGIN` environment variable for CSRF protection
2. Choose appropriate adapter for your deployment target
3. Enable `precompress: true` for gzip/brotli static assets
4. Prerender all static pages (marketing, docs, blog)
5. Set `export const ssr = false` for client-only sections
6. Keep secrets private: `$app/env/private` (Kit 2: `$env/*/private`)
7. Test with `npm run preview` before deploying
8. Configure error pages (`+error.svelte`) for production
9. Set up `handleError` hook for error logging
