// next.config.ts — Annotated Next.js 16 Configuration
// Reference: https://nextjs.org/docs/app/api-reference/config/next-config-js
//
// This file demonstrates all major configuration options for Next.js 16.
// Remove or modify sections based on your project requirements.

import type { NextConfig } from "next";

const nextConfig: NextConfig = {

  // ─── Turbopack ──────────────────────────────────────────────────────────────
  // Turbopack is the default bundler in v16 for both `next dev` and `next build`.
  // Previously configured under experimental.turbopack, now a top-level key.
  // Webpack is still available with --webpack; Next.js 17 (early 2027) removes it.
  // The file system cache is on by default for dev and build. It is not a
  // `turbopack` key: opt out with experimental.turbopackFileSystemCacheForDev
  // or experimental.turbopackFileSystemCacheForBuild.
  turbopack: {
    // Custom resolve aliases (replaces webpack resolve.alias).
    // Use for shortcuts not covered by tsconfig paths.
    resolveAlias: {
      "@utils": "./src/utils",
    },

    // File transform rules (runs webpack loaders under Turbopack).
    // Needs the loader installed: npm install -D @svgr/webpack
    rules: {
      "*.svg": {
        loaders: ["@svgr/webpack"],
        as: "*.js",
      },
    },
  },

  // ─── React Compiler ─────────────────────────────────────────────────────────
  // Opt-in automatic memoization. Needs: npm install -D babel-plugin-react-compiler
  // Eliminates the need for manual useMemo/useCallback/memo() in most cases.
  // Not enabled by default — assess compatibility before enabling.
  // Works with both Server Components and Client Components.
  reactCompiler: true,

  // ─── Cache Components ────────────────────────────────────────────────────────
  // Enables the "use cache" directive for fine-grained function/component caching.
  // Replaces experimental.dynamicIO, useCache and ppr.
  // When enabled, no code is cached unless explicitly marked with "use cache", and
  // the route segment configs dynamic, revalidate, fetchCache and dynamicParams
  // are build errors. Read references/versions/16.md before enabling on an old app.
  cacheComponents: true,
  // Part of the Cache Components model (16.3+). Leaving it unset logs a warning.
  partialPrefetching: true,

  // ─── Image Optimization ──────────────────────────────────────────────────────
  // Configure allowed remote image sources for next/image.
  // v16 defaults: qualities [75], minimumCacheTTL 14400 (4 hours),
  // maximumRedirects 3, local IP sources blocked.
  images: {
    remotePatterns: [
      {
        protocol: "https",
        hostname: "cdn.example.com",
        pathname: "/images/**",
      },
      {
        protocol: "https",
        hostname: "avatars.githubusercontent.com",
      },
    ],
    // Uncomment for custom image loader (Cloudinary, Imgix, etc.)
    // loader: "custom",
    // loaderFile: "./lib/image-loader.ts",
  },

  // ─── Custom Cache Life Profiles ──────────────────────────────────────────────
  // Define named profiles used with cacheLife() inside "use cache" functions.
  // Built-in profiles: "default" | "seconds" | "minutes" | "hours" | "days" |
  // "weeks" | "max"
  // Custom profiles extend this set.
  cacheLife: {
    // Product catalog: stale for 5 minutes, revalidate at 10 minutes, expire at 24 hours
    catalog: {
      stale: 300,        // seconds the cache entry can be served stale
      revalidate: 600,   // seconds before background revalidation triggers
      expire: 86400,     // seconds before hard expiration (entry removed)
    },
    // User profile: shorter cache, quicker revalidation
    profile: {
      stale: 60,
      revalidate: 120,
      expire: 3600,
    },
  },

  // ─── Standalone Output (Self-Hosting) ────────────────────────────────────────
  // Produces .next/standalone/ with a minimal Node.js server.
  // Copy public/ and .next/static/ alongside it for deployment.
  // output: "standalone",

  // ─── Custom Cache Handler (Self-Hosting ISR) ────────────────────────────────
  // cacheHandler (singular) replaces the ISR / route / fetch cache.
  // cacheHandlers (plural) configures the "use cache" directives.
  // cacheHandler: require.resolve("./cache-handler.js"),
  // cacheMaxMemorySize: 0, // Disable in-memory cache when using external store

  // ─── ISR Expiration (Self-Hosting) ───────────────────────────────────────────
  // expireTime: 3600, // ISR pages expire after 1 hour (default: 1 year)

  // ─── Headers ─────────────────────────────────────────────────────────────────
  async headers() {
    return [
      {
        source: "/api/:path*",
        headers: [
          { key: "Cache-Control", value: "no-store" },
        ],
      },
      {
        source: "/(.*)",
        headers: [
          { key: "X-Frame-Options", value: "DENY" },
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
        ],
      },
    ];
  },

  // ─── Redirects ───────────────────────────────────────────────────────────────
  async redirects() {
    return [
      {
        source: "/old-blog/:slug",
        destination: "/blog/:slug",
        permanent: true, // 308 redirect
      },
    ];
  },

  // ─── TypeScript ──────────────────────────────────────────────────────────────
  // Fail the build on TypeScript errors (recommended for production).
  typescript: {
    ignoreBuildErrors: false,
  },

  // ─── Deployment Adapter (stable since 16.2) ─────────────────────────────────
  // adapterPath: require.resolve("./my-adapter.js"),

  // ─── Removed in v16, do NOT use ─────────────────────────────────────────────
  // eslint                     -> run ESLint or Biome yourself (no `next lint`)
  // experimental.turbopack     -> top-level turbopack
  // experimental.dynamicIO, experimental.useCache, experimental.ppr
  //                            -> cacheComponents
  // serverRuntimeConfig, publicRuntimeConfig -> environment variables
  // amp                        -> AMP removed entirely
  // Deprecated, still accepted: images.domains (use images.remotePatterns),
  // next/legacy/image (use next/image)
};

export default nextConfig;
