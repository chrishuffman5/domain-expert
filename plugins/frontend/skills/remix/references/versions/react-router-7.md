# React Router 7 (and Remix 2)

## Status

- 7.0.0 released 2024-11-22; latest 7.18.8 (2026-12-16). Still receives security updates alongside 8.x.
- Not the current major. Start new projects on 8.
- The Remix v2 upgrade path lands here first.

## Remix 2 status

- Remix v2 was merged upstream into React Router 7.
- Remix v2 and its `@remix-run/*` v2 packages are end of life and receive no security updates (remix `SECURITY.md`).
- Last release: 2.17.5 (2026-06-01). `@remix-run/react` 2.x accepts React 18 only.
- A project that cannot migrate yet should be on 2.17.5 and plan the move.

## Requirements

| | Minimum |
|---|---|
| Node | 20 |
| React and React DOM | 18 |
| Vite (framework mode) | 5.1 |

Node 20 is past end of life; run 22.22+ now, which also prepares for v8.

## What 7 changed from Remix 2 and React Router 6

- `@remix-run/react`, `@remix-run/server-runtime`, `@remix-run/router` and `react-router-dom` collapsed into `react-router` (`react-router-dom` stays as a re-export in 7).
- Removed: `json`, `defer`, the `unstable_*` multipart upload helpers, `installGlobals`.
- Single fetch and lazy route discovery are the default.
- `app/routes.ts` is the route config; file routes come from `@react-router/fs-routes`.
- Per-route type generation (`./+types/<route>`).

## Notable 7.x additions

| Release | Addition |
|---|---|
| 7.2 | Type-safe `href()`; SPA fallback with pre-rendering |
| 7.9 | Middleware and context APIs stable (behind `future.v8_middleware`) |
| 7.10 | `v8_splitRouteModules`, `v8_viteEnvironmentApi` flags; `fetcher.reset()` |
| 7.11 | `vite preview` support; client `onError` stable |
| 7.12 | Origin check on action submissions, `allowedActionOrigins` |
| 7.15 | `url`, `pattern`, `instrumentations`, `mask`, `defaultShouldRevalidate`, `useTransitions` stabilised; `v8_passThroughRequests` |
| 7.18 | The action origin check compares against the host in `request.url`, not headers |

## Prepare for 8

```ts
// react-router.config.ts (7.x only)
import type { Config } from "@react-router/dev/config";

export default {
  future: {
    v8_middleware: true,
    v8_splitRouteModules: true,
    v8_viteEnvironmentApi: true,
    v8_passThroughRequests: true,
    v8_trailingSlashAwareDataRequests: true,
  },
} satisfies Config;
```

Enable them one at a time. Without `v8_middleware`, `context.set`/`context.get` do not type-check.

## Pitfalls

- After 7.18, apps behind a proxy can see actions rejected: set `trust proxy` (Express) or `allowedActionOrigins`.
- `@react-router/node` 7.9.3 and older has a critical path traversal in `createFileSessionStorage`.
- Templates on the `v7` branch can pin an older 7.x. Update to the latest patch after scaffolding.

## Sources

Fetched 2026-12-25:
- https://github.com/remix-run/react-router/blob/main/CHANGELOG.md
- https://reactrouter.com/upgrading/remix (v7 branch of `remix-run/react-router`)
- https://github.com/remix-run/react-router/blob/main/SECURITY.md
- https://github.com/remix-run/remix/blob/main/SECURITY.md
- npm registry metadata and security advisories
