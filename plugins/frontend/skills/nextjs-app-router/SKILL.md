---
name: nextjs-app-router
description: "Covers the Next.js App Router in depth: the complete file-system routing model, nested layouts, parallel routes, intercepting routes, route groups, dynamic routes, data fetching, Server Actions, authentication patterns, internationalization, streaming, and Pages Router to App Router migration. Use for \"App Router\", \"app router\", \"app directory\", \"parallel routes\", \"intercepting routes\", \"route groups\", \"nested layouts\", \"loading.tsx\", \"error.tsx\", \"not-found.tsx\", \"template.tsx\", \"default.tsx\", \"route.ts\", \"page.tsx\", \"layout.tsx\", \"Pages Router migration\" questions. Do NOT use for general Next.js questions (caching model, Turbopack, image/font optimization, deployment) outside routing -- use the `nextjs` skill."
license: MIT
---

# Next.js App Router

This skill covers the Next.js App Router (stable since Next.js 13.4).

**Current (as of 2026-12-25):** Next.js 16.5.3 (examples use 16). 15.5.31 gets security releases until 2027-01-31.

It includes:

- File-system routing model (special files, composition order, colocation)
- Dynamic routes (single, catch-all, optional catch-all, generateStaticParams)
- Nested layouts (persistent, hierarchical, async data fetching)
- Route groups (logical organization without URL impact)
- Parallel routes (named slots, independent navigation, conditional rendering)
- Intercepting routes (modal patterns, soft vs hard navigation)
- Loading and error states (Suspense boundaries, Error Boundaries)
- Streaming (progressive HTML delivery, RSC payload)
- Data fetching (Server Components, Server Actions, Route Handlers)
- Authentication patterns (data access layer, page, action checks; optimistic proxy redirects)
- Internationalization (locale segments, proxy detection)
- Pages Router to App Router migration

For version-specific behavior (caching defaults, async APIs, Turbopack), see the `nextjs` skill's `references/versions/15.md` (Maintenance LTS) and `references/versions/16.md` (current). For React core concepts, see the `react` skill.

## How to Approach Tasks

1. **Classify** the request:
   - **Routing** -- Load `references/routing.md`
   - **Rendering / Streaming** -- Load `references/rendering.md`
   - **Migration** -- Load `references/migration.md`
   - **Data Fetching** -- See the `nextjs` skill's `references/patterns/data-fetching.md`
   - **Authentication** -- See the `nextjs` skill's `references/patterns/authentication.md`

2. **Identify version** -- Determine Next.js version for caching and API behavior differences.

3. **Load context** -- Read the relevant reference file.

4. **Analyze** -- Apply App Router-specific reasoning. Consider layout hierarchy, server/client boundaries, and streaming behavior.

5. **Recommend** -- Provide file structure examples and code patterns.

## Core Expertise

### File-System Routing Model

The App Router uses a file-system-based router rooted at `app/`. Each folder represents a route segment. Special filenames activate framework behavior.

| File | Purpose |
|---|---|
| `page.tsx` | Makes the route publicly accessible; unique UI for that segment |
| `layout.tsx` | Shared UI wrapping segment and children; persists across navigations |
| `loading.tsx` | Instant Suspense fallback while page loads |
| `error.tsx` | Error Boundary (must be Client Component) |
| `not-found.tsx` | Rendered when `notFound()` is called |
| `proxy.ts` (15: `middleware.ts`) | Runs before routing; project root or `src/`, not in `app/` |
| `template.tsx` | Like layout but re-mounts on every navigation |
| `default.tsx` | Fallback for parallel route slots with no active match |
| `route.ts` | API endpoint (Route Handler); no UI |

**Composition order (outermost to innermost):**
```
layout.tsx
  template.tsx (if present)
    error.tsx (Error Boundary)
      loading.tsx (Suspense)
        not-found.tsx
          page.tsx (or nested layout)
```

