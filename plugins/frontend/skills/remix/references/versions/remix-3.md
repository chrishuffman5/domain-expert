# Remix 3

Remix 3 is a new framework under the old name. It is not the successor API of Remix 2 and does not use React, React Router or Vite.

## Status

- `remix` 3.0.0 released 2026-10-01; 3.5.0 (2026-12-16) is latest as of 2026-12-25.
- 3.x is the only line of the `remix` repository with security updates. Pre-releases are not covered.
- Young and moving quickly: minor releases add features and tighten behaviour. Read the changelog before upgrading.

## Requirements

- Node 24.3.0+ or Bun 1.4.3+.
- One runtime dependency, `remix`, imported by subpath. TypeScript runs from source through `remix/node-tsx`.

## Model

| Remix 2 / React Router | Remix 3 |
|---|---|
| Route modules with `loader`/`action` | Route map in `app/routes.ts`, controllers that return a `Response` |
| React components | `remix/component`: `handle => () => JSX`, state in plain variables, `handle.update()` |
| Whole route hydrates | Server-rendered; only `clientEntry()` components hydrate |
| Vite build | `remix/assets` compiles browser source on demand |
| `<Form>`, `useFetcher`, `useNavigation` | Native `<form>` and `<a>`, enhanced by `run()`; `rmx:navigation` events; `<Frame>` |
| Nested `<Outlet />` | Layout components and frames |

## Start

```sh
npx remix new my-remix-app
cd my-remix-app
npm i
npm run dev        # port 44100
npm run typecheck
npm test
```

The template lists `typescript` and `@types/node` as `latest` in `devDependencies`; pin them. `node_modules/remix/INDEX.md` indexes the guides for the installed version. Read it before writing code.

## Routes and controllers

```ts
// app/routes.ts
import { form, get, route } from "remix/routes";

export const routes = route({
  assets: get("/assets/*path"),
  home: "/",
  subscribe: form("/subscribe"),   // GET index + POST action
});
```

```tsx
// app/actions/subscribe/controller.tsx
import { createController } from "remix/router";
import * as s from "remix/data-schema";
import * as f from "remix/data-schema/form-data";
import { email } from "remix/data-schema/checks";
import { formData } from "remix/middleware/form-data";
import { redirect } from "remix/response/redirect";

import { routes } from "../../routes.ts";

const schema = f.object({ email: f.field(s.string().pipe(email())) });

function Page() {
  return () => (
    <form method="post" action={routes.subscribe.action.href()}>
      <input name="email" type="email" />
      <button type="submit">Subscribe</button>
    </form>
  );
}

export default createController(routes.subscribe, {
  middleware: [formData()],
  actions: {
    index(context) {
      return context.render(<Page />);
    },
    action(context) {
      const result = s.parseSafe(schema, context.formData);
      if (!result.success) return context.render(<Page />, { status: 400 });
      return redirect(routes.home.href(), 303);
    },
  },
});
```

Register it in `app/router.ts` with `router.map(routes.subscribe, subscribeController)`.

## Hydration

```tsx
// app/actions/subscribe/public/counter-button.tsx
import { clientEntry, on, type Handle } from "remix/component";

export const CounterButton = clientEntry(
  import.meta.url,
  function CounterButton(handle: Handle<{ label: string }>) {
    let clicks = 0;
    return () => (
      <button mix={on("click", () => { clicks++; handle.update(); })}>
        {handle.props.label} ({clicks})
      </button>
    );
  },
);
```

- Browser code must live under a `public/` directory allowed by the asset server.
- Name the function like its export. Props must be serializable.

## Built in

Data schemas and tables (SQLite, Postgres, MySQL), sessions, cookies, auth, CSRF/CORS/COP/CSP middleware, file storage and uploads, a test runner (`remix test`), and a CLI (`remix routes`, `remix db`, `remix doctor`).

## Upgrading from 3.0 release candidates

3.0.0 moved most `remix/ui` imports to `remix/component` (also set `jsxImportSource` to `remix/component`) and `remix/ui-hmr` to `remix/component-hmr`.

## Coming from Remix 2

There is no in-place upgrade. The vendor directs Remix 2 apps to React Router. Treat a move to Remix 3 as a rewrite.

## Pitfalls

- `npm i remix` or `remix@latest` in a Remix 2 app pulls in this framework.
- The generated app does not add CSRF protection to the router. Add `csrf()` or `cop()` middleware before accepting cookie-authenticated mutations.
- Enable `trustProxy` only behind a proxy that overwrites forwarded headers.
- The production guide is still marked unfinished; verify deployment behaviour yourself.

## Sources

Fetched 2026-12-25:
- https://github.com/remix-run/remix/blob/main/README.md
- https://github.com/remix-run/remix/blob/main/SECURITY.md
- https://github.com/remix-run/remix/blob/main/packages/remix/CHANGELOG.md
- https://github.com/remix-run/remix/tree/main/packages/remix/guides
- npm registry metadata for `remix`
