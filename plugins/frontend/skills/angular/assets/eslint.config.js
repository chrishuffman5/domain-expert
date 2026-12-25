// Annotated ESLint Flat Config for Angular (angular-eslint 22, ESLint 9 or 10)
// File: eslint.config.js (root of workspace)
//
// Install: ng add angular-eslint@22   (match the angular-eslint major to the Angular major)
// Run: ng lint
//
// Dev dependencies added by ng add: angular-eslint, typescript-eslint, eslint, @eslint/js

// @ts-check
const eslint = require("@eslint/js");
const { defineConfig } = require("eslint/config");
const tseslint = require("typescript-eslint");
const angular = require("angular-eslint");

module.exports = defineConfig([
  // ─── GLOBAL IGNORES ──────────────────────────────────────────────────────
  {
    ignores: ["dist/", "node_modules/", ".angular/"],
  },

  // ─── TYPESCRIPT FILES ────────────────────────────────────────────────────
  {
    files: ["**/*.ts"],
    extends: [
      eslint.configs.recommended,
      tseslint.configs.recommended,
      tseslint.configs.stylistic,
      angular.configs.tsRecommended,
    ],
    processor: angular.processInlineTemplates,
    rules: {
      // ── Angular-specific rules ──────────────────────────────────────────

      // Enforce consistent component selector style
      "@angular-eslint/component-selector": [
        "error",
        {
          type: "element",
          prefix: "app", // change to your project prefix
          style: "kebab-case",
        },
      ],

      // Enforce consistent directive selector style
      "@angular-eslint/directive-selector": [
        "error",
        {
          type: "attribute",
          prefix: "app", // change to your project prefix
          style: "camelCase",
        },
      ],

      // Flag NgModule-declared (non-standalone) declarations
      "@angular-eslint/prefer-standalone": "warn",

      // Flag components that opt out of OnPush (ChangeDetectionStrategy.Eager)
      "@angular-eslint/prefer-on-push-component-change-detection": "warn",

      // Ensure components have proper lifecycle interface implementation
      "@angular-eslint/use-lifecycle-interface": "error",

      // Disallow empty lifecycle methods
      "@angular-eslint/no-empty-lifecycle-method": "error",

      // Require output() and @Output() members to be readonly
      "@angular-eslint/prefer-output-readonly": "warn",

      // ── TypeScript rules ────────────────────────────────────────────────

      // Allow empty functions (lifecycle hooks may be empty initially)
      "@typescript-eslint/no-empty-function": "off",

      // Warn on unused variables (prefix with _ to ignore intentionally)
      "@typescript-eslint/no-unused-vars": [
        "warn",
        { argsIgnorePattern: "^_", varsIgnorePattern: "^_" },
      ],

      // Allow explicit any in specific cases (prefer unknown)
      "@typescript-eslint/no-explicit-any": "warn",
    },
  },

  // ─── HTML TEMPLATES ──────────────────────────────────────────────────────
  {
    files: ["**/*.html"],
    extends: [
      angular.configs.templateRecommended,
      angular.configs.templateAccessibility,
    ],
    rules: {
      // Accessibility: require alt text on images
      "@angular-eslint/template/alt-text": "error",

      // Accessibility: interactive elements must be focusable
      "@angular-eslint/template/interactive-supports-focus": "error",

      // Accessibility: click events need keyboard counterparts
      "@angular-eslint/template/click-events-have-key-events": "warn",

      // Accessibility: require valid ARIA attributes
      "@angular-eslint/template/valid-aria": "error",

      // Require @if/@for/@switch instead of structural directives
      "@angular-eslint/template/prefer-control-flow": "warn",
    },
  }
]);
