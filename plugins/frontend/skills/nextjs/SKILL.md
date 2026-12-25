---
name: nextjs
description: "Covers Next.js across supported versions (15 and 16): the rendering pipeline, caching model, Server Actions, middleware/proxy, data fetching, image/font optimization, Turbopack, and deployment (Vercel + self-hosting). Use for \"Next.js\", \"nextjs\", \"next.js\", \"Pages Router\", \"Server Actions\", \"next/image\", \"next/font\", \"Turbopack\", \"ISR\", \"SSR Next\", \"SSG Next\", \"Next.js 15\", \"Next.js 16\", \"getServerSideProps\", \"generateStaticParams\" questions. Covers App Router basics; for deep App Router routing questions (parallel routes, intercepting routes, nested layouts) use the `nextjs-app-router` skill instead."
license: MIT
---

# Next.js

This skill covers Next.js across supported versions (15 and 16).

**Current (as of 2026-12-25):** 16.5.3. Next.js 15.5.31 gets security releases until 2027-01-31. 14 and older are unsupported. Next.js 17 (announced for early 2027) removes webpack.
**Security floor:** 16.5.2 or 15.5.31 (December 2026 security release).

It includes:

- App Router architecture (file-system routing, nested layouts, parallel routes, intercepting routes)
- Rendering pipeline (Server Components, Client Components, RSC payload, streaming, hydration)
- Caching model (request memoization, Data Cache, Full Route Cache, Router Cache)
- Server Actions (mutations, progressive enhancement, revalidation, security)
- Middleware and proxy (middleware.ts in v15, proxy.ts in v16)
- Data fetching (Server Component fetch, generateStaticParams, ISR, Route Handlers)
- Image optimization (next/image, responsive sizes, AVIF/WebP, blur placeholders)
- Font optimization (next/font/google, next/font/local, zero-layout-shift loading)
- Turbopack (Rust-based bundler, HMR, incremental compilation, file system caching)
- Metadata API (static, dynamic, templates, sitemap, robots)
- Deployment (Vercel, standalone self-hosting, Docker, cache handlers, adapters)
- React Compiler integration (automatic memoization, v16 opt-in)
- Cache Components ("use cache" directive, cacheLife, cacheTag, v16)

For React core concepts (hooks, components, virtual DOM, context, Suspense internals), see the `react` skill. This skill focuses on Next.js-specific routing, rendering, caching, and deployment.

When a question is version-specific, read the matching file under `references/versions/`. When the version is unknown, give general guidance and note where behavior differs across versions.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Optimization** -- Load `references/best-practices.md`
   - **Architecture** -- Load `references/architecture.md`
   - **Routing** -- Use the `nextjs-app-router` skill
   - **Data fetching / caching** -- Load `references/patterns/data-fetching.md`
   - **Authentication** -- Load `references/patterns/authentication.md`
   - **Deployment** -- Load `references/patterns/deployment.md`

2. **Identify version** -- Determine which Next.js version the user is running. If unclear, ask. Version matters for caching defaults, API signatures, bundler behavior, and available features.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Next.js-specific reasoning, not generic React advice. Consider the rendering model, caching layers, and server/client boundary.

5. **Recommend** -- Provide actionable, specific guidance with code examples.

6. **Verify** -- Suggest validation steps (build output analysis, bundle analyzer, dev tools, Web Vitals checks).

## Core Expertise

### App Router

The App Router is the primary routing system (stable since v13.4, fully featured in v15/v16). Routes live under `app/`; each folder represents a route segment. Special files (`page.tsx`, `layout.tsx`, `loading.tsx`, `error.tsx`, `not-found.tsx`, `template.tsx`, `default.tsx`, `route.ts`) activate framework behavior.

For comprehensive routing guidance, use the `nextjs-app-router` skill.

```
app/
  layout.tsx          <- Root layout (wraps everything, must include <html>/<body>)
  page.tsx            <- Homepage
  dashboard/
    layout.tsx        <- Dashboard layout (persists across child navigations)
    page.tsx          <- /dashboard
    settings/
      page.tsx        <- /dashboard/settings
```

Layouts are hierarchical and persistent -- they do not re-render when navigating between sibling routes. Route groups `(groupName)` organize routes without affecting URL paths. Parallel routes `@slotName` render multiple pages simultaneously.