**Colocation**: Non-special files (components, utils, styles) inside `app/` are NOT exposed as routes. Only `page.tsx` and `route.ts` make a segment publicly routable. A `route.ts` and `page.tsx` cannot coexist at the same path.

### Dynamic Routes

Dynamic segments use bracket syntax in folder names:

**Single segment** -- `[slug]`:
```
app/blog/[slug]/page.tsx     -> /blog/hello-world
```

**Catch-all** -- `[...slug]`:
```
app/docs/[...slug]/page.tsx  -> /docs/a, /docs/a/b, /docs/a/b/c
                                (does NOT match /docs)
```

**Optional catch-all** -- `[[...slug]]`:
```
app/docs/[[...slug]]/page.tsx -> /docs, /docs/a, /docs/a/b
```

**generateStaticParams** for build-time pre-rendering:
```tsx
export async function generateStaticParams() {
  const posts = await fetchAllPosts();
  return posts.map((post) => ({ slug: post.slug }));
}

// Without cacheComponents, dynamicParams controls unlisted params.
// With cacheComponents it is a build error and generateStaticParams must return at least one entry.
export const dynamicParams = true;  // default: generate on-demand, cache
// export const dynamicParams = false; // 404 for unlisted params
```

### Route Groups

Parentheses syntax `(groupName)` creates logical groups without URL segments:

```
app/
  (marketing)/
    layout.tsx        <- marketing layout
    about/page.tsx    <- /about
    blog/page.tsx     <- /blog
  (app)/
    layout.tsx        <- authenticated app layout
    dashboard/page.tsx <- /dashboard
```

Use cases:
- Per-section layouts without URL impact
- Auth/unauth route splitting
- Multiple root layouts (each group with own `<html>` and `<body>`)
- Team-based code organization

### Nested Layouts

Layouts are hierarchical and persistent -- they do NOT unmount/remount on navigation within their subtree.

```
app/
  layout.tsx          <- root layout (wraps everything)
  dashboard/
    layout.tsx        <- dashboard layout (persists across child nav)
    page.tsx          <- /dashboard
    settings/
      page.tsx        <- /dashboard/settings (dashboard layout stays mounted)
```

Key behaviors:
- Root layout must define `<html>` and `<body>`
- Nested layouts receive `children` and optionally `params`
- State inside layouts is preserved during child navigation
- Layouts can be async and fetch data directly

**Async layouts:**
```tsx
export default async function DashboardLayout({ children }: { children: React.ReactNode }) {
  const user = await getCurrentUser();
  return (
    <div>
      <nav>Welcome, {user.name}</nav>
      <main>{children}</main>
    </div>
  );
}
```

### template.tsx vs layout.tsx

| Aspect | layout.tsx | template.tsx |
|---|---|---|
| Persistence | Persists; no re-render on child nav | Re-mounts on every navigation |
| State | Preserved | Reset on every navigation |
| Use case | Shared chrome, nav bars, sidebars | Enter/exit animations, per-page analytics |

### Parallel Routes

Named slots `@slotName` render multiple pages simultaneously within the same layout:

```
app/
  layout.tsx          <- receives { children, team, analytics }
  page.tsx
  @team/
    page.tsx
  @analytics/
    page.tsx
```

```tsx
export default function Layout({
  children,
  team,
  analytics,
}: {
  children: React.ReactNode;
  team: React.ReactNode;
  analytics: React.ReactNode;
}) {
  return (
    <div>
      <main>{children}</main>
      <aside>{team}</aside>
      <aside>{analytics}</aside>
    </div>
  );
}
```

**`default.tsx` is required** for named slots that may not match the current URL (16 fails the build without it):
```tsx
// app/@team/default.tsx
export default function Default() {
  return null;
}
```

In 15 a missing file renders a 404 instead. Return `null`, or call `notFound()` to keep the 404. The implicit `children` slot still 404s without one.

Use cases:
- Dashboards with independent data panels
- Modals alongside main content (combine with intercepting routes)
- Conditional content based on active route
- Independent sub-navigation per slot

### Intercepting Routes

