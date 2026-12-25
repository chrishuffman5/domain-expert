# Angular SSR and Hydration Pattern Guide

Route-level render modes, incremental hydration, and event replay for Angular SSR applications.

---

## Route-Level Render Modes

Each route independently chooses its rendering strategy. Eliminates the all-or-nothing tradeoff between SSR and SSG.

**Status:** Developer preview in v19, stable in v20+. Code below is v20+; v19 used `provideServerRouting(serverRoutes)`.

### Configuration

```typescript
// app.routes.server.ts
import { RenderMode, ServerRoute } from '@angular/ssr';

export const serverRoutes: ServerRoute[] = [
  {
    path: '',
    renderMode: RenderMode.Prerender,  // SSG -- built at deploy time
  },
  {
    path: 'blog/:slug',
    renderMode: RenderMode.Prerender,
    async getPrerenderParams() {
      const slugs = await fetchAllSlugs();
      return slugs.map(slug => ({ slug }));
    },
  },
  {
    path: 'dashboard',
    renderMode: RenderMode.Client,  // CSR -- no server render
  },
  {
    path: '**',
    renderMode: RenderMode.Server,  // SSR -- per-request
  },
];
```

### Wiring Up

```typescript
// app.config.server.ts
import { ApplicationConfig, mergeApplicationConfig } from '@angular/core';
import { provideServerRendering, withRoutes } from '@angular/ssr';
import { appConfig } from './app.config';
import { serverRoutes } from './app.routes.server';

const serverConfig: ApplicationConfig = {
  providers: [provideServerRendering(withRoutes(serverRoutes))],
};

export const config = mergeApplicationConfig(appConfig, serverConfig);
```

### Render Mode Summary

| Mode | When HTML Is Produced | Best For |
|---|---|---|
| `RenderMode.Prerender` | Build time | Static content, blogs, marketing pages |
| `RenderMode.Server` | Request time | Auth-gated, personalized, dynamic content |
| `RenderMode.Client` | Browser only | Dashboards, real-time features, post-login UIs |

### Choosing a Render Mode

- **Prerender** when content rarely changes and is not user-specific
- **Server** when content is personalized or requires authentication
- **Client** when the page is entirely interactive with no SEO need

---

## Incremental Hydration

Defers hydration of SSR-rendered content until a trigger fires. The server renders full HTML; the client selectively hydrates subtrees on demand.

**Status:** Developer preview in v19, stable in v20+, default from v22.

### Setup

```typescript
// v22: on by default
providers: [provideClientHydration()]

// v20-21: opt in
providers: [provideClientHydration(withIncrementalHydration())]

// v22: opt out (re-add event replay if wanted)
providers: [provideClientHydration(withNoIncrementalHydration(), withEventReplay())]
```

### Usage with @defer

```html
<!-- Hydrate when the block scrolls into view -->
@defer (hydrate on viewport) {
  <app-product-reviews [productId]="id" />
}

<!-- Hydrate on user interaction (click or keydown) -->
@defer (hydrate on interaction) {
  <app-comments-section />
}

<!-- Hydrate on next idle tick -->
@defer (hydrate on idle) {
  <app-recommendations />
}

<!-- Hydrate on mouse hover -->
@defer (hydrate on hover) {
  <app-tooltip-panel />
}

<!-- Hydrate after a timer -->
@defer (hydrate on timer(3000)) {
  <app-cookie-banner />
}

<!-- Hydrate when a signal/expression is truthy -->
@defer (hydrate when isLoggedIn()) {
  <app-user-dashboard />
}

<!-- Never hydrate -- stays as static HTML -->
@defer (hydrate never) {
  <app-static-footer />
}
```

### How It Works

1. During SSR, deferred blocks are rendered as full HTML with an inert marker attribute
2. The Angular runtime skips those blocks during initial hydration
3. When the trigger fires, the runtime fetches the component's JS chunk and hydrates only that subtree
4. Until hydration, the block is fully readable and indexable as static HTML

### Performance Impact

It reduces the JavaScript that has to load and execute before the page is interactive. Measure the effect on your own app.

### Available Hydration Triggers

| Trigger | Fires When |
|---|---|
| `on idle` | Browser is idle (`requestIdleCallback`) |
| `on viewport` | Element scrolls into view |
| `on interaction` | Click or keydown on the element |
| `on hover` | Mouse enters the element |
| `on timer(ms)` | After specified milliseconds |
| `when expr` | Signal/expression becomes truthy |
| `never` | Never hydrates (pure static content) |

---

## Event Replay

Captures user events before hydration finishes and replays them afterwards.

**Status:** Developer preview in v18, stable in v19+. It is enabled by incremental hydration, so v22 `provideClientHydration()` includes it. On v19-21 without incremental hydration, add `withEventReplay()`.

To run without it on v22, use `withNoIncrementalHydration()` and do not add `withEventReplay()`. There is no `withNoEventReplay()`.

---

## Complete SSR Configuration Example (v22)

```typescript
// app.config.ts
import { ApplicationConfig } from '@angular/core';
import { provideRouter, withViewTransitions } from '@angular/router';
import { provideClientHydration } from '@angular/platform-browser';
import { routes } from './app.routes';

export const appConfig: ApplicationConfig = {
  providers: [
    provideRouter(routes, withViewTransitions()),
    provideClientHydration(), // incremental hydration + event replay
  ],
};
```

Zoneless is the default and `HttpClient` needs no provider (and uses fetch). The server config is shown under Wiring Up. In v20 also add `provideZonelessChangeDetection()`; in v20-21 add `withIncrementalHydration()` and `provideHttpClient(withFetch())`.

### Deployment Settings

- `outputMode` in `angular.json`: `server` (prerender plus a Node server) or `static`.
- `security.allowedHosts` must list your host names.
- Configure `trustProxyHeaders` on `AngularNodeAppEngine` only for headers your proxy sets.
- Responses fetched during SSR are limited to 1 MB by default (`maxResponseBodySize`).
- Never use `withXhr()` with SSR.

---

## Common SSR Issues

| Issue | Solution |
|---|---|
| Hydration mismatch (server/client differ) | Use `afterNextRender()` for client-only content; check timezone-dependent formatting |
| `hydrate` trigger ignored | Check incremental hydration is enabled (default in v22) |
| Events lost before hydration | Event replay is off: see above |
| Window/document not available in SSR | Guard with `afterNextRender()` or `isPlatformBrowser()` |
| Page serialized before data arrives (zoneless) | Register custom async work with `PendingTasks` |
