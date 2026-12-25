# React Router 8

## Status

- Current major. 8.0.0 released 2026-06-17; 8.5.5 (2026-12-16) is latest as of 2026-12-25.
- Security updates: 8.x and 7.x. 6.x and below, including Remix v2, are unsupported.
- The vendor plans one major a year. v9 is estimated for mid-2027, when Node 22 reaches end of life, and will require Node 24+.

## Requirements

| | Minimum |
|---|---|
| Node | 22.22.0 |
| React and React DOM | 19.2.7 |
| Vite (framework mode) | 7 (8 also supported) |
| Wrangler (Cloudflare) | 4 |

Packages are ESM-only. TypeScript `target`/`lib` baseline is ES2022.

## Breaking changes from 7

| Change | Action |
|---|---|
| `react-router-dom` no longer published for v8 | Import `RouterProvider`/`HydratedRouter` from `react-router/dom`, the rest from `react-router` |
| Middleware always on; `context` is a `RouterContextProvider` | `getLoadContext` must return a `RouterContextProvider`, not a plain object. `AppLoadContext` is gone |
| Raw `request` passed to loaders, actions, middleware | Use the `url` argument for pathname checks; `request.url` can end in `.data` and carry `_routes`/`index` params |
| Trailing-slash-aware data URLs (`/_.data`, `/a/_.data`) | Update CDN, cache and rewrite rules that match `.data` |
| `data` removed from `meta` args and `matches` | Use `loaderData` |
| Route module splitting is a top-level `splitRouteModules` option, default `true` | Set `false` to keep one chunk, `"enforce"` to require splitting |
| Vite Environment API mandatory | Move SSR `build.rollupOptions` under `environments.ssr.build` |
| `@react-router/dev/vite/cloudflare` dev proxy removed | Use `@cloudflare/vite-plugin` |
| `@react-router/architect` `useRequestContextDomainName` removed | It is now the default behaviour |
| `future.v8_*` flags removed | Delete them from `react-router.config.ts` |

## New in 8.x

| Release | Highlights |
|---|---|
| 8.1 | Instrumentation result metadata; `create-react-router` can add the React Router agent skill (`--no-agent-skills` to skip) |
| 8.2 | Web Streams default server entry for non-Node apps |
| 8.3 | RSC hardening; `--no-typescript` on `react-router reveal` deprecated |
| 8.4 | Fewer route component re-renders; `future.unstable_routePatternMatching`; `createStaticRouter({ branches })` deprecated |
| 8.5 | View transition APIs deprecated; unstable API-only mode, custom fetch and route discovery; 8.5.4 adds unstable RSC response header/status APIs |

### View transitions (deprecated in 8.5)

`viewTransition` props and options, `useViewTransitionState`, and `NavLink`'s `isTransitioning`/`.transitioning` are removed in v9. With React 19.3+, wrap `<Outlet />` in React's `<ViewTransition>` instead.

### Unstable (do not use in production)

RSC framework and data modes, API-only mode (`ssr: "unstable_api-only"`), `future.unstable_routePatternMatching`, `future.unstable_enableNodeReadableStream`, `future.unstable_optimizeDeps`.

## Migration from 7

1. Upgrade to the latest 7.x.
2. Meet the Node, React and Vite minimums while still on 7.
3. Enable one flag at a time, commit after each: `v8_middleware`, `v8_splitRouteModules`, `v8_viteEnvironmentApi`, `v8_passThroughRequests`, `v8_trailingSlashAwareDataRequests`.
4. Replace `meta` `data` with `loaderData`, and `react-router-dom` imports.
5. Install `react-router@8` and every `@react-router/*@8` package together; remove the `future.v8_*` entries.
6. Run `react-router typegen && tsc`, then build and test behind the real proxy or CDN.

## Pitfalls

- Pathname checks on `request.url` that pass on document requests and fail on client navigations.
- Custom servers still returning an object from `getLoadContext`.
- Updating `react-router` without the matching `@react-router/*` versions; their peer ranges are tight.

## Sources

Fetched 2026-12-25:
- https://github.com/remix-run/react-router/blob/main/CHANGELOG.md
- https://reactrouter.com/upgrading/v7
- https://reactrouter.com/upgrading/future
- https://github.com/remix-run/react-router/blob/main/SECURITY.md
- npm registry metadata for `react-router` and `@react-router/dev`
