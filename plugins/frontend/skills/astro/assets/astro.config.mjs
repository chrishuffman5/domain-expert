// astro.config.mjs -- Annotated Astro 7 configuration
// Checked with astro 7.5.3, @astrojs/node 11.2.2, @astrojs/react 7.1.11, @astrojs/svelte 9.1.7, Tailwind 4.3.5 (2026-12-25).
// Needs Node 22.23.4+.
import { defineConfig, envField, fontProviders, sessionDrivers } from 'astro/config';
import node from '@astrojs/node';
import react from '@astrojs/react';
import svelte from '@astrojs/svelte';
import tailwindcss from '@tailwindcss/vite';

export default defineConfig({
  // -- Site metadata ---------------------------------------------------------
  site: 'https://example.com',        // Required for sitemap, canonical URLs
  base: '/',                          // Sub-path if deploying to /sub-path/

  // -- Output mode -----------------------------------------------------------
  // 'static' (default) prerenders pages; opt out per page with
  // `export const prerender = false`. 'server' renders on demand by default.
  output: 'static',

  // -- Adapter (needed for any on-demand page, action or server island) -------
  // 'standalone' for containers; 'middleware' to mount inside Express/Fastify
  adapter: node({ mode: 'standalone' }),

  // -- Integrations -----------------------------------------------------------
  integrations: [
    // Scope JSX transforms only when two JSX frameworks are installed
    react({ include: ['**/react/**'] }),
    svelte(),
  ],

  // -- Image optimization -----------------------------------------------------
  image: {
    // Remote images are processed only from these sources
    domains: ['images.unsplash.com', 'cdn.example.com'],
    remotePatterns: [{ protocol: 'https', hostname: '**.cloudfront.net' }],
  },

  // -- Fonts API (stable since Astro 6) ---------------------------------------
  // Add <Font cssVariable="--font-inter" /> from 'astro:assets' in <head>
  fonts: [
    {
      provider: fontProviders.fontsource(), // downloads at build time
      name: 'Inter',
      cssVariable: '--font-inter',
      weights: [400, 700],
      styles: ['normal'],
      subsets: ['latin'],
    },
  ],

  // -- Type-safe environment variables ----------------------------------------
  env: {
    schema: {
      // Public: available in client and server bundles
      PUBLIC_SITE_URL:    envField.string({ context: 'client', access: 'public' }),
      PUBLIC_ANALYTICS:   envField.string({ context: 'client', access: 'public', optional: true }),

      // Server-only: not included in the client bundle
      DATABASE_URL:       envField.string({ context: 'server', access: 'secret' }),
      CMS_API_KEY:        envField.string({ context: 'server', access: 'secret' }),
      MAX_ITEMS_PER_PAGE: envField.number({ context: 'server', access: 'public', default: 20 }),
    },
  },

  // -- Security ---------------------------------------------------------------
  security: {
    // checkOrigin is on by default for on-demand pages
    // Trust X-Forwarded-Host from your proxy only for these hosts
    allowedDomains: [{ hostname: 'example.com', protocol: 'https' }],
    // Hash-based CSP. Does not support <ClientRouter /> or Shiki highlighting.
    // csp: true,
  },

  // -- Sessions ---------------------------------------------------------------
  // @astrojs/node configures a filesystem driver by itself. For several
  // instances, use a shared store. Driver options are fixed at build time.
  // session: { driver: sessionDrivers.redis({ url: process.env.REDIS_URL }), ttl: 3600 },

  // -- Markdown ---------------------------------------------------------------
  // Astro 7 renders Markdown with Sätteri. For remark/rehype plugins, install
  // @astrojs/markdown-remark and set: processor: unified({ remarkPlugins: [] })
  markdown: {
    shikiConfig: {
      theme: 'github-dark',
      wrap: true,
    },
  },

  // -- Whitespace -------------------------------------------------------------
  // Astro 7 default is 'jsx'. Use true to keep Astro 6 spacing between inline tags.
  // compressHTML: true,

  // -- Vite config passthrough ------------------------------------------------
  vite: {
    plugins: [tailwindcss()], // Tailwind 4: import "tailwindcss" in a global stylesheet
  },

  // -- Dev server -------------------------------------------------------------
  server: {
    port: 4321,
    // host: true,       // Expose to the local network only when needed
  },
});
