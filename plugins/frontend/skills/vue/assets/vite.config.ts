// Annotated vite.config.ts for Vue 3.5 on Vite 8 (checked 2026-12-25)
// Vite 8 bundles with Rolldown. Node ^20.19.0 || >=22.12.0 (create-vue projects ask for ^22.18.0 || >=24.12.0).

import { defineConfig } from "vite";
import vue from "@vitejs/plugin-vue";
import { fileURLToPath, URL } from "node:url";

export default defineConfig({
  plugins: [
    vue({
      // Reactive props destructure and defineModel need no options on Vue 3.5.
      template: {
        compilerOptions: {
          // Treat components starting with 'Ion' as custom elements (Ionic)
          // isCustomElement: (tag) => tag.startsWith('Ion'),
        },
      },
    }),
  ],

  resolve: {
    alias: {
      // @ maps to src/ -- matches tsconfig.json paths
      "@": fileURLToPath(new URL("./src", import.meta.url)),
    },
  },

  build: {
    // Leave build.target unset: the default is Vite's "Baseline Widely Available" browser set.

    // "hidden" writes source maps for an error tracker without linking them from the bundle.
    // Do not serve the .map files publicly.
    sourcemap: "hidden",

    // Vite 8: build.rolldownOptions replaces build.rollupOptions.
    // The object form of output.manualChunks is not supported.
    rolldownOptions: {
      output: {
        codeSplitting: {
          groups: [
            {
              name: "vendor-vue",
              test: /node_modules[\\/](@vue|vue|vue-router|pinia)[\\/]/,
            },
          ],
        },
      },
    },
  },

  server: {
    // Dev server port
    port: 5173,

    // Open browser automatically on dev server start
    open: true,

    // Proxy API requests to backend during development
    // Avoids CORS issues without configuring backend headers
    proxy: {
      "/api": {
        target: "http://localhost:3000",
        changeOrigin: true,
      },
    },
  },

  // CSS preprocessor options. Needs `npm i -D sass-embedded` (or sass) and src/styles/_variables.scss.
  // Delete this block if the project does not use SCSS.
  css: {
    preprocessorOptions: {
      scss: {
        // Inject global SCSS variables into every component
        additionalData: `@use "@/styles/variables" as *;\n`,
      },
    },
  },
});
