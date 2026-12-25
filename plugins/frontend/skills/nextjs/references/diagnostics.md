# Next.js Diagnostics Reference

Troubleshooting guide for build errors, caching issues, hydration problems, and performance analysis (Next.js 15 and 16, as of 2026-12-25).

---

## Common Build Errors

### "Module not found: Can't resolve '@/components/...'"

- Verify `tsconfig.json` has `paths` configured: `"@/*": ["./src/*"]` or `"@/*": ["./*"]`
- Ensure `next.config.ts` does not override module resolution without re-adding the alias
- When using Turbopack, add resolve aliases in the `turbopack.resolveAlias` config section

### "You're importing a component that needs X. It only works in a Client Component"

- Add `"use client"` to the component using hooks or browser APIs
- Or extract only the hook-using part into a separate Client Component
- Common triggers: `useState`, `useEffect`, `useContext`, `useRouter`, `onClick` handlers

### Hydration Mismatch Errors

**Cause**: Server-rendered HTML differs from client render output.

**Common triggers**:
- Dynamic values (`Date.now()`, `Math.random()`, `crypto.randomUUID()`)
- Browser-only state (`window.innerWidth`, `localStorage`)
- Conditional rendering based on `typeof window !== "undefined"`
- Third-party scripts injecting DOM elements

**Fixes**:
- Use `suppressHydrationWarning` on specific elements (sparingly)
- Wrap browser-only content in `useEffect` for client-side initialization
- Use `dynamic(() => import("./Component"), { ssr: false })` to skip SSR for problematic components
- Ensure Server and Client Components render the same initial output

### Edge Runtime limits (15 middleware)

- No full Node.js APIs; time limits depend on the host
- On 15.5, opt into `runtime: "nodejs"` in the middleware config; on 16, use `proxy.ts`

### Cache Components build errors (16)

- "accessed outside of `<Suspense>`": wrap the component or add `use cache`
- "Route segment config ... is not compatible with `nextConfig.cacheComponents`": remove `dynamic`/`revalidate`/`fetchCache`
- Debug with `next build --debug-prerender`

### Async API Errors (v15/v16)

**Symptom**: `params.id is a Promise` or `cookies() returns undefined`

**Cause**: v15 made `cookies()`, `headers()`, `params`, and `searchParams` async. v16 removed synchronous access entirely.

**Fix**:
```tsx
// v15/v16 -- must await
export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params;
  const cookieStore = await cookies();
  const headersList = await headers();
}
```

Run the codemod: `npx @next/codemod@canary next-async-request-api .`

---

## Caching Gotchas

### Stale Data from Data Cache

**Symptom**: Data updates in database but page shows old data.
**Cause**: `fetch()` response cached with `force-cache` or `revalidate`.
**Fix**: Call `updateTag(tag)`, `revalidateTag(tag, "max")` (15: `revalidateTag(tag)`) or `revalidatePath(path)` after mutations, or set shorter `revalidate` interval.

### Router Cache Showing Old Pages

**Symptom**: After a mutation, navigating back shows pre-mutation state.
**Cause**: Client-side Router Cache holding stale RSC payload.
**Fix**: `router.refresh()` in Client Component, or use `revalidatePath` in Server Action (automatically busts Router Cache for affected paths).

### v14 to v15 Migration: Unexpected Cache Misses

**Symptom**: Data that was cached automatically in v14 now fetches on every request.
**Cause**: v15 removed implicit `force-cache` default for `fetch()`.
**Fix**: Audit all `fetch()` calls and add explicit `cache: "force-cache"` or `next: { revalidate }` where caching is desired.

### revalidateTag Not Working

- Ensure the `fetch()` call uses the same tag string: `next: { tags: ["products"] }`
- Tags must match exactly (case-sensitive string)
- `revalidateTag` only works in Server Actions and Route Handlers -- not in Client Components or Proxy
- In v16, `revalidateTag` requires a second argument: `revalidateTag("products", "max")`, or `updateTag` in a Server Action

### "use cache" Not Caching (v16)

- Ensure `cacheComponents: true` is set in `next.config.ts`
- The `"use cache"` directive must be at the top of the function body or file
- `seconds`-class lifetimes are left out of prerenders
- Verify the function is async -- `"use cache"` only works on async functions/components
- Without `cacheLife()` the `default` profile applies (revalidate 15 minutes)

---

## Performance Diagnostics

### Bundle Analyzer

```bash
npx next build --analyze            # 16.5+
npx next experimental-analyze       # 16.1+
```

For webpack builds (15, or `--webpack`) use `@next/bundle-analyzer`. Look for:
- Unexpectedly large dependencies in client bundle
- Server-only modules accidentally included in client bundle
- Duplicate dependencies

### Build Output Analysis

15 prints First Load JS per route; 16 does not. In both, check the render marker per route: `○` static, `●` SSG, `◐` partial prerender, `ƒ` dynamic.

### Core Web Vitals

| Metric | Description | Next.js Fix |
|---|---|---|
| LCP | Largest Contentful Paint | `preload` on hero image (15: `priority`), reduce TTFB with static rendering |
| CLS | Cumulative Layout Shift | `next/image` with dimensions, `next/font` for zero-shift fonts |
| INP | Interaction to Next Paint | Minimize client JS, defer non-critical scripts |
| TTFB | Time to First Byte | Static rendering or static shell, CDN |

### Web Vitals Reporting

```tsx
"use client";
import { useReportWebVitals } from "next/web-vitals";

export function WebVitals() {
  useReportWebVitals((metric) => {
    fetch("/api/vitals", { method: "POST", body: JSON.stringify(metric) });
  });
  return null;
}
```

---

## Routing Diagnostics

### Unexpected Full Page Reload on Navigation

**Causes**:
- Layout changed between routes -- shared layouts should be at the common ancestor
- Destination route is still in `pages/` -- pages/ routes always cause full reloads from App Router
- Server Component using browser-only API without `"use client"` -- causes render errors falling back to full reload

### Parallel Route Slot Not Rendering

**Symptom**: `@slotName` shows nothing or the page 404s.
**Fix**: Add `default.tsx` to the slot directory returning `null` (16 fails the build when it is needed and missing).

### Intercepting Route Shows Full Page Instead of Modal

**Expected**: Intercepting routes only apply to soft (client-side) navigation. Direct URL visit or refresh always renders the original route.
**Check**: Verify the interception prefix matches the relative depth (`(.)` = same level, `(..)` = one level up). Ensure the modal slot has `default.tsx`.

### Layout Re-rendering Unnecessarily

**Cause**: Using `template.tsx` instead of `layout.tsx`. Templates re-mount on every navigation by design.
**Fix**: Rename `template.tsx` to `layout.tsx` for persistence.

---

## Server Action Diagnostics

### "use client" Boundary Issues

**Symptom**: Server Component imported into Client Component tree loses server-only capabilities.
**Fix**: Pass Server Components as `children` props into Client Components.

```tsx
// Correct pattern -- Server Component passed as children
<ClientSidebar>
  <ServerFeed />   {/* Still rendered on server */}
</ClientSidebar>
```

### cookies() or headers() Called Outside Request Context

**Symptom**: `cookies() was called outside a request scope`.
**Cause**: Called inside a `use cache` scope or at module level.
**Fix**: Call directly inside Server Components, Server Actions, or Route Handlers -- and pass the values as arguments into cached functions.

### redirect() Swallowed by try/catch

**Symptom**: `redirect()` does not navigate.
**Cause**: `redirect()` throws internally; wrapping in try/catch catches the redirect error.
**Fix**: Call `redirect()` outside try/catch, or re-throw if the redirect error is caught.
