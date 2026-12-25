// Annotated nuxt.config.ts for Nuxt 4 (checked 2026-12-25 on Nuxt 4.7.1, Nitro 2)
// Node ^22.22.3 || ^24.15.0 || >=26.0.0
//
// Module install: npm i @nuxt/ui @nuxt/image @pinia/nuxt pinia @vue/devtools-api @nuxtjs/i18n
// @nuxt/ui also needs app/assets/css/main.css containing:
//   @import "tailwindcss";
//   @import "@nuxt/ui";

export default defineNuxtConfig({
  // Pins date-dependent behavior of Nitro presets and modules. Set it to the day you
  // create or deliberately upgrade the project; do not bump it blindly.
  compatibilityDate: "2026-12-25",

  // Nuxt 4 defaults: srcDir "app/", serverDir "server/", shared code in "shared/".
  // Nuxt 3 is end of life: no future.compatibilityVersion: 4 flag is needed on Nuxt 4.

  ssr: true, // false = SPA mode (client-only rendering)

  // --- Hybrid Rendering per Route ---
  routeRules: {
    "/": { prerender: true }, // built at build time
    // isr is CDN caching on platforms that support it (Vercel, Netlify);
    // use swr for server-side stale-while-revalidate elsewhere.
    "/blog/**": { swr: 3600 },
    "/admin/**": { headers: { "X-Frame-Options": "DENY" } },
    "/account/**": { ssr: false }, // SPA (client-only)
  },

  // --- Modules ---
  // Order matters: modules are loaded sequentially.
  // @nuxt/content can be added too; it needs better-sqlite3 or a configured native connector.
  modules: ["@nuxt/ui", "@nuxt/image", "@pinia/nuxt", "@nuxtjs/i18n"],

  css: ["~/assets/css/main.css"],

  i18n: {
    defaultLocale: "en",
    locales: [{ code: "en", language: "en-US" }],
  },

  // --- Auto-Imports ---
  // composables/ and utils/ are scanned by default (top level only);
  // @pinia/nuxt already scans app/stores/.
  // imports: { dirs: ["composables/**"] },

  // --- Runtime Config ---
  // Keep defaults empty. process.env here is read at BUILD time and baked into the output.
  // At runtime set NUXT_DATABASE_URL, NUXT_JWT_SECRET, NUXT_PUBLIC_API_BASE.
  // Nuxt 4.7+ also accepts a Standard Schema (e.g. zod) as a value to validate it at startup.
  runtimeConfig: {
    databaseUrl: "", // server-only
    jwtSecret: "", // server-only
    public: {
      // sent to the browser: never put secrets here
      apiBase: "/api",
      appTitle: "My App",
    },
  },

  // --- Nitro Server Engine (Nitro 2 unless you add the "nitro" package) ---
  nitro: {
    // Leave preset unset so hosting platforms are auto-detected.
    // Force one with NITRO_PRESET (node-server, cloudflare_module, vercel, netlify, ...).

    // Pre-compress public assets (gzip and brotli)
    compressPublicAssets: true,

    // Storage config is also fixed at build time. For a Redis URL that differs per
    // environment, mount the driver in a server plugin instead (and npm i ioredis):
    // storage: { cache: { driver: "redis", url: "redis://localhost:6379" } },
  },

  // --- TypeScript ---
  typescript: {
    strict: true, // default
    typeCheck: false, // true, "build" or "dev" (needs vue-tsc and typescript 6)
  },

  // --- DevTools ---
  devtools: { enabled: true },

  // --- App Metadata ---
  app: {
    head: {
      title: "My App",
      htmlAttrs: { lang: "en" },
    },
    // Page and layout transitions
    pageTransition: { name: "page", mode: "out-in" },
    layoutTransition: { name: "layout", mode: "out-in" },
  },
});