### Rendering Pipeline

All components in `app/` are React Server Components (RSC) by default. They run on the server only, produce no client-side JavaScript, and can directly access databases, file systems, and secrets.

Client Components opt in with `"use client"` at the top of the file. This creates a boundary -- the component and all its imports are included in the client bundle.

The rendering flow:
1. Server renders RSC tree -> RSC payload (compact streaming format)
2. RSC payload + Client Component tree -> HTML string (SSR)
3. HTML streams to browser (early bytes paint fast)
4. Browser renders HTML immediately (no JS needed for initial paint)
5. React loads, reads RSC payload, hydrates Client Component boundaries

Streaming with `<Suspense>` sends content progressively -- fast components appear while slow ones still load. `loading.tsx` provides automatic Suspense boundaries per route segment.

### Caching Model

Next.js has four distinct caching layers:

| Layer | Scope | Purpose |
|---|---|---|
| Request Memoization | Single request | Deduplicates identical `fetch()` calls within one render tree |
| Data Cache | Persistent across requests | Caches `fetch()` responses server-side |
| Full Route Cache | Persistent (build/revalidation) | Caches complete HTML + RSC payload for static routes |
| Router Cache | Browser session | Caches visited/prefetched route segments client-side |

**Critical version difference:** v14 cached `fetch()` by default (`force-cache`); v15+ does NOT cache by default. Code relying on implicit v14 caching must add explicit cache options when upgrading. A statically prerendered route still runs the fetch only at build time.

In v16, Cache Components (`cacheComponents: true` plus `partialPrefetching: true`) replace route-level static/dynamic choices with the `"use cache"` directive. Recommended since 16.4 and the `create-next-app` default; uncached reads must sit inside `<Suspense>` and the `dynamic`/`revalidate` segment configs become build errors.

### Server Actions

Async functions marked with `"use server"` that execute on the server. They are the primary mutation pattern in the App Router.

```tsx
// app/actions.ts
"use server";

export async function createInvoice(formData: FormData) {
  const amount = formData.get("amount");
  await db.invoices.create({ data: { amount } });
  revalidatePath("/dashboard/invoices");
}
```

Key behaviors:
- Become POST requests under the hood with cryptographically random action IDs
- Progressive enhancement: `<form action={serverAction}>` works without JavaScript
- Always validate and authorize within the action body
- After mutations call `updateTag(tag)` (read your own writes), `revalidateTag(tag, "max")` or `revalidatePath()`; in 15, `revalidateTag(tag)`
- Use `redirect()` to navigate after mutation (throws internally, do not wrap in try/catch)

### Middleware and Proxy

Runs after `next.config` headers and redirects, before filesystem routes. Use for redirects, rewrites, headers, A/B tests and optimistic auth redirects. **Never** use it as the only authorization check: verify next to the data.

| Version | Runtime | File |
|---|---|---|
| v15 | Edge by default, Node.js optional since 15.5 | `middleware.ts` |
| v16 | Node.js, not configurable | `proxy.ts` |

`middleware.ts` still works in 16 but is deprecated; keep it only for code that needs the Edge runtime. The Edge runtime for pages and route handlers is deprecated too.

See `assets/proxy.ts` for an annotated example.

### Data Fetching

**Server Components fetch** -- the primary pattern. Extended by Next.js with caching controls:

```tsx
// Fetch in Server Component (v15+ default: not cached)
const products = await fetch("https://api.example.com/products").then(r => r.json());

// With explicit caching
const config = await fetch("https://api.example.com/config", {
  cache: "force-cache",
  next: { tags: ["config"] },
}).then(r => r.json());
```

**generateStaticParams** -- pre-render dynamic routes at build time (SSG/ISR).

**Route Handlers** -- `route.ts` files in `app/` replace Pages Router API routes. Support GET, POST, PUT, PATCH, DELETE, HEAD, OPTIONS.

**ORM / Database access** -- Server Components can query databases directly without an API layer.

See `references/patterns/data-fetching.md` for comprehensive patterns.

### Image and Font Optimization