Capture navigation to a route and show it within the current layout (soft nav), while preserving the original full-page route for hard nav (direct URL, refresh).

| Prefix | Intercepts relative to... |
|---|---|
| `(.)` | Same level |
| `(..)` | One level up |
| `(..)(..)` | Two levels up |
| `(...)` | Application root |

**Instagram-style photo modal:**
```
app/
  feed/
    layout.tsx                       <- receives { children, modal }
    page.tsx                         <- feed page
    @modal/
      (..)photos/[id]/
        page.tsx                     <- intercepted: photo in modal overlay
      default.tsx                    <- null (no modal open)
  photos/
    [id]/
      page.tsx                       <- full-page photo (hard nav / refresh)
```

- **Soft navigation** (clicking photo in feed): intercepted route renders modal over feed
- The prefix counts route segments, not folders: `@modal` is not a segment, so from `feed/@modal` the `/photos` route is one level up, `(..)`
- **Hard navigation** (paste URL, refresh): original full-page route renders

### Loading and Error States

**loading.tsx** -- automatic Suspense boundary:
```tsx
export default function Loading() {
  return <DashboardSkeleton />;
}
```

Shown immediately on navigation. Each segment can have its own `loading.tsx`.

**error.tsx** -- React Error Boundary (must be Client Component):
```tsx
"use client";

export default function Error({
  error,
  retry, // 16.3+; before that use `reset`
}: {
  error: Error & { digest?: string };
  retry: () => void;
}) {
  return (
    <div>
      <h2>Something went wrong</h2>
      <button onClick={() => retry()}>Try again</button>
    </div>
  );
}
```

- `retry()` re-fetches and re-renders the segment; `reset()` only clears the error state
- Errors bubble up to the nearest `error.tsx`; it does not catch errors from the layout of its own segment
- `app/global-error.tsx` catches root layout errors (must include `<html>` and `<body>`)
- `error.digest` is a server-side hash for log correlation

**not-found.tsx**:
- Rendered when `notFound()` is called from `next/navigation`
- `app/not-found.tsx` is the global 404 page
- Segment-level `not-found.tsx` catches calls within that segment only

### Streaming

The App Router uses RSC streaming to progressively send HTML:

1. Server begins rendering the React tree
2. Ready segments flush immediately as HTML
3. Async segments held at `<Suspense>` boundaries
4. Resolved content streams as subsequent chunks
5. Browser progressively hydrates as content arrives

**Manual Suspense boundaries for granular streaming:**
```tsx
import { Suspense } from "react";

export default function Dashboard() {
  return (
    <div>
      <StaticHeader />
      <Suspense fallback={<ChartSkeleton />}>
        <RevenueChart />   {/* streams independently */}
      </Suspense>
      <Suspense fallback={<InvoicesSkeleton />}>
        <LatestInvoices />  {/* streams independently */}
      </Suspense>
    </div>
  );
}
```

### Data Fetching

**Server Components** fetch data directly (async/await). Not cached by default; with `cacheComponents`, put uncached reads inside `<Suspense>` or cache them with `"use cache"`:
```tsx
export default async function ProductsPage() {
  const products = await fetch("https://api.example.com/products").then(r => r.json());
  return <ProductList items={products} />;
}
```

**Server Actions** for mutations:
```ts
"use server";
export async function createPost(formData: FormData) {
  await db.posts.create({ data: { title: formData.get("title") as string } });
  revalidatePath("/posts");
  redirect("/posts");
}
```

**Route Handlers** for API endpoints:
```ts
// app/api/products/route.ts
export async function GET() {
  const products = await db.products.findMany();
  return Response.json(products);
}
```

See the `nextjs` skill's `references/patterns/data-fetching.md` for comprehensive patterns.

### Authentication

**Always** check authorization next to the data (data access layer, Server Actions, Route Handlers). Layered:
1. Proxy (15: middleware) -- optional optimistic redirect, never the boundary
2. Data access layer -- verify session and permissions on every read and write
3. Page -- redirect near the data; layouts do not re-run on client navigation
4. Server Actions -- re-validate on every mutation

