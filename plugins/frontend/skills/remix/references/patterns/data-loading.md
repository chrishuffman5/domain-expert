# React Router Framework Mode Data Loading Patterns (v8 and v7)

Patterns for loaders, streaming, and clientLoader. These do not apply to Remix 3 (`references/versions/remix-3.md`).

---

## Server Loader

The primary data-fetching mechanism. Runs on the server for document requests and, via `.data` requests, for client navigations.

```tsx
import { data } from "react-router";
import type { Route } from "./+types/products.$id";

export async function loader({ params, request }: Route.LoaderArgs) {
  const query = new URL(request.url).searchParams.get("q") ?? "";

  const product = await db.product.findUnique({ where: { id: params.id } });
  if (!product) throw data("Not Found", { status: 404 });

  return { product, query };
}

export default function ProductPage({ loaderData }: Route.ComponentProps) {
  return <h1>{loaderData.product.name}</h1>;
}
```

In v8 `request` is the raw request (the path can end in `.data`). Use the `url` argument for pathname checks.

### Parallel Fetching

Loaders across the route tree execute in parallel. Within a single loader, use `Promise.all`:

```typescript
export async function loader({ params }: Route.LoaderArgs) {
  const [user, posts, followers] = await Promise.all([
    getUser(params.id),
    getPosts(params.id),
    getFollowers(params.id),
  ]);
  return { user, posts, followers };
}
```

---

## Streaming

Send fast data in the first response and stream slow data as it resolves. Return the promise without awaiting it.

```typescript
export async function loader() {
  const fastData = await getFastData();       // awaited: in initial HTML
  const slowPromise = getSlowData();          // not awaited: streamed
  return { fastData, slowPromise };
}
```

```tsx
import { Suspense } from "react";
import { Await } from "react-router";

export default function Page({ loaderData }: Route.ComponentProps) {
  return (
    <>
      <h1>{loaderData.fastData.title}</h1>
      <Suspense fallback={<p>Loading reviews...</p>}>
        <Await resolve={loaderData.slowPromise} errorElement={<p>Failed to load.</p>}>
          {(reviews) => <ReviewList reviews={reviews} />}
        </Await>
      </Suspense>
    </>
  );
}
```

With React 19, `React.use(promise)` inside a `Suspense` child also works. The promise must be a property of the returned object, not the whole return value.

### When to stream

- The page has both fast and slow data sources.
- The fast data is critical for initial paint.
- The slow data can appear later without blocking interaction.

---

## Client Loader

Intercepts before or instead of the server loader. Use for caching, offline support, or client-side data augmentation.

```typescript
export async function clientLoader({ serverLoader }: Route.ClientLoaderArgs) {
  const cached = sessionStorage.getItem("product");
  if (cached) return JSON.parse(cached);

  const data = await serverLoader();       // fall through to server
  sessionStorage.setItem("product", JSON.stringify(data));
  return data;
}
clientLoader.hydrate = true as const;      // also run on initial SSR hydration

export function HydrateFallback() {
  return <div className="skeleton">Loading...</div>;
}
```

### clientLoader.hydrate

When `true`, the client loader runs during initial hydration (after SSR). Export `HydrateFallback` to show UI while the client loader runs.

---

## Accessing Parent Data

```tsx
// In a child route
import { useRouteLoaderData } from "react-router";

export default function ProductReviews() {
  const parentData = useRouteLoaderData("routes/products.$id");
  return <h2>Reviews for {parentData?.product.name}</h2>;
}
```

---

## useFetcher for Background Loading

Load data without navigating:

```tsx
function SearchSuggestions() {
  const fetcher = useFetcher<string[]>();

  const { load } = fetcher;
  useEffect(() => {
    load("/api/suggestions?q=react");
  }, [load]);

  return fetcher.data ? (
    <ul>{fetcher.data.map(s => <li key={s}>{s}</li>)}</ul>
  ) : null;
}
```
