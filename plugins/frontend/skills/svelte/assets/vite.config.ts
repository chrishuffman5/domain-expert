// Annotated vite.config.ts for SvelteKit 3 (checked with 3.7.0, Svelte 5.63, Vite 8.4, Vitest 5.1; 2026-12-25).
// SvelteKit 3 takes all configuration here. A svelte.config.js file makes the build fail.
// SvelteKit 2 projects: see svelte.config.js in this folder.

import adapter from "@sveltejs/adapter-auto";
import { sveltekit } from "@sveltejs/kit/vite";
import { svelteTesting } from "@testing-library/svelte/vite";
import { defineConfig } from "vitest/config";

export default defineConfig({
  plugins: [
    sveltekit({
      // --- Adapter ---
      // adapter-auto picks Vercel, Netlify or Cloudflare. It takes no options,
      // so install the specific adapter once you know the target:
      //   adapter-node:   adapter({ out: 'build', precompress: true })
      //   adapter-static: adapter({ fallback: '200.html' })  // fallback only for SPA mode
      adapter: adapter(),

      // --- Public origin ---
      // Set when the request headers do not give the public origin (reverse proxy).
      // paths: { origin: 'https://example.com' },

      // --- CSRF ---
      // Protection is always on. List only the cross-origin callers you trust.
      // csrf: { trustedOrigins: ['https://payments.example.com'] },

      // --- Prerendering ---
      prerender: {
        handleHttpError: "fail", // 'fail' | 'warn' | 'ignore' | custom function
      },

      // --- Experimental: remote functions and await in components ---
      // Not covered by semver. Enable only if the app accepts breaking changes in minors.
      // compilerOptions: { experimental: { async: true } },
      // experimental: { remoteFunctions: true },
    }),
    svelteTesting(), // resolves Svelte's browser build under Vitest and cleans up after each test
  ],

  server: {
    port: 5173,
    // host: true, // expose on the LAN only when you need it
    proxy: {
      "/api/external": {
        target: "https://api.example.com",
        changeOrigin: true,
        rewrite: (path) => path.replace(/^\/api\/external/, ""),
      },
    },
  },

  // --- Vitest ---
  test: {
    include: ["src/**/*.{test,spec}.{js,ts}"],
    environment: "jsdom",
    setupFiles: ["./src/test/setup.ts"], // import '@testing-library/jest-dom/vitest';
  },
});
