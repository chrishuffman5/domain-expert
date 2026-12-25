// react-router.config.ts -- React Router framework mode (v8; v7 differences noted)
import type { Config } from "@react-router/dev/config";

export default {
  // true (default): render on the server, hydrate in the browser.
  // false: SPA mode. No runtime server, so no server loader/action.
  //        The root route is still rendered at build time.
  ssr: true,

  // Directory holding root.tsx, routes.ts and entry files. Default: "app"
  appDirectory: "app",

  // Output directory. Default: "build"
  buildDirectory: "build",

  // Set when the app is not served from "/".
  basename: "/",

  // Extra hosts allowed to submit actions (Origin check), e.g. a proxy's public host.
  // allowedActionOrigins: ["www.example.com"],

  // v8 only: split clientLoader/clientAction/clientMiddleware/HydrateFallback into
  // separate chunks. Default true. Omit this line on v7 (future.v8_splitRouteModules).
  splitRouteModules: true,

  // Paths to render to static files at build time.
  // prerender: ["/", "/about"],

  // v7 only: adopt the v8 behaviour before upgrading. These flags do not exist in v8.
  // future: {
  //   v8_middleware: true,
  //   v8_splitRouteModules: true,
  //   v8_viteEnvironmentApi: true,
  //   v8_passThroughRequests: true,
  //   v8_trailingSlashAwareDataRequests: true,
  // },
} satisfies Config;
