# React Router Framework Mode Architecture (v8 and v7)

Deep reference for nested routes, loaders, actions, progressive enhancement, and the data flow model.

---

## Nested Routes

React Router builds a route tree from `app/routes.ts` (or file system convention). Every route module can export `loader`, `action`, `ErrorBoundary`, `HydrateFallback`, and a default component.

Parent layouts render `<Outlet />` to inject matched children.

```
app/
  root.tsx                    -- root route; wraps every page, owns <html>
  routes/
    _layout.tsx               -- layout route (no URL segment)
    _layout.dashboard.tsx     -- /dashboard
    products.$id.tsx          -- /products/:id
    products.$id.edit.tsx     -- /products/:id/edit
```

### Key Behaviors

- Each route owns its own data, error, and loading state. A child error does not unmount siblings.
- **Parallel loader execution** -- all loaders on the matched branch fire simultaneously on navigation.
- **Code splitting** -- each route is a separate Vite chunk. No `React.lazy()` needed.
- **Error isolation** -- an ErrorBoundary on a child route catches errors without affecting parent or sibling routes.

---

## Loaders and Actions

### Server Loader (GET)

```typescript
import type { Route } from "./+types/products.$id";

export async function loader({ params, request }: Route.LoaderArgs) {
  const product = await db.product.findUnique({ where: { id: params.id } });
  if (!product) throw new Response("Not Found", { status: 404 });
  return { product };
}

export default function ProductPage({ loaderData }: Route.ComponentProps) {
  return <h1>{loaderData.product.name}</h1>;
}
```

- `params` -- dynamic segments (`$id` maps to `params.id`)
- `request` -- full Web `Request`; get search params via `new URL(request.url).searchParams`
- Throw `data()` or a `Response` to trigger the nearest `ErrorBoundary`

### Server Action (POST/PUT/DELETE)

```typescript
import { redirect } from "react-router";

export async function action({ request, params }: Route.ActionArgs) {
  const formData = await request.formData();
  const name = String(formData.get("name"));
  await db.product.update({ where: { id: params.id }, data: { name } });
  return redirect(`/products/${params.id}`);
}
```

### clientLoader / clientAction

```typescript
export async function clientLoader({ serverLoader }: Route.ClientLoaderArgs) {
  const cached = sessionStorage.getItem("product");
  if (cached) return JSON.parse(cached);
  const data = await serverLoader();
  sessionStorage.setItem("product", JSON.stringify(data));
  return data;
}
clientLoader.hydrate = true as const;

export function HydrateFallback() { return <Spinner />; }
```

### Data Flow Reference

| Need | Hook |
|---|---|
| This route's loader data | `useLoaderData()` |
| Parent route's loader data | `useRouteLoaderData("routes/parent")` |
| Action response | `useActionData()` |
| Non-navigation fetch | `useFetcher()` |
| Navigation state | `useNavigation()` |

---

## Progressive Enhancement

### `<Form>` Works Without JavaScript

```tsx
import { Form } from "react-router";

export default function ContactPage() {
  return (
    <Form method="post">
      <input name="email" type="email" />
      <button type="submit">Subscribe</button>
    </Form>
  );
}
```

Without JS: plain HTML form POST, full page reload. With JS: fetch-based, no full reload. Same URL, same action handler.

### Streaming

Return unawaited promises from a loader and render them with `<Suspense>` and `<Await>` (see `patterns/data-loading.md`).

---

## Error Boundaries

```tsx
export function ErrorBoundary() {
  const error = useRouteError();
  if (isRouteErrorResponse(error)) {
    return <h1>{error.status} -- {error.data}</h1>;
  }
  if (error instanceof Error) return <p>{error.message}</p>;
  throw error;
}
```

Recovery rules:
- Always provide a navigation link (do not rely on browser back).
- Re-throw errors the boundary does not understand.
- The root `Layout` export supplies the `<html>` document around the root `ErrorBoundary`.

---

## Vite Integration

```typescript
// vite.config.ts
import { reactRouter } from "@react-router/dev/vite";
import { defineConfig } from "vite";

export default defineConfig({
  plugins: [reactRouter()],
});
```

The `reactRouter()` plugin generates route manifests, per-route type declarations, and enables React Fast Refresh. Framework mode needs Vite (7 or 8 for v8).

---

## Deployment Adapters

| Package | Use |
|---|---|
| `@react-router/serve` | Ready-made Node server |
| `@react-router/express` | Express apps |
| `@react-router/node` | Custom Node servers |
| `@react-router/cloudflare` | Cloudflare Workers |
| `@react-router/architect` | AWS Lambda via Architect |

There is no `@react-router/deno` package on npm.

## Modes

React Router has three modes: declarative (`<BrowserRouter>`), data (`createBrowserRouter`) and framework (the Vite plugin, described here). React Server Components support is still `unstable_` in 8.5.
