// app/routes.ts -- React Router framework mode route configuration (v7 and v8)
import {
  type RouteConfig,
  route,     // route(path, file, children?) -- adds a URL segment
  index,     // index(file) -- matches parent path exactly (no extra segment)
  layout,    // layout(file, children) -- no URL segment, wraps children in shared UI
  prefix,    // prefix(path, children) -- groups routes without a layout wrapper
} from "@react-router/dev/routes";

export default [
  // -- Index route (/) --------------------------------------------------------
  index("routes/home.tsx"),

  // -- Simple route (/about) --------------------------------------------------
  route("about", "routes/about.tsx"),

  // -- Layout route (shared auth wrapper) -------------------------------------
  // /login and /register share the _auth.tsx layout (nav, background, etc.)
  // The layout does NOT add a URL segment -- just wraps children with <Outlet />
  layout("routes/_auth.tsx", [
    route("login", "routes/login.tsx"),       // GET /login
    route("register", "routes/register.tsx"), // GET /register
  ]),

  // -- Prefix (URL grouping without layout) -----------------------------------
  // All product routes share the /products prefix
  ...prefix("products", [
    index("routes/products.index.tsx"),              // GET /products
    route(":id", "routes/products.$id.tsx"),          // GET /products/:id
    route(":id/edit", "routes/products.$id.edit.tsx"),// GET /products/:id/edit
  ]),

  // -- Catch-all (404) --------------------------------------------------------
  route("*", "routes/404.tsx"),
] satisfies RouteConfig;


// -- Alternative: File-System Convention --------------------------------------
// Needs `npm i @react-router/fs-routes`. Replaces the default export above.
// import { flatRoutes } from "@react-router/fs-routes";
// export default flatRoutes() satisfies RouteConfig;
//
// File names under app/routes/ (same convention as Remix v2):
//   _index.tsx             -> /
//   products.$id.tsx       -> /products/:id
//   _auth.login.tsx        -> /login inside the pathless layout _auth.tsx
//   ($lang).about.tsx      -> /:lang?/about
//   $.tsx                  -> splat/catch-all


// -- Alternative: Remix v1 folder convention ----------------------------------
// Needs @react-router/remix-routes-option-adapter and @remix-run/v1-route-convention.
// import { remixRoutesOptionAdapter } from "@react-router/remix-routes-option-adapter";
// import { createRoutesFromFolders } from "@remix-run/v1-route-convention";
// export default remixRoutesOptionAdapter(createRoutesFromFolders) satisfies RouteConfig;
