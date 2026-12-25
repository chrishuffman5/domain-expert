// Vite 8 + @vitejs/plugin-react 6 + React 19 + React Compiler 1.0 (as of 2026-12-25).
//
//   npm install react@19 react-dom@19
//   npm install -D vite@8 @vitejs/plugin-react@6 @rolldown/plugin-babel @babel/core
//   npm install -D --save-exact babel-plugin-react-compiler@1.0.0
//
// plugin-react 6 transforms with Oxc and no longer bundles Babel: the old
// `react({ babel: {...} })` option was removed. The compiler runs through
// @rolldown/plugin-babel. Delete the babel() entry to build without the compiler.

import babel from "@rolldown/plugin-babel";
import react, { reactCompilerPreset } from "@vitejs/plugin-react";
import { defineConfig } from "vite";

export default defineConfig({
  plugins: [
    react(),
    babel({
      presets: [
        reactCompilerPreset({
          // "infer" (default): compile what looks like a component or hook.
          // "annotation": only functions marked "use memo" (incremental adoption).
          compilationMode: "infer",
          // React 17 or 18: set target "17" | "18" and install react-compiler-runtime.
        }),
      ],
    }),
    // Experimental alternative without Babel (native Rust port):
    //   npm install -D oxc-transform-react
    //   plugins: [react({ compiler: true })]
  ],

  resolve: {
    // Read "paths" from tsconfig.json, so aliases are declared once.
    tsconfigPaths: true,
  },

  build: {
    // The default target is "baseline-widely-available"; set build.target only
    // to support a different browser range.
    sourcemap: true, // Publishes your source. Use "hidden" to upload maps privately.
    // Manual chunking lives under build.rolldownOptions.output.codeSplitting.
  },

  server: {
    open: true,
    proxy: {
      "/api": { target: "http://localhost:3001", changeOrigin: true },
    },
  },
});