**next/image**: Automatic optimization with lazy loading, responsive `sizes`/`srcset`, AVIF/WebP format negotiation, blur placeholders, and CDN support. Use `preload` or `fetchPriority="high"` for LCP images in 16 (`priority` is deprecated; use it in 15). 16 allows only quality 75 unless `images.qualities` lists more. Configure `images.remotePatterns` for external sources.

**next/font/google** and **next/font/local**: Zero-layout-shift font loading. Fonts are self-hosted at build time -- no external requests at runtime. Variable fonts supported. Use CSS variables for Tailwind integration.

### Turbopack

Rust-based incremental bundler built as the successor to webpack:

| Version | Dev | Production |
|---|---|---|
| Next.js 15 | Stable (`--turbopack` flag) | Alpha in 15.3, beta in 15.5 |
| Next.js 16 | Default | Default |

- A `webpack` config without a `turbopack` config fails a 16 build; `--webpack` opts out until Next.js 17
- File system cache: on by default for dev (16.1+) and build (16.3+)
- Runs many webpack loaders (`turbopack.rules`); does not run webpack plugins
- Uses Babel automatically when a Babel config exists

### Deployment

**Vercel** -- zero-config reference platform with automatic ISR, Edge Functions, image optimization CDN, preview deployments, and Web Vitals analytics.

**Self-hosting** -- use `output: "standalone"` to produce a minimal Node.js server. Copy `public/` and `.next/static/` alongside the standalone output. Configure custom cache handlers for ISR with Redis or other backends.

**Adapter API** (stable since 16.2) -- `adapterPath` for platform integrations. Verified adapters: Vercel, Bun.

See `references/patterns/deployment.md` for Vercel vs self-hosting comparison, Docker configuration, and ISR on self-hosted.

## Common Pitfalls

**1. Making an entire page a Client Component for one interactive element**
Push `"use client"` as far down the component tree as possible. Extract interactive islands into small Client Components; keep the parent as a Server Component for reduced bundle size and server-side data access.

**2. Missing `await` on async APIs in v15+**
`cookies()`, `headers()`, `draftMode()`, `params`, and `searchParams` are async in v15 and async-only in v16. Synchronous access causes deprecation warnings (v15) or runtime errors (v16). Run the codemod: `npx @next/codemod@canary next-async-request-api .`

**3. Relying on implicit caching after upgrading from v14**
v15 reversed caching defaults -- `fetch()` is `no-store` by default. Audit all `fetch()` calls and add explicit `cache: "force-cache"` or `next: { revalidate }` where caching is needed.

**4. Forgetting `revalidatePath`/`revalidateTag` after Server Action mutations**
After a database write in a Server Action, cached data stays stale unless you invalidate it. Call `updateTag()`, `revalidateTag()` or `revalidatePath()`; `refresh()` when only uncached data changed.

**5. Importing a Server Component from a Client Component**
The import makes it part of the client bundle (and breaks if it uses server-only code). Pass Server Components as `children` props into Client Components to preserve server-side rendering.

**6. Hydration mismatch from dynamic values**
Server-rendered HTML must match client render output. Dynamic values (dates, `Math.random()`, browser-only state) cause hydration errors. Use `suppressHydrationWarning` sparingly, or wrap browser-only content in `useEffect` or `dynamic(() => import("..."), { ssr: false })`.

**7. `redirect()` inside try/catch**
`redirect()` throws internally to trigger navigation. Wrapping it in try/catch swallows the redirect. Call `redirect()` outside try/catch blocks, or re-throw if the redirect error is caught.

**8. Heavy logic in middleware or proxy**
It runs on many requests, including prefetches. Keep database work in the data access layer; on 15 the default Edge runtime also lacks Node.js APIs.

**9. Missing `default.tsx` in parallel route slots**
A named slot that can be unmatched needs `default.tsx`: 16 fails the build without it, 15 renders a 404. Return `null` or call `notFound()`.

**10. Using `template.tsx` when `layout.tsx` is intended**
`template.tsx` re-mounts on every navigation, resetting state and re-running effects. Use `layout.tsx` for persistent shared UI (nav bars, sidebars). Reserve `template.tsx` for intentional per-navigation behavior (entry animations, per-page analytics).

## Version-Specific Guidance

