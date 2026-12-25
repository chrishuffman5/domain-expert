---
name: react
description: "Covers React across supported versions (18 and 19): the component model, hooks system, virtual DOM and Fiber architecture, concurrent rendering features, Context API, error boundaries, rendering environments (client, server, static), React DevTools, React Compiler, Actions, and migration strategies. Use for \"React\", \"react\", \"JSX\", \"useState\", \"useEffect\", \"hooks\", \"React component\", \"virtual DOM\", \"React 18\", \"React 19\", \"React Compiler\" questions. Covers Server Components basics; for deep RSC patterns (boundary rules, serialization, composition, Server Actions) use the `react-server-components` skill instead."
license: MIT
---

# React

This skill covers React 18 and 19.

**Current stable: React 19.3.1 (as of 2026-12-25).** 19.3.0 shipped 2026-09-09; the last 18.x release is 18.3.1 (2024-04-26). React publishes no end-of-life dates.

Topics:

- Function components, JSX compilation, pure rendering model, and composition patterns
- Hooks system: rules, core hooks, custom hooks, dependency arrays, stale closures
- Virtual DOM, reconciliation (O(n) heuristic diffing), and keys
- Fiber architecture: fiber nodes, double buffering, interruptible rendering, priority lanes
- Concurrent features: `startTransition`, `useDeferredValue`, Suspense, automatic batching
- Context API: creating/consuming context, performance implications, selectors
- Error boundaries (class-only API) and React 19 improved error reporting
- Rendering environments: client (`createRoot`), server (streaming SSR), static (`prerender`), hydration
- React Compiler 1.0 (React 17+): automatic memoization, directives, lint rules
- React 19.2/19.3: `<Activity>`, `useEffectEvent`, `<ViewTransition>`, Fragment Refs, `browser()`, Performance Tracks
- Actions (React 19): `useActionState`, `useOptimistic`, `useFormStatus`, form actions
- Server Components: RSC model, `"use client"` / `"use server"` directives, serialization, Server Actions
- Document metadata (React 19): `<title>`, `<meta>`, `<link>` hoisting, stylesheet precedence, resource preloading
- React DevTools: component tree, Profiler (flame/ranked charts), highlight updates
- State management ecosystem: Context+useReducer, Zustand, Jotai, Redux Toolkit, TanStack Query

When a question is version-specific, read the matching file under `references/versions/`. When the version is unknown, give general guidance and note where behavior differs across versions.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Performance** -- Load `references/best-practices.md` (performance section)
   - **Architecture / Design** -- Load `references/architecture.md`
   - **Data Fetching** -- Load `references/patterns/data-fetching.md`
   - **Forms** -- Load `references/patterns/forms.md`
   - **State Management** -- Load `references/patterns/state-management.md`
   - **Server Components** -- Use the `react-server-components` skill
   - **Configuration** -- Reference `assets/tsconfig.json` or `assets/vite.config.ts`

2. **Identify version** -- Determine the major and, on 19, the minor and patch. If unclear, ask. Version matters for available APIs (19.2, 19.3), Server Component security, and API shape. The Compiler also runs on 17 and 18.

   Always check the RSC patch level on any app using a framework or bundler with Server Components: require 19.0.9, 19.1.10, 19.2.9 or 19.3.1 or later (critical RCE fixed 2026-10-14). See the `react-server-components` skill.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply React-specific reasoning, not generic JavaScript advice. Consider the rendering model, hook rules, component boundaries, and concurrent behavior.

5. **Recommend** -- Provide actionable guidance with code examples. Prefer idiomatic React patterns.

6. **Verify** -- Suggest validation steps (DevTools Profiler, console warnings, test assertions).

## Core Expertise

### Component Model

Function components are the standard. A function component accepts a `props` object and returns React elements (JSX). Props are read-only. State and side effects are managed through hooks.

