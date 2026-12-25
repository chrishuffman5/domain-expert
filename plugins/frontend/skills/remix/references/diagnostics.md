# React Router Framework Mode Diagnostics (v8 and v7)

Troubleshooting guide for route errors, hydration issues, and migration problems.

---

## Loader / Action Errors

| Symptom | Likely Cause | Fix |
|---|---|---|
| Error shows in a parent boundary | Route has no `ErrorBoundary` export | Add the export |
| 405 Method Not Allowed | Form `method="post"` but no `action` export | Add `export async function action` |
| Action receives empty FormData | Missing `name` attributes on inputs | Add `name` to every input |
| Parent data missing in `useLoaderData` | It returns the current route only | Use `useRouteLoaderData("route-id")` |
| `defer`/`json` is not exported | Removed in v7 | Return a plain object |
| Streamed data blocks the page | The promise was awaited, or returned bare | Return `{ key: promise }` unawaited |
| `context.set` is `unknown` (v7) | Middleware flag off | Set `future.v8_middleware: true`, re-run typegen |
| Action submission rejected behind a proxy | `Origin` does not match request host | Fix proxy headers or set `allowedActionOrigins` |
| Stale data after mutation | `shouldRevalidate` returns `false`, or `clientLoader` cache | Revalidate or clear the cache |
| Double form submission | No redirect (PRG pattern missing) | Always redirect after successful action |

---

## Hydration Issues

| Symptom | Cause | Fix |
|---|---|---|
| Text content mismatch | Server/client render differ | Avoid `Date.now()`, `Math.random()` in render |
| Flash of loading state | `clientLoader.hydrate = true` without fallback | Export `HydrateFallback` component |
| Console warning: "Hydration failed" | Dynamic content differs between SSR and CSR | Use `useEffect` for client-only values |

---

## Route Configuration Errors

| Symptom | Cause | Fix |
|---|---|---|
| Route not found (404) | Route not registered in `routes.ts` | Add the route entry |
| Params undefined | Dynamic segment name mismatch | Verify `$id` in filename matches `params.id` |
| Layout not wrapping children | Missing `<Outlet />` in layout | Add `<Outlet />` to the layout component |
| Nested route not rendering | Parent route missing `<Outlet />` | Ensure parent renders `<Outlet />` |

---

## Migration Issues (Remix v2 to React Router)

| Symptom | Cause | Fix |
|---|---|---|
| Import errors after migration | Old `@remix-run/*` packages | Replace with `react-router` / `@react-router/*` |
| Options ignored after migration | Still passed to the Vite plugin | Move them to `react-router.config.ts` |
| Routes not loading | File routes not registered | Create `routes.ts` or use `flatRoutes()` |
| Type errors | Missing generated types | Run `npx react-router typegen` |
| Build fails | Remix plugin still in vite.config | Replace with `reactRouter()` from `@react-router/dev/vite` |

---

## Debugging Tips

### Network Tab

All loader and action requests appear in the browser Network tab. Look for:
- URLs ending in `.data` (data requests; `/_.data` for the root in v8). `?_data=` belongs to Remix 2 without single fetch
- Response headers for redirect chains
- 4xx/5xx status codes from loaders/actions

### useNavigation State

```tsx
const navigation = useNavigation();
console.log(navigation.state);      // "idle" | "submitting" | "loading"
console.log(navigation.formMethod); // "GET" | "POST" | etc.
console.log(navigation.location);   // destination URL
```

### ErrorBoundary Testing

Throw errors intentionally in loaders to verify ErrorBoundary behavior:

```typescript
export async function loader() {
  throw new Response("Test Error", { status: 500 });
}
```
