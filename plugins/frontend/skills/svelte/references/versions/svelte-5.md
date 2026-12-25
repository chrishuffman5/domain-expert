# Svelte 5

## Status
- Current major. 5.0.0 released 2024-10-19; 5.63.0 (2026-12-20) is latest as of 2026-12-25.
- No Svelte 6 release exists. Docs mention Svelte 6 only for future changes.

## Features by minor
| Version | Feature | Stability |
|---|---|---|
| 5.25 | `$derived` values can be temporarily reassigned (optimistic UI) | stable |
| 5.29 | `{@attach ...}` attachments, `svelte/attachments` | stable |
| 5.36 | `await` in `<script>`, `$derived` and markup | experimental |
| 5.40 | `createContext` | stable |
| 5.42 | `fork()` | experimental (needs async) |
| 5.56 | declaration tags `{const ...}` / `{let ...}` | stable |
| 5.57 | `createContext` `has`; `Csp` types from `svelte/server` | stable |
| 5.62 | legacy features deprecated (below); `onAnimationFrame` | stable |
| 5.63 | `$state.deep`, `$derived.deep`; warning for unmuted autoplay media | stable |

## Attachments
An attachment is a function run in an effect when an element mounts; it may return a cleanup. It re-runs when state read inside it (or in the factory call) changes. Components receive attachments through spread props.

```svelte
<script lang="ts">
  import type { Attachment } from 'svelte/attachments';

  function tooltip(text: string): Attachment {
    return (el) => {
      el.setAttribute('title', text);
      return () => el.removeAttribute('title');
    };
  }
</script>

<button {@attach tooltip('Save')}>Save</button>
```

Wrap an existing action with `fromAction(action, () => arg)` from `svelte/attachments`.

## Deprecations (5.62)
| Deprecated | Use |
|---|---|
| `use:action` | `{@attach}` (`fromAction` for library actions) |
| `class:name={cond}` | `class={['a', { name: cond }]}` |
| legacy mode (`export let`, `$:`, `<slot>`) | runes and snippets |
| `on:` directives, `createEventDispatcher` | event attributes, callback props |
| `{@const}` | `{const ...}` |
| `{#await}` (only with `experimental.async`) | `await` inside `<svelte:boundary>` |
| `SvelteComponent`, `compatibility.componentApi` | `Component`, `mount` |

Deprecated features still work and emit compiler warnings. Migrate with `npx sv migrate svelte-5`, `class` or `const`.

## Async Svelte
Opt in with `compilerOptions: { experimental: { async: true } }`. The flag goes away in Svelte 6; until then behaviour can change outside a major release.
- Wrap async content in `<svelte:boundary>` with `pending` and `failed` snippets.
- UI that depends on changed state updates only when its `await` resolves. Use `$effect.pending()` for progress.
- Independent markup expressions run in parallel; sequential `await`s in `<script>` waterfall (`await_waterfall` warning).
- SSR: `await render(App)`. A boundary with `pending` renders the snippet on the server.
- Block effects run before `$effect.pre` when the flag is on.

## Sources
- https://svelte.dev/docs/svelte/await-expressions
- https://svelte.dev/docs/svelte/@attach
- https://svelte.dev/docs/svelte/legacy-overview
- https://github.com/sveltejs/svelte (packages/svelte/CHANGELOG.md)

Fetched 2026-12-25.