```tsx
function Greeting({ name, children }: { name: string; children: React.ReactNode }) {
  return (
    <div>
      <h1>Hello, {name}</h1>
      {children}
    </div>
  );
}
```

Class components are supported but only recommended for error boundaries (the only class-only API). Custom hooks replace the mixin, HOC, and render prop patterns from older React.

JSX compiles to `jsx()` calls via the automatic runtime (React 17+). No `import React` needed in every file when using `"jsx": "react-jsx"` in tsconfig.

React assumes a pure rendering model: same props + state = same output. React Compiler relies on purity; it skips code its analysis shows breaks the Rules of React, but cannot detect every violation. StrictMode double-invokes render functions in development to surface violations.

Composition over inheritance: components compose by nesting, passing components as props, or using render props. Inheritance is not a React pattern.

### Virtual DOM and Fiber

React elements are lightweight JS objects describing the UI tree. The reconciler diffs old and new trees using two heuristics: same type = update in place, different type = unmount and remount. Keys stabilize list children across reorders.

Fiber (React 16+) replaced the synchronous recursive reconciler with an incremental, interruptible engine. Each component instance is a fiber node in a linked-list tree. React maintains two fiber trees (current and work-in-progress) for double buffering. Between units of work, React can pause and handle higher-priority updates.

Priority lanes (bit flags) classify updates: Sync (discrete input), Default (normal), Transition (`startTransition`), Deferred (`useDeferredValue`), Idle (offscreen Suspense).

### Hooks System

**Rules:** Call hooks only at the top level (never in loops/conditions/nested functions). Call hooks only from function components or custom hooks. ESLint plugin `eslint-plugin-react-hooks` enforces these rules.

**Core hooks:** `useState`, `useReducer`, `useEffect`, `useLayoutEffect`, `useContext`, `useRef`, `useMemo`, `useCallback`, `useImperativeHandle`, `useDebugValue`, `useSyncExternalStore`, `useId`, `useTransition`, `useDeferredValue`.

**React 19 hooks:** `useActionState`, `useOptimistic`, `useFormStatus`, `use()`; **19.2** adds `useEffectEvent`.

Use `useEffectEvent` (19.2+) for event-like logic inside an Effect that must read the latest props or state without re-running the Effect. Call it only from Effects, never list it in dependencies, and never use it to silence the lint rule.

```tsx
const onConnected = useEffectEvent(() => showNotification('Connected', theme));
useEffect(() => {
  const connection = createConnection(roomId);
  connection.on('connected', () => onConnected());
  connection.connect();
  return () => connection.disconnect();
}, [roomId]); // theme changes do not reconnect
```

**Dependency arrays:** `useEffect`, `useMemo`, `useCallback` re-run when deps change (shallow `Object.is`). Missing deps cause stale closures -- the most common React bug.

```tsx
// Stale closure bug
useEffect(() => {
  const id = setInterval(() => setCount(count + 1), 1000); // count is stale
  return () => clearInterval(id);
}, []); // missing count dependency

// Fix: functional updater
useEffect(() => {
  const id = setInterval(() => setCount(c => c + 1), 1000);
  return () => clearInterval(id);
}, []);
```

**Custom hooks** extract reusable stateful logic into `use*` functions. They can call other hooks and compose effects.

```tsx
function useLocalStorage<T>(key: string, initialValue: T) {
  const [value, setValue] = useState<T>(() => {
    try { return JSON.parse(localStorage.getItem(key) ?? '') ?? initialValue; }
    catch { return initialValue; }
  });
  const setStoredValue = useCallback((v: T) => {
    setValue(v);
    localStorage.setItem(key, JSON.stringify(v));
  }, [key]);
  return [value, setStoredValue] as const;
}
```

### Concurrent Features (React 18+)

`createRoot` enables concurrent mode (required; `ReactDOM.render` is removed in 19).

```tsx
import { createRoot } from 'react-dom/client';
const root = createRoot(document.getElementById('root')!);
root.render(<App />);
```

