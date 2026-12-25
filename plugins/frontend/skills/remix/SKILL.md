---
name: remix
description: "Covers React Router framework mode (v8 current, v7 supported), the successor to Remix v2, plus Remix 3: nested routes, loaders and actions, <Form> progressive enhancement, useFetcher, streaming with Suspense/Await, middleware, clientLoader/clientAction, error boundaries, routes.ts and file-system routes, Route.* type generation, deployment adapters, migration from Remix v2 and v7 to v8, and Remix 3 (the npm `remix` package, not React). Use for \"Remix\", \"Remix 3\", \"React Router\", \"react-router\", \"loader\", \"action Remix\", \"nested routes Remix\", \"useFetcher\", \"progressive enhancement Remix\" questions."
license: MIT
---

# Remix / React Router

Three different things are called "Remix". Always identify which one the project uses before answering.

| Line | Packages | What it is | Status (as of 2026-12-25) |
|---|---|---|---|
| React Router 8, framework mode | `react-router`, `@react-router/*` | React full-stack framework, the path forward from Remix v2 | Current: 8.5.5. Security-supported |
| React Router 7, framework mode | same, `^7` | The release Remix v2 merged into | 7.18.8. Security-supported |
| Remix 2 | `@remix-run/*` 2.x | Predecessor of React Router 7 | 2.17.5. End of life, no security updates |
| Remix 3 | `remix` 3.x | A different framework with its own component model, not React | Current `remix`: 3.5.0. Security-supported |

How to tell them apart:

- `@remix-run/react` in `package.json` means Remix 2.
- `react-router` plus `@react-router/dev` means framework mode (check the major). `react-router` without `@react-router/dev` is library (data or declarative) mode.
- `remix` `^3` with imports such as `remix/router` or `remix/component` means Remix 3. Never give it loaders, `<Form>` or hooks; none of them exist there.

Never run `npm i remix@latest` as an upgrade of a Remix 2 app: it installs Remix 3, a rewrite. Upgrade Remix 2 to React Router instead.

Requirements:

| | Node | React | Vite |
|---|---|---|---|
| React Router 8 | 22.22.0+ | 19.2.7+ | 7 or 8 |
| React Router 7 | 20+ | 18+ | 5.1 to 8 |
| Remix 3 | 24.3.0+ (or Bun 1.4.3+) | not used | no bundler |

## Security floor

Run the latest patch of the line in use (8.5.5 or 7.18.8). Advisories on the npm registry, checked 2026-12-25:

| Affected | Issue | Patched in |
|---|---|---|
| `react-router` 7 < 7.18.5, 8 < 8.5.1 | Prototype pollution in vendored turbo-stream; DoS via route-manifest paths | 7.18.5, 8.5.1 |
| `react-router` 7 < 7.18.3, 8 < 8.3.1 | `matchPath` ReDoS; open redirect via tab in `redirect()` | 7.18.3, 8.3.1 |
| `react-router` 8 < 8.4.0 | XSS in meta refresh attributes | 8.4.0 |
| `react-router` 7 < 7.12.0 | XSS via open redirects and `<ScrollRestoration>`; action CSRF | 7.12.0 |
| `@react-router/node` 7 <= 7.9.3 | Critical: path traversal in file session storage | 7.9.4+ |
| `@remix-run/node` <= 2.17.1, `@remix-run/server-runtime` <= 2.17.2, `@remix-run/react` < 2.17.3 | Path traversal, CSRF, XSS | 2.17.3+, then leave Remix 2 |

The table is a selection. Run `npm audit` on the real lockfile.

## How to Approach Tasks

1. **Identify the line** with the list above, then read the matching file in `references/versions/`.
2. **Classify** the request:
   - **Data loading** -- `references/patterns/data-loading.md`
   - **Forms / mutations** -- `references/patterns/forms.md`
   - **Migration** -- `references/patterns/migration.md`
   - **Architecture / Design** -- `references/architecture.md`
   - **Best practices** -- `references/best-practices.md`
   - **Troubleshooting** -- `references/diagnostics.md`
   - **Configuration** -- `assets/react-router.config.ts` or `assets/routes.ts`