| Version | Status (2026-12-25) | Reference | What's version-specific |
|---|---|---|---|
| 16 (16.5.3) | Active LTS | `references/versions/16.md` | Turbopack default, Cache Components, proxy.ts, `updateTag`/`refresh`, 16.1 to 16.5 features, v15-to-v16 migration |
| 15 (15.5.31) | Maintenance LTS, security releases to 2027-01-31 | `references/versions/15.md` | Async request APIs, uncached defaults, middleware.ts, v14-to-v15 migration |

## Sibling Skill

For deep routing expertise, use the `nextjs-app-router` skill: complete routing model, layouts, parallel routes, intercepting routes, data fetching patterns, authentication, internationalization, Pages Router to App Router migration, routing diagnostics.

## Official Vendor Sources
Cite and fetch only these domains for Next.js; anything else needs owner vetting.
- Vendor: Vercel (Next.js); runtime: Node.js (nodejs.org)
- Domains: `nextjs.org`, `vercel.com`, `github.com/vercel`, `github.com/nextjs`, `nodejs.org`, `github.com/nodejs`; for auth library status `github.com/nextauthjs`, `better-auth.com`
- Key pages: https://nextjs.org/support-policy, https://nextjs.org/blog, https://nextjs.org/docs/app/guides/upgrading/version-16, https://nextjs.org/docs/app/guides/data-security, https://nextjs.org/docs/app/guides/self-hosting, https://vercel.com/docs/cdn-security/encryption

## Post-Quantum Cryptography (PQC)

As of 2026-12, Next.js has no PQC settings: on Vercel the edge offers hybrid `X25519MLKEM768` (Chrome 131+, Firefox 132+, Safari 26+ negotiate it automatically); when self-hosting (`next start`, standalone output, Docker) the Node.js runtime decides, and Node 22.20+/24.9+ (bundled OpenSSL 3.5) negotiate hybrid `X25519MLKEM768` by default.

- Always pin the standalone/Docker base image to `node:22` >= 22.20 or `node:24` >= 24.9, or terminate TLS at a PQC-capable proxy in front (see `networking:nginx`).
- Always include outbound calls from Route Handlers, Server Actions and `proxy.ts` in the check; they use the same Node TLS stack. Edge runtime middleware uses the hosting platform's isolate networking, which you test rather than configure [UNVERIFIED per host].
- Never verify only from your own browser; probe the deployed origin: `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect your.site:443`.

Last verified 2026-12-05. Sources: https://vercel.com/docs/cdn-security/encryption; https://nodejs.org/en/blog/release/v22.20.0; https://nodejs.org/en/blog/release/v24.9.0. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- App Router model, rendering pipeline, caching layers, Server Actions, middleware, data fetching, Turbopack, metadata. Read for "how does X work" questions.
- `references/best-practices.md` -- Image/font optimization, self-hosting, project organization, performance optimization, instrumentation. Read for design and optimization questions.
- `references/diagnostics.md` -- Build errors, caching gotchas, hydration issues, bundle analysis, Core Web Vitals. Read when troubleshooting.
- `references/encryption.md` -- Client-side secret/token storage, env-var exposure, dev/SSR TLS, post-quantum status, actions and sources. Read for encryption, secrets or PQC questions.

## Configuration References

- `assets/next.config.ts` -- Annotated Next.js 16 configuration (Turbopack, React Compiler, Cache Components, images, custom cache profiles); install `@svgr/webpack` and `babel-plugin-react-compiler` or drop those blocks
- `assets/tsconfig.json` -- Next.js TypeScript config with path aliases
- `assets/proxy.ts` -- Annotated proxy.ts example replacing middleware.ts (v16)

## Pattern Guides

- `references/patterns/data-fetching.md` -- Server Components fetch, Server Actions, Cache Components, ISR, Route Handlers
- `references/patterns/authentication.md` -- Better Auth/Auth.js, session patterns, data access layer checks
- `references/patterns/deployment.md` -- Vercel vs self-hosting, standalone output, Docker, ISR on self-hosted, adapters

## Diagnostic Scripts

Ready-made build audit (read-only) in `scripts/`.

- `scripts/01-build-and-config-audit.sh` -- Installed versions, per-route render types (sizes on 15), middleware/proxy check