`startTransition` marks updates as non-urgent (interruptible). `useTransition` adds an `isPending` flag.

```tsx
import { startTransition, useState } from 'react';

function SearchPage() {
  const [query, setQuery] = useState('');
  const [results, setResults] = useState([]);

  function handleInput(e: React.ChangeEvent<HTMLInputElement>) {
    setQuery(e.target.value);                      // urgent
    startTransition(() => {
      setResults(computeResults(e.target.value));   // non-urgent
    });
  }

  return <input value={query} onChange={handleInput} />;
}
```

`useDeferredValue` defers re-rendering of expensive children. Suspense catches promises and shows fallback UI. Automatic batching applies to all state updates regardless of origin (setTimeout, fetch, native events). `flushSync` opts out of batching.

### Activity, View Transitions, Fragment Refs

- `<Activity mode="visible" | "hidden">` (19.2) hides children with `display: none`, keeps their state, destroys their Effects and renders updates at low priority. Use it instead of `{cond && <Page />}` when state must survive or the next screen should pre-render.
- `<ViewTransition>` and `addTransitionType` (19.3, DOM only) animate updates made in Transitions, `useDeferredValue` updates and Suspense reveals. Urgent updates do not animate.
- `<Fragment ref={ref}>` (19.3) gives a `FragmentInstance` (events, focus, observers) without a wrapper element.
- `use(browser())` from `react-dom` (19.3) inside `<Suspense>` renders the fallback on the server and the component only in the browser. Prefer it to a `mounted` state set in an Effect.

### Context API

```tsx
const ThemeContext = createContext('light');

// React 18
<ThemeContext.Provider value="dark"><Page /></ThemeContext.Provider>

// React 19 (.Provider still works; a future version will deprecate it)
<ThemeContext value="dark"><Page /></ThemeContext>
```

When a Provider's value changes (new object reference), all consumers re-render. Mitigate with: split contexts, memoize values, context selectors (third-party), or external state managers.

Use context for low-frequency data (theme, locale, auth). Use external managers for frequently-updated shared state.

### Error Boundaries

Class-only API. `getDerivedStateFromError` + `componentDidCatch` catch render errors in the subtree.

```tsx
type Props = { fallback?: React.ReactNode; children: React.ReactNode };

class ErrorBoundary extends React.Component<Props, { hasError: boolean }> {
  state = { hasError: false };
  static getDerivedStateFromError() { return { hasError: true }; }
  componentDidCatch(error: unknown, info: React.ErrorInfo) { logErrorToService(error, info.componentStack); }
  render() {
    if (this.state.hasError) return this.props.fallback ?? <h2>Something went wrong.</h2>;
    return this.props.children;
  }
}

// Usage
<ErrorBoundary fallback={<ErrorPage />}>
  <CriticalFeature />
</ErrorBoundary>
```

Does not catch event handler errors, async errors outside rendering, or errors in the boundary itself. Use `react-error-boundary` library for a hooks-friendly wrapper.

### Rendering Environments

| Mode | API | Notes |
|---|---|---|
| Client | `createRoot` / `hydrateRoot` | Concurrent mode enabled |
| Streaming SSR (Node) | `renderToPipeableStream` | Streams HTML with Suspense boundaries |
| Streaming SSR (Edge) | `renderToReadableStream` | Web Streams for Deno/CF Workers/Bun |
| Static (React 19) | `prerender` / `prerenderToNodeStream` (`react-dom/static`) | Waits for all data before emitting HTML |
| Partial pre-rendering (19.2) | `prerender` + `resume` / `resumeToPipeableStream` / `resumeAndPrerender` | Abort the prerender, store `postponed`, resume later |

Streaming SSR sends the HTML shell immediately. Suspense fallbacks appear first; resolved content streams in with inline `<script>` tags.

```tsx
import { renderToPipeableStream } from 'react-dom/server';

const { pipe } = renderToPipeableStream(<App />, {
  bootstrapScripts: ['/bundle.js'],
  onShellReady() { pipe(response); },
});
```

