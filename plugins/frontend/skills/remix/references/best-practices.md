# React Router Framework Mode Best Practices (v8 and v7)

Guidelines for data flow, form handling, error boundaries, and deployment.

---

## Data Flow

### Loaders for All Data Fetching

Never fetch data in `useEffect`. Use loaders for all server data. Loaders run on the server, have direct database/API access, and execute in parallel across the route tree.

```typescript
// GOOD: loader fetches data server-side
export async function loader({ params }: Route.LoaderArgs) {
  const [user, posts] = await Promise.all([
    getUser(params.id),
    getPosts(params.id),
  ]);
  return { user, posts };
}

// BAD: useEffect fetches client-side (waterfall, loading spinner)
```

### Parallel Fetching in Loaders

Use `Promise.all` for independent data sources. Avoid sequential awaits:

```typescript
// GOOD
const [user, posts] = await Promise.all([getUser(id), getPosts(id)]);

// BAD -- sequential, slower
const user = await getUser(id);
const posts = await getPosts(id);
```

### useFetcher for Non-Navigation Mutations

Use `useFetcher` when a mutation should not change the URL or trigger navigation:

```tsx
function LikeButton({ postId }: { postId: string }) {
  const fetcher = useFetcher();
  return (
    <fetcher.Form method="post" action={`/posts/${postId}/like`}>
      <button>{fetcher.state !== "idle" ? "Saving..." : "Like"}</button>
    </fetcher.Form>
  );
}
```

### Optimistic UI

```tsx
function TodoItem({ todo }: { todo: Todo }) {
  const fetcher = useFetcher();
  const isDeleting = fetcher.state !== "idle";
  return (
    <li style={{ opacity: isDeleting ? 0.5 : 1 }}>
      {todo.title}
      <fetcher.Form method="delete" action={`/todos/${todo.id}`}>
        <button>Delete</button>
      </fetcher.Form>
    </li>
  );
}
```

---

## Form Handling

### Always Redirect After Mutation

Return `redirect()` from successful actions to prevent double-submission:

```typescript
export async function action({ request }: Route.ActionArgs) {
  const data = await request.formData();
  await createItem(data);
  return redirect("/items");  // PRG pattern
}
```

### Validation with Zod

```typescript
const Schema = z.object({
  name: z.string().min(1),
  price: z.coerce.number().positive(),
});

export async function action({ request }: Route.ActionArgs) {
  const result = Schema.safeParse(Object.fromEntries(await request.formData()));
  if (!result.success) {
    return data({ errors: z.flattenError(result.error).fieldErrors }, { status: 422 });
  }
  await db.product.create({ data: result.data });
  return redirect("/products");
}
```

### Pending UI

```tsx
const { state } = useNavigation();
<button disabled={state === "submitting"}>
  {state === "submitting" ? "Saving..." : "Save"}
</button>
```

---

## Error Boundaries

### Every Route Should Have an ErrorBoundary

Error boundaries isolate failures. A broken child route does not take down the parent layout.

### Root ErrorBoundary Needs the Document Shell

Export a `Layout` component from `root.tsx` that renders `<html>`, `<Meta />`, `<Links />` and `<Scripts />`. React Router wraps the root component, `ErrorBoundary` and `HydrateFallback` in it, so they render only their content. Without a `Layout`, the root `ErrorBoundary` must render the whole document.

```tsx
// root.tsx
export function ErrorBoundary() {
  const error = useRouteError();
  return (
    <main>
      <h1>{isRouteErrorResponse(error) ? `${error.status}` : "Error"}</h1>
      <a href="/">Home</a>
    </main>
  );
}
```

### Re-Throw Unknown Errors

```tsx
export function ErrorBoundary() {
  const error = useRouteError();
  if (isRouteErrorResponse(error) && error.status === 404) {
    return <NotFoundPage />;
  }
  throw error;  // let parent handle
}
```

---

## Deployment

### Choose the Right Adapter

- **`@react-router/serve`**: ready-made production server.
- **`@react-router/express`**: run inside an existing Express app.
- **`@react-router/node`**: Node primitives for a custom server.
- **`@react-router/cloudflare`**: Cloudflare Workers, with `@cloudflare/vite-plugin` in v8.
- **`@react-router/architect`**: AWS Lambda through Architect.

Vercel, Netlify and Cloudflare publish their own React Router guides or templates.

### Security

- Submissions to UI routes with a foreign `Origin` are rejected (7.12+). List legitimate extra hosts in `allowedActionOrigins`. Treat this as hardening, not the whole CSRF defence.
- Behind a reverse proxy, make sure the adapter builds the public host into `request.url` (for Express, set `trust proxy`), or the check rejects real submissions.
- Validate user-supplied redirect targets yourself; React Router's URL checks are best effort.
- Set body-size, rate and timeout limits at the server or proxy.
- Never use an `unstable_` feature in production: security issues in them are outside the advisory policy.

### Environment Variables

Read secrets from `process.env` in loaders, actions, middleware or `.server` modules only. Values exposed to the browser through Vite need the `VITE_` prefix and are public.

### Static Assets

Files in `public/` are copied as-is and are not fingerprinted. Import assets from your source to get hashed file names.
