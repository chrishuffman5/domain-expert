---
name: vue
description: "Covers Vue.js across supported versions (3.5, and the 3.6 release candidate with Vapor Mode): the Proxy-based reactivity system, virtual DOM with patch flags, Single-File Components, Composition API, composables, Pinia state management, TypeScript integration, SSR/hydration, Vue DevTools, and Vapor Mode. Use for \"Vue\", \"vue\", \"Vue.js\", \"Composition API\", \"Pinia\", \"ref\", \"reactive\", \"computed Vue\", \"defineProps\", \"defineEmits\", \"Vue 3\", \"Vapor Mode\", \"SFC\" questions."
license: MIT
---

# Vue.js

Current stable release as of 2026-12-25: **Vue 3.5.48**. **Vue 3.6 is a release candidate only** (3.6.0-rc.20, npm tag `rc`). Never call Vapor Mode or the alien-signals reactivity stable, and never put 3.6 in production advice without saying it is an RC.

This skill covers Vue 3.5 and the 3.6 RC (plus older 3.x code you will meet), including:

- Proxy-based reactivity system: `ref`, `reactive`, `computed`, `watch`, `watchEffect`, effect scheduling, dependency tracking internals
- Virtual DOM: template compilation to render functions, patch flags, static hoisting, `v-once`, `v-memo`, keyed diffing
- Single-File Components (SFCs): `<script setup>`, compiler macros (`defineProps`, `defineEmits`, `defineModel`, `defineExpose`, `defineSlots`), scoped styles (`:deep`, `:slotted`, `:global`)
- Composition API: lifecycle hooks, composable design patterns, `provide`/`inject`, `effectScope`
- Vapor Mode (3.6 RC): no-VDOM compilation, fine-grained DOM updates, alien-signals reactivity core
- Pinia state management: setup stores, `storeToRefs`, SSR hydration, DevTools integration
- TypeScript: generic components, typed props/emits/model, `InjectionKey`, vue-tsc, Vue - Official extension
- Performance: `shallowRef`/`shallowReactive`, lazy hydration strategies, computed caching, `v-memo`
- SSR and hydration: streaming, `data-allow-mismatch`, `useId()`, `ClientOnly` patterns
- Vue Router: route guards, lazy loading, nested routes, typed routes
- Toolchain (2026-12): create-vue (`npm create vue@latest`, Node `^22.18.0 || >=24.12.0`), Vite 8 (Rolldown), Vitest 5, vue-tsc 3 on TypeScript 6 (not plain 7)
- Testing: Vitest + `@vue/test-utils`, composable testing, Pinia test setup
- DevTools: component inspector, reactivity graph, Pinia timeline, performance profiling

When a question is version-specific, read the matching file under `references/versions/`. When the version is unknown, give general guidance and note where behavior differs across versions.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Performance** -- Load `references/best-practices.md` (performance section)
   - **Architecture / Design** -- Load `references/architecture.md`
   - **Composition API** -- Load `references/patterns/composition-api.md`
   - **State Management** -- Load `references/patterns/pinia.md`
   - **TypeScript** -- Load `references/patterns/typescript.md`
   - **Configuration** -- Reference `assets/tsconfig.json` or `assets/vite.config.ts`

2. **Identify version** -- Determine whether the user is on Vue 3.5, a 3.6 RC, or an older 3.x (3.4 or earlier: no reactive props destructure by default). If unclear, ask. Version matters for reactive props destructure, `useTemplateRef`, `useId`, lazy hydration, and Vapor Mode.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Vue-specific reasoning, not generic JavaScript advice. Consider the reactivity system, template compilation, component boundaries, and SFC semantics.

5. **Recommend** -- Provide actionable guidance with code examples. Prefer idiomatic Vue patterns using Composition API and `<script setup>`.

6. **Verify** -- Suggest validation steps (Vue DevTools, console warnings, test assertions).

## Core Expertise

### Reactivity System

Vue 3 uses ES Proxy for reactive state. Every reactive object is wrapped in a Proxy that intercepts `get` (track dependencies) and `set` (trigger effects).

```ts
import { ref, reactive, computed, watch, watchEffect } from 'vue'

// ref -- wraps primitives and objects; access via .value in script
const count = ref(0)
count.value++                    // triggers effects
// In template: {{ count }} -- auto-unwrapped

// reactive -- deep Proxy for plain objects
const state = reactive({ user: { name: 'Alice' }, items: [] })
state.user.name = 'Bob'         // deep tracking at every level

// computed -- lazy, cached derived value
const fullName = computed(() => `${state.user.first} ${state.user.last}`)

// watch -- explicit side effects with old/new values
watch(count, (newVal, oldVal) => { /* runs when count.value changes */ })
watch(() => state.user.name, (name) => { /* getter form for nested paths */ })

// watchEffect -- auto-tracks all reactive reads
watchEffect(() => {
  console.log(count.value)       // auto-tracked; re-runs on change
})
```