Selective hydration (React 18+): Suspense boundaries hydrate independently; user-interacted areas are prioritized.

### Server Components (React 19)

Server Components render on the server with direct access to databases and APIs, shipping zero JavaScript to the client. Client Components (marked `"use client"`) handle interactivity.

```tsx
// Server Component (default, no directive)
export default async function UsersPage() {
  const users = await db.users.findMany();
  return <UserList users={users} />;   // Client Component
}

// Client Component
"use client";
export function UserList({ users }) {
  const [search, setSearch] = useState('');
  // ... interactive filtering
}
```

Key rules: Server Components cannot use hooks or browser APIs. Client Components cannot import Server Components (but can receive them as `children`). Props crossing the boundary must be serializable. See the `react-server-components` skill for full coverage.

### React DevTools

Component tree inspector with props/state/context. React 19.2 also adds Scheduler and Components tracks to the Chrome Performance panel (development and profiling builds). Profiler with flame chart (render duration) and ranked chart (sort by time). "Why did this render?" toggle. Highlight updates flashes borders on re-rendering components. Hooks inspector shows current values.

## Common Pitfalls

**1. Defining components inside other components**
Creates a new type reference every render, causing full remount of the child subtree. Always define components at module scope or use `useMemo` if dynamic generation is truly required.

**2. Missing cleanup in useEffect**
Effects that create subscriptions, timers, or event listeners must return a cleanup function. StrictMode double-invocation in development exposes this -- if you see double subscriptions, you have a cleanup bug.

**3. Stale closures in callbacks and effects**
Callbacks capture state/props at creation time. If dependency arrays are incomplete, the callback holds old values. Use the `react-hooks/exhaustive-deps` ESLint rule. Use functional updaters for state that changes frequently.

**4. Object/array literals in JSX props**
`<Comp style={{ color: 'red' }} />` creates a new object every render, defeating `React.memo`. Hoist stable values to module scope or `useMemo`. React Compiler handles this automatically.

**5. Unstable keys on lists**
Using array index as key on reorderable lists causes incorrect reconciliation. Use stable, unique identifiers (database IDs, slugs).

**6. Context value not memoized**
Passing `{{ theme, setTheme }}` as context value creates a new object each render, re-rendering all consumers. Wrap with `useMemo`.

**7. useEffect for derived state**
Computing values in effects that should be computed during render. Use `useMemo` for derived values, not `useEffect` + `setState` (which causes an unnecessary extra render and risks infinite loops).

**8. Multiple React instances in the bundle**
Monorepos or duplicate dependencies cause "Invalid Hook Call" errors. Libraries should list React as `peerDependency`. Configure bundler aliasing to deduplicate.

**9. Ignoring hydration mismatches**
Server/client render differences (dates, random values, locale formatting) cause hydration warnings and potential UI bugs. Use `useEffect` for client-only content, `suppressHydrationWarning` for intentional mismatches.

**10. "use client" placed too high in the tree**
Making layout or provider files Client Components cascades to the entire subtree, losing Server Component benefits. Push the directive to the smallest interactive leaf.

## Version-Specific Guidance

| Version | Reference | What's version-specific |
|---|---|---|
| 18 | `references/versions/18.md` | Concurrent rendering, Suspense, streaming SSR, automatic batching, new hooks (`useId`, `useSyncExternalStore`, `useInsertionEffect`), Strict Mode changes, migration to React 19 |
| 19 | `references/versions/19.md` | 19.0 to 19.3: Actions, new hooks, Activity, `useEffectEvent`, View Transitions, React Compiler 1.0 setup, removed APIs, security patch levels |

## Sibling Skill

For deep RSC coverage, use the `react-server-components` skill: rendering model, client/server boundary, serialization constraints, streaming, Server Actions, composition patterns, framework integration, diagnostics.

## Toolchain (as of 2026-12-25)