3. **Analyze** with Web standards in mind (Request, Response, FormData, Headers). Do not add client state management for data that belongs in loaders and actions.
4. **Recommend** `<Form>` over hand-written `fetch`, loaders over `useEffect`, actions over client-side mutation.
5. **Verify** with `react-router typegen && tsc`, a production build, and a request with JavaScript disabled.

## Core Expertise (framework mode, v8 and v7)

### Route configuration

```typescript
// app/routes.ts
import { type RouteConfig, route, index, layout, prefix } from "@react-router/dev/routes";

export default [
  index("routes/home.tsx"),
  route("about", "routes/about.tsx"),
  layout("routes/_auth.tsx", [
    route("login", "routes/login.tsx"),
    route("register", "routes/register.tsx"),
  ]),
  ...prefix("products", [
    index("routes/products.index.tsx"),
    route(":id", "routes/products.$id.tsx"),
  ]),
] satisfies RouteConfig;
```

Each route owns its data, errors and code chunk. Loaders on the matched branch run in parallel. An error renders in the nearest `ErrorBoundary` and leaves parent layouts in place.

### Loaders, actions and generated types

Always use the generated `Route.*` types. They type `params`, `loaderData` and `actionData` per route.

```tsx
// app/routes/products.$id.tsx
import { Form, data, redirect } from "react-router";
import type { Route } from "./+types/products.$id";

export async function loader({ params }: Route.LoaderArgs) {
  const product = await db.find(params.id);
  if (!product) throw data("Not Found", { status: 404 });
  return { product };
}

export async function action({ request, params }: Route.ActionArgs) {
  const form = await request.formData();
  await db.rename(params.id, String(form.get("name")));
  return redirect(`/products/${params.id}`);
}

export default function ProductPage({ loaderData }: Route.ComponentProps) {
  return (
    <Form method="post">
      <input name="name" defaultValue={loaderData.product.name} />
      <button type="submit">Save</button>
    </Form>
  );
}
```

`useLoaderData<typeof loader>()` and `useActionData<typeof action>()` still work. `json()` and `defer()` were removed in React Router 7: return plain objects, and use `data()` only to set a status or headers.

### Progressive enhancement

`<Form method="post">` is a plain HTML POST without JavaScript and a fetch with it, hitting the same action. This needs `ssr: true`.

### Streaming

Return an unawaited promise from the loader and render it with `<Suspense>` and `<Await>`. No wrapper function is needed.

```tsx
export async function loader() {
  const reviews = getReviews();          // not awaited: streamed
  const product = await getProduct();    // awaited: in the first HTML
  return { product, reviews };
}

export default function Page({ loaderData }: Route.ComponentProps) {
  return (
    <Suspense fallback={<p>Loading...</p>}>
      <Await resolve={loaderData.reviews} errorElement={<p>Failed.</p>}>
        {(reviews) => <ReviewList reviews={reviews} />}
      </Await>
    </Suspense>
  );
}
```

### Middleware

Export `middleware` for server-side checks shared by a route and its children. Always on in v8; v7 needs `future.v8_middleware: true`.

```tsx
import { createContext, redirect } from "react-router";

export const userContext = createContext<User>();

const requireUser: Route.MiddlewareFunction = async ({ request, context }) => {
  const user = await getUser(request);
  if (!user) throw redirect("/login");
  context.set(userContext, user);
};
export const middleware: Route.MiddlewareFunction[] = [requireUser];
```

A parent loader never protects a child loader or action, because they run in parallel and can be requested alone. Use middleware, or check in every loader and action.

### Error boundaries

