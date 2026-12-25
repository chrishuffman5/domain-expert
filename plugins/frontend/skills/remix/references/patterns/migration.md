# Remix v2 to React Router Migration

Migrate in two steps: Remix v2 to React Router 7, then 7 to 8 (`references/versions/react-router-8.md`). The vendor's Remix upgrade guide targets v7. Do not migrate to the `remix` 3 package by changing versions; it is a rewrite.

Before starting, enable all Remix v2 `v3_*` future flags. The codemod does most of the package and import changes:

```bash
npx codemod remix/2/react-router/upgrade
```

---

## Package Renames

| Old (`@remix-run/*`) | New |
|---|---|
| `@remix-run/react` | `react-router` |
| `@remix-run/node` | `@react-router/node` |
| `@remix-run/cloudflare` | `@react-router/cloudflare` |
| `@remix-run/express` | `@react-router/express` |
| `@remix-run/serve` | `@react-router/serve` |
| `@remix-run/dev` | `@react-router/dev` |
| `@remix-run/server-runtime`, `@remix-run/testing` | `react-router` |
| `@remix-run/architect` | `@react-router/architect` |
| `@remix-run/fs-routes` | `@react-router/fs-routes` |
| `@remix-run/route-config` | `@react-router/dev` |

```typescript
// Before
import { useLoaderData, Form } from "@remix-run/react";
import type { LoaderFunctionArgs } from "@remix-run/node";

// After
import { useLoaderData, Form, type LoaderFunctionArgs } from "react-router";
```

---

## Configuration Changes

| Remix v2 | React Router 7 |
|---|---|
| Options passed to the `remix()` Vite plugin | `react-router.config.ts` |
| File routes by default | `app/routes.ts` (file routes opt-in) |
| `remix vite:dev` | `react-router dev` |
| `remix vite:build` | `react-router build` |
| `remix-serve build/server/index.js` | `react-router-serve build/server/index.js` |
| `tsc` | `react-router typegen && tsc` |
| `<RemixServer>` (`entry.server`) | `<ServerRouter>` from `react-router` |
| `<RemixBrowser>` (`entry.client`) | `<HydratedRouter>` from `react-router/dom` |

A Remix app still on the classic compiler (`remix.config.js`) must move to Remix's Vite plugin first.

### Vite Config

```typescript
// Before
import { vitePlugin as remix } from "@remix-run/dev";
export default defineConfig({ plugins: [remix()] });

// After
import { reactRouter } from "@react-router/dev/vite";
export default defineConfig({ plugins: [reactRouter()] });
```

---

## Route Configuration

### Option 1: Explicit routes.ts (Recommended)

Create `app/routes.ts` with explicit route definitions:

```typescript
import { type RouteConfig, route, index, layout, prefix } from "@react-router/dev/routes";

export default [
  index("routes/home.tsx"),
  route("about", "routes/about.tsx"),
  ...prefix("products", [
    index("routes/products.index.tsx"),
    route(":id", "routes/products.$id.tsx"),
  ]),
] satisfies RouteConfig;
```

### Option 2: File-System Convention (Compatibility)

```typescript
// app/routes.ts
import { flatRoutes } from "@react-router/fs-routes";
export default flatRoutes();
```

This preserves Remix v2 file naming conventions. Install `@react-router/fs-routes`.

---

## Type Generation

React Router generates per-route types into `.react-router/` (git-ignore it). In `tsconfig.json` add `.react-router/types/**/*` to `include` and set `"rootDirs": [".", "./.react-router/types"]`.

```typescript
// routes/products.$id.tsx
import type { Route } from "./+types/products.$id";

export async function loader({ params }: Route.LoaderArgs) {
  // params.id is typed as string
}

export default function Product({ loaderData }: Route.ComponentProps) {
  // loaderData is typed from the loader return
}
```

---

## Quick Migration Checklist

- [ ] Replace `@remix-run/*` with `react-router` / `@react-router/*` in `package.json`
- [ ] Delete `node_modules` and reinstall
- [ ] Move plugin options into `react-router.config.ts`
- [ ] Create `app/routes.ts` (or use `flatRoutes()` for file-convention compatibility)
- [ ] Update `vite.config.ts`: use `reactRouter()` from `@react-router/dev/vite`
- [ ] Find/replace all `@remix-run/react` imports with `react-router`
- [ ] Move shared APIs imported from `@remix-run/node` (`redirect`, types) to `react-router`; keep only runtime APIs on `@react-router/node`
- [ ] Remove `json()` and `defer()` calls
- [ ] Rename entry components to `ServerRouter` / `HydratedRouter`
- [ ] Run `npx react-router typegen`; adopt `Route.*` types
- [ ] Update `package.json` scripts: `react-router dev` / `react-router build`
- [ ] Test all routes, loaders, actions, and error boundaries
- [ ] Verify production build: `react-router build && react-router-serve build/server/index.js`

---

## What Stays and What Changes

These carry over: `loader`, `action`, `clientLoader`, `clientAction`, `<Form>`, `useFetcher`, `useNavigation`, `useLoaderData`, `<Await>`, `ErrorBoundary`, `HydrateFallback`, `<Outlet>`, and the Web APIs.

Removed in v7: `json`, `defer`, `unstable_composeUploadHandlers`, `unstable_createMemoryUploadHandler`, `unstable_parseMultipartFormData`, and the `installGlobals` polyfill.

## Sources

- https://reactrouter.com/upgrading/remix (v7 docs, `v7` branch of `remix-run/react-router`). Fetched 2026-12-25.
- https://github.com/remix-run/react-router/blob/main/CHANGELOG.md (v7.0.0). Fetched 2026-12-25.