See the `nextjs` skill's `references/patterns/authentication.md` for full patterns.

### Internationalization

**Route-based i18n with `[locale]` segment:**
```
app/
  [locale]/
    layout.tsx
    page.tsx
    about/page.tsx
```

```tsx
export default async function LocaleLayout({ children, params }) {
  const { locale } = await params;
  const dict = await getDictionary(locale);
  return (
    <html lang={locale}>
      <body>{children}</body>
    </html>
  );
}
```

**Proxy locale detection** (15: `middleware.ts`, function `middleware`):
```ts
// proxy.ts
import { NextRequest, NextResponse } from "next/server";

const locales = ["en", "fr", "de"];

export function proxy(request: NextRequest) {
  const { pathname } = request.nextUrl;
  const hasLocale = locales.some(l => pathname.startsWith(`/${l}/`) || pathname === `/${l}`);

  if (!hasLocale) {
    const locale = detectLocale(request); // from Accept-Language header
    return NextResponse.redirect(new URL(`/${locale}${pathname}`, request.url));
  }
}

export const config = { matcher: ["/((?!_next|api|favicon.ico).*)"] };
```

In 16.3+, when `[locale]` is above the root layout, Server Components can read it with `import { locale } from "next/root-params"`.

## Common Pitfalls

**1. Missing `default.tsx` in parallel route slots** -- build error in 16, 404 in 15.

**2. Intercepting route not working on refresh** -- expected behavior. Interceptions only apply to soft (client-side) navigation. Hard navigation renders the original route.

**3. Layout re-rendering on navigation** -- likely using `template.tsx` instead of `layout.tsx`. Templates re-mount by design.

**4. Server Component imported into Client Component tree** -- becomes part of the client bundle. Pass as `children` props instead.

**5. `route.ts` and `page.tsx` at the same path** -- causes build error. Choose one.

## Official Vendor Sources
Cite and fetch only these domains for the Next.js App Router; anything else needs owner vetting.
- Vendor: Vercel (Next.js); React team for RSC primitives; runtime: Node.js
- Domains: `nextjs.org`, `github.com/nodejs`, `vercel.com`, `github.com/vercel`, `react.dev`, `nodejs.org`
- Key pages: https://nextjs.org/docs/app/api-reference/file-conventions, https://nextjs.org/docs/app/guides/data-security, https://nextjs.org/docs/app/guides/self-hosting, https://react.dev/reference/rsc/use-server

## Post-Quantum Cryptography (PQC)

As of 2026-12, App Router features (Server Components, Server Actions, Route Handlers, caching) add no cryptographic surface of their own; quantum exposure sits on the TLS legs browser-to-host and host-to-data-source, decided by the deployment (hosting and Docker pinning are in the `nextjs` skill).

- Always treat `fetch()` in Server Components and Route Handlers as a TLS client of the Node runtime: hybrid ML-KEM on Node 22.20+/24.9+, classical on older lines, whatever `cache`/`revalidate` options say.
- Never pass secrets through client component props; read them in modules guarded by `import 'server-only'`.
- When a Route Handler issues JWTs or verifies webhook signatures with RSA/ECDSA, keep keys rotatable; ML-DSA JOSE (RFC 9964) support in common libraries is unconfirmed.

Last verified 2026-12-05. Sources: https://nextjs.org/docs/app/guides/data-security; https://nodejs.org/en/blog/release/v22.20.0; https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04 by an earlier agent). Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/routing.md` -- File conventions, dynamic routes, route groups, parallel routes, intercepting routes
- `references/rendering.md` -- RSC integration, streaming, static/dynamic rendering, Cache Components
- `references/migration.md` -- Pages Router to App Router step-by-step migration guide
- `references/encryption.md` -- Client-side secret/token storage, env-var exposure, dev/SSR TLS, post-quantum status, actions and sources. Read for encryption, secrets or PQC questions.