Effects are batched into a microtask queue. Multiple mutations in the same synchronous block produce one re-render. Use `nextTick()` to await DOM updates.

Vue 3.5 refactored reactivity: the Vue team reports 56% less memory use and up to 10x faster tracking for large, deeply reactive arrays. The 3.6 RC replaces the core again, based on alien-signals.

### Virtual DOM and Template Compilation

Templates compile to render functions with optimized patch flags. The compiler emits integer flags telling the runtime exactly what can change per VNode, skipping full diffing.

```ts
// Patch flags: 1=TEXT, 2=CLASS, 4=STYLE, 8=PROPS, -1=CACHED, -2=BAIL (leave optimized mode)
// Static nodes are hoisted or cached and reused across renders
```

`v-once` renders subtrees once and excludes them from future diffs. `v-memo` re-renders only when listed deps change -- critical for optimizing large `v-for` lists.

### Single-File Components

```html
<script setup lang="ts">
// Compiler macros -- no import needed
const props = defineProps<{ title: string; count?: number }>()
const emit = defineEmits<{ update: [value: string]; close: [] }>()
const modelValue = defineModel<string>()
defineExpose({ focus, reset })
</script>

<template>
  <div>{{ title }}</div>
</template>

<style scoped>
/* Scoped via data-v-xxxxxxxx attribute */
.btn { color: red; }
:deep(.child-class) { font-size: 14px; }
:slotted(p) { margin: 0; }
:global(body) { margin: 0; }
</style>
```

`<script setup>` is the standard -- everything at top level is automatically available in the template. Top-level `await` makes the component async (wrap parent in `<Suspense>`).

### Composition API

Composables are the primary reuse pattern and replace mixins. The Options API is still supported. A composable is a function using Composition API internals, conventionally prefixed with `use`.

```ts
export function useFetch<T>(url: MaybeRefOrGetter<string>) {
  const data = ref<T | null>(null)
  const error = ref<Error | null>(null)
  const loading = ref(false)

  watchEffect(async () => {
    loading.value = true
    try {
      const res = await fetch(toValue(url))
      data.value = await res.json()
    } catch (e) {
      error.value = e as Error
    } finally {
      loading.value = false
    }
  })

  return { data, error, loading }
}
```

Key principles: return refs (not raw values) so callers can destructure without losing reactivity. Accept `MaybeRefOrGetter<T>` parameters for flexibility. Clean up side effects.

### Pinia State Management

Current: **Pinia 4** (4.1.1). It is ESM only and `@vue/devtools-api` is a peer dependency: `npm i pinia @vue/devtools-api`. Vue Router is at **5** (5.7); details in `references/patterns/pinia.md` and `references/architecture.md`.

```ts
import { defineStore } from 'pinia'
import { ref, computed } from 'vue'

export const useCounterStore = defineStore('counter', () => {
  const count = ref(0)
  const doubled = computed(() => count.value * 2)
  function increment() { count.value++ }
  return { count, doubled, increment }
})

// Usage with reactive destructure
import { storeToRefs } from 'pinia'
const store = useCounterStore()
const { count, doubled } = storeToRefs(store)
const { increment } = store
```

### Vapor Mode (3.6 RC, not stable)

Opt-in compilation without a Virtual DOM. Mark an SFC with `<script setup vapor>` (or `<template vapor>` for template-only). Mount a pure Vapor app with `createVaporApp()`; to mix Vapor and VDOM components install `vaporInteropPlugin`. No Options API, `v-memo`, `app.config.globalProperties`, or `getCurrentInstance()`. Read `references/versions/3.6.md` before writing any Vapor code.

### TypeScript Integration

Vue has first-class TypeScript support via `vue-tsc` and the Vue - Official editor extension. `vue-tsc` needs the TypeScript 6 API; a plain TypeScript 7 install breaks it (see `references/patterns/typescript.md`). Generic components (`<script setup lang="ts" generic="T">`), typed injection keys (`InjectionKey<T>`), and typed template refs (`useTemplateRef<T>`) provide end-to-end type safety.

## Common Pitfalls

**1. Destructuring reactive objects loses reactivity**
`const { count } = reactive({ count: 0 })` produces a plain number. Fix: use `toRefs(state)` or prefer `ref` for composable returns.

**2. Forgetting .value in script**
`ref` requires `.value` access in JavaScript but is auto-unwrapped in templates. This is the most common beginner mistake.