```tsx
export function ErrorBoundary({ error }: Route.ErrorBoundaryProps) {
  if (isRouteErrorResponse(error)) {
    return <h1>{error.status} {String(error.data)}</h1>;
  }
  if (error instanceof Error) return <p>{error.message}</p>;
  return <p>Unknown error</p>;
}
```

### useFetcher (mutations without navigation)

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

## Common Pitfalls

**1. Missing action export for POST forms**
`<Form method="post">` triggers the route's action. If no action is exported, you get 405 Method Not Allowed.

**2. Missing name attributes on inputs**
FormData requires `name` attributes. Unnamed inputs are not included.

**3. No redirect after successful action**
Always redirect after mutation (PRG pattern) to prevent double-submission on browser back.

**4. Parent data is not in useLoaderData**
`useLoaderData` returns the current route's data only. Use `useRouteLoaderData("routes/parent")`.

**5. Importing `defer` or `json`**
Both were removed in React Router 7. Return the object, with the slow promise unawaited.

**6. Root ErrorBoundary missing full HTML**
The root `ErrorBoundary` must render a complete `<html>` document since no layout wraps it.

**7. Stale data after mutation**
Loaders revalidate after actions, except when the action returns or throws a 4xx/5xx status. Check for a `shouldRevalidate` export or client-side caching in `clientLoader`.

**8. clientLoader.hydrate without HydrateFallback**
Setting `hydrate = true` without exporting `HydrateFallback` leaves nothing to render while it runs.

## Official Vendor Sources
Cite and fetch only these domains for Remix / React Router; anything else needs owner vetting.
- Vendor: Remix / React Router teams (`remix-run` GitHub org); SSR runtime: Node.js project
- Domains: `reactrouter.com`, `remix.run`, `github.com/remix-run`, `nodejs.org`
- Key pages: https://reactrouter.com/upgrading/v7, https://github.com/remix-run/react-router/blob/main/SECURITY.md, https://github.com/remix-run/remix/blob/main/SECURITY.md, https://reactrouter.com/explanation/sessions-and-cookies, https://nodejs.org/en/blog/release/v24.9.0

## Post-Quantum Cryptography (PQC)

As of 2026-12, loaders and actions run on whichever server adapter you deploy, and that runtime or edge decides PQC; React Router adds none. On Node 22.20+/24.9+ (bundled OpenSSL 3.5) both the listener and loader `fetch` calls offer hybrid `X25519MLKEM768`.

- Always check the adapter target: Node/Express servers inherit Node's OpenSSL or the proxy in front; edge adapters (Cloudflare, Vercel) inherit the platform's TLS, which you test rather than configure.
- Never add a client-side RSA encryption layer to `<Form>` submissions; progressive-enhancement posts travel over the same TLS connection as the page.
- Keep cookie session `secrets` long and random and rotate by prepending; cookies are signed, not encrypted, so keep secrets out of session data. Symmetric signing is not the quantum weak spot, TLS key exchange is.

Sources: https://reactrouter.com/explanation/sessions-and-cookies (fetched 2026-12-05); https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/versions/react-router-8.md` -- Current major: requirements, breaking changes from v7, 8.x features
- `references/versions/react-router-7.md` -- Remix v2 merge, v7 features, v8 future flags, Remix 2 status
- `references/versions/remix-3.md` -- The `remix` 3 framework: model, APIs, what it is not
- `references/architecture.md` -- Nested routes, data flow, adapters
- `references/best-practices.md` -- Data flow, form handling, security, deployment
- `references/diagnostics.md` -- Route errors, hydration issues, migration problems
- `references/encryption.md` -- Cookie/session signing, secrets, TLS and PQC status, sources

## Configuration References

- `assets/react-router.config.ts` -- Annotated config
- `assets/routes.ts` -- Route configuration patterns

## Pattern Guides

- `references/patterns/data-loading.md` -- Loaders, streaming, clientLoader
- `references/patterns/forms.md` -- Actions, Zod validation, progressive enhancement
- `references/patterns/migration.md` -- Remix v2 to React Router 7, then 8
