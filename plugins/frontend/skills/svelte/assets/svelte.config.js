// Annotated svelte.config.js for SvelteKit 2 ONLY (checked with 2.70.4, 2026-12-25).
// SvelteKit 3 rejects this file: configure it in vite.config.ts (see that asset).

import adapter from "@sveltejs/adapter-auto";
import { vitePreprocess } from "@sveltejs/vite-plugin-svelte";

/** @type {import('@sveltejs/kit').Config} */
const config = {
  preprocess: [
    vitePreprocess(), // enables TypeScript, PostCSS, SCSS in .svelte files
  ],

  kit: {
    // --- Adapter ---
    // auto-detects Vercel/Netlify/Cloudflare
    // Swap for adapter-node in Docker deployments:
    //   import adapter from '@sveltejs/adapter-node';
    //   adapter: adapter({ out: 'build' }),
    //
    // For fully static sites:
    //   import adapter from '@sveltejs/adapter-static';
    //   adapter: adapter({ fallback: '200.html' }),  // fallback for SPA routes
    adapter: adapter(),

    // --- Path Aliases ---
    // $lib points at src/lib without configuration.
    alias: {
      $components: "src/components", // custom alias (deprecated in SvelteKit 3)
    },

    // --- Prerendering ---
    prerender: {
      crawl: true, // follow links to discover routes automatically
      handleHttpError: "warn", // 'warn' | 'fail' | custom function
      // entries: ['/', '/about'],  // explicit entry points (crawl discovers rest)
    },

    // --- CSRF Protection ---
    // On by default. checkOrigin is deprecated: list trusted cross-origin callers instead.
    // csrf: {
    //   trustedOrigins: ["https://payments.example.com"],
    // },

    // --- Environment Variable Prefix ---
    // env: {
    //   publicPrefix: 'PUBLIC_',   // default prefix for client-safe env vars
    // },
  },

  // --- Compiler Options ---
  compilerOptions: {
    // runes: true forces runes mode on every component, dependencies included.
    // Leave unset while any library or file still uses Svelte 4 syntax.
  },
};

export default config;