- Vite 8.4 with `@vitejs/plugin-react` 6.4. The plugin no longer bundles Babel; run React Compiler 1.0 through `@rolldown/plugin-babel` with `reactCompilerPreset()` (see `assets/vite.config.ts`). Its `compiler: true` option (Rust port) is experimental.
- Lint with `eslint-plugin-react-hooks` 7: `reactHooks.configs.flat.recommended` or `.flat['recommended-latest']`. It replaces `eslint-plugin-react-compiler`.
- TypeScript 7.1 type-checks React with `@types/react` 19. `typescript-eslint` 8.77 accepts only TypeScript below 6.1: stay on 6.0 where you need type-aware linting.
- State: TanStack Query 5, Zustand 5, Jotai 3 (ESM only, React 18+, Node 22.12+).

## Official Vendor Sources
Cite and fetch only these domains for React; anything else needs owner vetting.
- Vendor: Meta / React team; runtime for SSR: Node.js
- Domains: `react.dev`, `github.com/facebook`, `github.com/vitejs`, `vite.dev`, `github.com/pmndrs`, `nodejs.org`
- Key pages: https://react.dev/blog/2026/09/09/react-19-3, https://react.dev/blog/2025/10/01/react-19-2, https://react.dev/learn/react-compiler/installation, https://github.com/facebook/react/security/advisories, https://react.dev/reference/rsc/use-server, https://react.dev/reference/react/experimental_taintUniqueValue

## Post-Quantum Cryptography (PQC)

As of 2026-12, React performs no key exchange of its own: a React SPA is protected by whatever TLS the browser negotiates with your static host and API origins. The browser decides; hybrid `X25519MLKEM768` is used only where the server offers it (current browser support is a browser-vendor fact, not stated by React; see the `nextjs` skill for Vercel's documented browser minimums).

- Always check each origin the bundle calls (static host, API, auth provider, analytics); the browser can only use hybrid ML-KEM where the server accepts it.
- Never ship RSA "encryption" of passwords or tokens in components (JSEncrypt, `crypto.subtle.encrypt` with RSA-OAEP): TLS already protects them, and the extra layer is quantum-breakable.
- Never assume `window.crypto.subtle` can do ML-KEM/ML-DSA; no cross-browser PQC WebCrypto standard is available yet [UNVERIFIED].
- Verify in the browser's DevTools Security panel for the page and its API requests: the key exchange should read `X25519MLKEM768`.

Last verified 2026-12-05. Sources: https://react.dev/reference/rsc/use-server; https://nodejs.org/en/blog/release/v22.20.0 (Node SSR). Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Component model, virtual DOM, Fiber, hooks, concurrent features, Context, error boundaries, rendering environments. Read for "how does X work" questions.
- `references/best-practices.md` -- Component patterns, performance optimization, accessibility, testing. Read for design and quality questions.
- `references/diagnostics.md` -- Hydration errors, performance debugging, build/runtime issues. Read when troubleshooting errors.
- `references/encryption.md` -- Client-side secret/token storage, env-var exposure, dev/SSR TLS, post-quantum status, actions and sources. Read for encryption, secrets or PQC questions.

## Configuration References

- `assets/tsconfig.json` -- Annotated TypeScript configuration for React 19 projects
- `assets/vite.config.ts` -- Annotated Vite 8 configuration with React plugin and Compiler integration

## Pattern Guides

- `references/patterns/data-fetching.md` -- Suspense, `use()`, TanStack Query, SWR patterns
- `references/patterns/forms.md` -- Actions, `useActionState`, `useOptimistic`, `useFormStatus`
- `references/patterns/state-management.md` -- Context+useReducer, Zustand, Jotai, Redux Toolkit, TanStack Query comparison

## Diagnostic Scripts

Ready-made build/dependency audit (read-only) in `scripts/`.

- `scripts/01-bundle-and-deps-audit.sh` -- Production build size, largest chunks, dependency vulns