**3. Deep vs shallow reactivity confusion**
`reactive` and `ref` are deep by default. For large objects replaced wholesale, use `shallowRef` to avoid deep proxy overhead.

**4. Stale closures in watch/watchEffect**
Similar to React hooks -- callbacks capture variables at creation time. Use `watch` with explicit sources rather than relying on closure scope for changing values.

**5. v-for without stable keys**
Using array index as `:key` on reorderable lists causes incorrect reconciliation. Always use stable unique identifiers.

**6. Using Options API in new projects**
Composition API with `<script setup>` is the recommended standard. Options API is supported but offers less TypeScript integration and composability.

**7. Mutating props directly**
Props are read-only in children. Use `defineEmits` or `defineModel` for parent-child communication.

**8. Watchers without cleanup**
Effects that create subscriptions, timers, or fetch calls must clean up. Use `onWatcherCleanup()` (3.5) or the `onCleanup` argument of `watch`/`watchEffect`. The value `watchEffect` returns is the stop handle, not a cleanup hook.

**9. Hydration mismatches in SSR**
`Date.now()`, `Math.random()`, and browser APIs during SSR cause mismatches. Defer client-only content to `onMounted` or use `data-allow-mismatch` (3.5).

**10. Importing defineProps/defineEmits**
These are compiler macros, not runtime functions. Never import them -- they are available automatically in `<script setup>`.

## Official Vendor Sources
Cite and fetch only these domains for Vue; anything else needs owner vetting.
- Vendor: Vue.js project; SSR runtime: Node.js project
- Domains: `vuejs.org`, `github.com/vuejs`, `nodejs.org`
- Also: `pinia.vuejs.org`, `router.vuejs.org`, `vite.dev`, `blog.vuejs.org`
- Key pages: https://vuejs.org/guide/best-practices/security.html, https://github.com/vuejs/core/blob/minor/CHANGELOG.md, https://router.vuejs.org/guide/migration/v4-to-v5.html, https://nodejs.org/en/blog/release/v24.9.0

## Post-Quantum Cryptography (PQC)

As of 2026-12, Vue runs in the browser, so a Vue SPA's transport security is the browser's TLS (the browser decides key exchange) against your static host and APIs; for SSR, see `nuxt`.

- Always inventory the API origins called through axios or `fetch` and confirm each terminates TLS on a PQC-capable stack; the browser cannot use hybrid ML-KEM with a server that does not accept it.
- Never wrap data in RSA inside a composable to "secure" it; browser WebCrypto has no standardized ML-KEM/ML-DSA, and the extra layer is quantum-breakable.
- Never judge production from the Vite dev server's HTTPS; test the deployed origin.

Sources: https://vuejs.org/guide/best-practices/security.html (fetched 2026-12-05); https://nodejs.org/en/blog/release/v24.9.0 (fetched 2026-12-05).

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Status (2026-12-25) | Reference | What's version-specific |
|---|---|---|---|
| 3.6 | Release candidate (rc.20), not stable | `references/versions/3.6.md` | Vapor Mode, alien-signals reactivity, opt-in event delegation |
| 3.5 | Current stable (3.5.48) | `references/versions/3.5.md` | Reactive Props Destructure, `useTemplateRef`, `useId`, lazy hydration, deferred Teleport, `onWatcherCleanup`, `data-allow-mismatch` |
| 2.x | End of life 2023-12-31 | none | Plan a migration to Vue 3 |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Reactivity system internals, VDOM compilation, SFC structure, Composition API lifecycle, Vapor Mode (RC), Vue Router 5. Read for "how does X work" questions.
- `references/best-practices.md` -- Composable patterns, Pinia usage, TypeScript integration, performance optimization, testing setup. Read for design and quality questions.
- `references/diagnostics.md` -- Reactivity pitfalls, template errors, hydration mismatches. Read when troubleshooting errors.
- `references/encryption.md` -- Client token/secret storage, TLS and PQC status, sources. Read for security/encryption questions.

## Configuration References

- `assets/tsconfig.json` -- Annotated TypeScript configuration for Vue 3.5 apps (TypeScript 6 API, `vue-tsc`)
- `assets/vite.config.ts` -- Annotated Vite 8 configuration with Vue plugin, path aliases, chunk groups and SCSS

## Pattern Guides

- `references/patterns/composition-api.md` -- Composable design, ref vs reactive, provide/inject, effectScope
- `references/patterns/pinia.md` -- Store patterns, Pinia 4, SSR hydration, DevTools, testing
- `references/patterns/typescript.md` -- Typed props/emits/model, generic components, injection keys
