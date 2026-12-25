---
name: angular
description: "Covers Angular 19 to 22: the component model (standalone default), dependency injection, change detection (Zone.js vs zoneless), routing, template syntax (built-in control flow), RxJS integration, forms (reactive, template-driven, and signal forms), build system (esbuild/Vite), and testing (Vitest). Use for \"Angular\", \"angular\", \"NgModule\", \"standalone component\", \"Angular CLI\", \"ng serve\", \"ng build\", \"RxJS Angular\", \"Angular DI\", \"dependency injection Angular\", \"change detection\", \"Zone.js\", \"zoneless\", \"Angular 19\", \"Angular 20\", \"Angular 21\", \"Angular 22\" questions. Covers signals basics; for deep signals coverage (resource(), rxResource(), signal queries/inputs, zoneless migration) use the `angular-signals` skill instead."
license: MIT
---

# Angular

This skill covers Angular 19 to 22.

**Current as of 2026-12-25: Angular 22.3.4** (CLI 22.3.2). Supported: 22 (Active until June 2027) and 21 (LTS until June 2027). 19 and 20 are end of life. Use Angular 22 idioms unless the project is older.

Coverage:

- Component model: standalone components (default since v19), decorators, view encapsulation, content projection, lifecycle hooks
- Dependency injection: hierarchical injectors, `providedIn: 'root'`, `inject()` function, `InjectionToken`, multi-providers, factory providers
- Change detection: Zone.js model (Default vs OnPush), zoneless change detection (signals-driven), `markForCheck()`, `NgZone.runOutsideAngular()`
- Routing: `provideRouter`, lazy loading (`loadComponent`/`loadChildren`), functional guards, resolvers, route-level render modes
- Template syntax: built-in control flow (`@if`, `@for`, `@switch`, `@defer`), binding forms, template reference variables, content projection, `ng-template`/`ng-container`
- RxJS integration: `HttpClient`, key operators, `async` pipe, `takeUntilDestroyed`, `toSignal`/`toObservable` interop
- Signals: `signal()`, `computed()`, `effect()`, `linkedSignal()`, `resource()`/`rxResource()`/`httpResource()`, signal inputs/outputs/queries, `model()`
- Forms: Reactive Forms (`FormGroup`/`FormControl`), template-driven (`ngModel`), typed forms, Signal Forms (stable v22)
- Build system: esbuild + Vite dev server, Angular CLI, `angular.json`, schematics, bundle analysis
- Testing: TestBed, `provideHttpClientTesting`, component harnesses, Vitest, Karma-to-Vitest migration
- SSR and hydration: route-level render modes, incremental hydration, event replay, `provideClientHydration`
- Angular DevTools: component tree, Profiler, signal inspector

When a question is version-specific, read the matching file under `references/versions/`. When the version is unknown, give general guidance and note where behavior differs across versions.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Performance** -- Load `references/best-practices.md` (performance section)
   - **Architecture / Design** -- Load `references/architecture.md`
   - **Signals** -- Use the `angular-signals` skill
   - **Forms** -- Load `references/architecture.md` (forms section) or use the `angular-signals` skill (Signal Forms)
   - **SSR / Hydration** -- Load `references/patterns/ssr-hydration.md`
   - **Standalone Migration** -- Load `references/patterns/standalone-migration.md`
   - **Configuration** -- Reference `assets/angular.json`, `assets/tsconfig.json`, or `assets/eslint.config.js`

2. **Identify version** -- Check `@angular/core` in `package.json` (19 to 22). If unclear, ask. Version matters for signal API stability, zoneless support, forms API, testing infrastructure, and SSR features.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Angular-specific reasoning, not generic TypeScript advice. Consider the DI hierarchy, change detection strategy, signal reactivity model, and component boundaries.

5. **Recommend** -- Provide actionable guidance with code examples. Prefer idiomatic Angular patterns: standalone components, `inject()` over constructor injection, signals over imperative state, `OnPush` (the default in 22).

6. **Verify** -- Suggest validation steps (Angular DevTools Profiler, bundle analysis, test assertions).

## Core Expertise

### Component Model

`standalone` defaults to `true` from v19: a component imports its dependencies directly, with no NgModule. Do not write `standalone: true` or `changeDetection: OnPush` in v22 code.

```typescript
import { Component, input } from '@angular/core';
import { RouterLink } from '@angular/router';

@Component({
  selector: 'app-user-card',
  imports: [RouterLink],
  template: `
    <div class="card">
      <h2>{{ name() }}</h2>
      <a [routerLink]="['/users', userId()]">View Profile</a>
    </div>
  `,
  // v21 and earlier: add changeDetection: ChangeDetectionStrategy.OnPush
})
export class UserCardComponent {
  name = input.required<string>();
  userId = input.required<string>();
}
```

Key decorators: `@Component` (UI building block), `@Directive` (behavior on DOM elements), `@Pipe` (template value transforms), `@Service` (v22 root services), `@Injectable` (DI-managed classes).

View encapsulation modes: `Emulated` (default, scoped CSS via attributes), `ShadowDom` (native Shadow DOM), `None` (global CSS).

Content projection via `<ng-content>` with optional `select` attribute enables flexible composition patterns (cards, dialogs, layout shells).

### Dependency Injection

Angular's hierarchical DI system is the framework's core infrastructure. The injector tree flows from platform to root to environment (lazy routes) to component to element.

```typescript
@Service() // v21 and earlier: @Injectable({ providedIn: 'root' })
export class AuthService {
  private http = inject(HttpClient);

  login(credentials: Credentials): Observable<User> {
    return this.http.post<User>('/api/login', credentials);
  }
}
```

`inject()` (preferred over constructor injection) works in constructors and field initializers. `InjectionToken` handles non-class values. Multi-providers collect multiple implementations under one token. `providedIn: 'root'` enables tree-shaking -- unused services are removed from the bundle.

### Change Detection

| Version | Default scheduling | Default component strategy |
|---|---|---|
| 19-20 | Zone.js | `Default` (check always) |
| 21 | Zoneless in new apps | `Default` |
| 22 | Zoneless | `OnPush`; opt out with `ChangeDetectionStrategy.Eager` |

Zoneless (v21+) needs no provider. In v20 add `provideZonelessChangeDetection()`. Apps that still need Zone.js use `provideZoneChangeDetection()` and keep the `zone.js` polyfill. Drive the view with signals; plain field mutation after async work does not refresh.

### Routing

```typescript
export const routes: Routes = [
  { path: '', redirectTo: 'home', pathMatch: 'full' },
  {
    path: 'home',
    loadComponent: () => import('./home/home.component').then(m => m.HomeComponent),
  },
  {
    path: 'admin',
    canActivate: [authGuard],
    loadChildren: () => import('./admin/admin.routes').then(m => m.ADMIN_ROUTES),
  },
  { path: '**', component: NotFoundComponent },
];
```

Functional guards (preferred since v14) use `inject()` for service access. `loadComponent` lazy-loads standalone components. `loadChildren` lazy-loads child route arrays. Preloading strategies (`withPreloading(PreloadAllModules)`) improve navigation speed.

### Template Syntax

Built-in control flow (v17+) replaces structural directives as the preferred approach:

```html
@if (user()) {
  <h2>{{ user().name }}</h2>
} @else {
  <app-spinner />
}

@for (item of items(); track item.id) {
  <li>{{ item.name }}</li>
} @empty {
  <li>No items found</li>
}

@defer (on viewport) {
  <app-heavy-chart />
} @placeholder {
  <div>Loading chart...</div>
}
```

`@for` requires a `track` expression (replaces `trackBy`). `@defer` blocks enable lazy loading of template sections with triggers: `on idle`, `on viewport`, `on interaction`, `on hover`, `when condition`.

### RxJS Integration

`HttpClient` returns Observables. From v21 it is injectable without `provideHttpClient()`; from v22 it uses Fetch (`withXhr()` for upload progress). The `async` pipe subscribes, triggers change detection, and unsubscribes automatically. `takeUntilDestroyed` provides cleanup tied to component lifecycle.

```typescript
export class SearchComponent {
  private destroyRef = inject(DestroyRef);
  private searchControl = new FormControl('');

  results$ = this.searchControl.valueChanges.pipe(
    debounceTime(300),
    distinctUntilChanged(),
    switchMap(term => this.searchService.search(term)),
    takeUntilDestroyed(this.destroyRef),
  );
}
```

`toSignal()` converts Observables to signals. `toObservable()` converts signals to Observables. Both are stable in v20+. For GET data in signals prefer `httpResource()` (stable in v22).

### Forms

**Reactive Forms** (preferred for complex scenarios): `FormGroup`, `FormControl`, `FormBuilder`, typed forms (v14+), `Validators`, async validators.

**Template-driven Forms**: `FormsModule`, `ngModel`, simpler but limited for complex validation.

**Signal Forms** (stable v22, experimental v21): `form(modelSignal, schema)` and the `[formField]` directive from `@angular/forms/signals`. Field state is signals; no `valueChanges` subscriptions.

### Build System

esbuild + Vite dev server (default since v17). Builder: `@angular/build:application`. v22 requires Node `^22.22.3 || ^24.15.0 || ^26` and TypeScript 6.0. Angular CLI provides generation (`ng generate`), serving (`ng serve` with HMR), building (`ng build`), testing (`ng test`), and linting (`ng lint`, after `ng add angular-eslint`). `ng test` runs Vitest (default from v21).

## Common Pitfalls

**1. Leaving `Eager` behind (v22) or missing `OnPush` (v21-)**
The v22 update adds `ChangeDetectionStrategy.Eager` to existing components. Convert state to signals and remove it. On v21 and earlier set `OnPush` explicitly.

**2. Forgetting `()` when reading signals in templates**
`{{ count }}` renders the function itself. Write `{{ count() }}`. The compiler reports uninvoked functions in interpolations (v20.2+).

**3. Subscribing without cleanup**
Subscriptions that outlive their component cause memory leaks. Use `takeUntilDestroyed`, the `async` pipe, or manual unsubscribe in `ngOnDestroy`. Signals with `toSignal()` clean up automatically.

**4. Importing entire modules instead of individual components**
Importing a barrel module that re-exports everything defeats tree-shaking. Import specific standalone components, directives, and pipes.

**5. NullInjectorError from missing providers**
Forgetting `provideRouter()` (or `provideHttpClient()` on v20 and earlier), an unregistered service, or a missing import. Check the injector hierarchy.

**6. ExpressionChangedAfterItHasBeenCheckedError**
Binding value changed after Angular's check pass. Common triggers: setting values in `ngAfterViewInit`, synchronous service mutations during CD. Solutions: move to `ngOnInit`, use `Promise.resolve().then()`, or use signals.

**7. Writing to signals inside `computed()` or `effect()`**
`computed()` must be pure -- signal writes throw at runtime. `effect()` signal writes risk infinite loops. Use `computed()` for derived state, `linkedSignal()` for writable derived state.

**8. Plain property mutations in zoneless mode**
Imperative `this.count++` does not trigger change detection without Zone.js. Use `signal()` for all reactive state.

**9. Not using `track` in `@for` blocks**
`@for` requires a `track` expression. Missing it causes a compilation error. Always track by a stable unique identifier (e.g., `item.id`).

**10. `@defer` under SSR**
Without a `hydrate` trigger the server renders only the `@placeholder`. `hydrate` triggers work with `provideClientHydration()` in v22; v20-21 also need `withIncrementalHydration()`.

## Version-Specific Guidance

| Version | Status (2026-12-25) | Reference | What's version-specific |
|---|---|---|---|
| 22 | Active (current 22.3.4) | `references/versions/22.md` | OnPush default, Signal Forms and resources stable, `@Service`, incremental hydration and Fetch by default, Aria stable, TypeScript 6 |
| 21 | LTS to June 2027 | `references/versions/21.md` | Zoneless default, Signal Forms experimental, Vitest default, HttpClient provided in root |
| 20 | End of life (November 2026) | `references/versions/20.md` | Signal APIs stable, zoneless stable in 20.2, route render modes and incremental hydration stable |
| 19 | End of life (May 2026) | `references/versions/19.md` | linkedSignal, resource (`request`/`loader`), incremental hydration preview, standalone default |

## Sibling Skill

For full signals coverage, use the `angular-signals` skill: `signal()`, `computed()`, `effect()`, `linkedSignal()`, `resource()`/`rxResource()`/`httpResource()`, signal inputs/outputs/queries, Signal Forms, zoneless migration, RxJS interop, state management patterns, diagnostics.

## Official Vendor Sources
Cite and fetch only these domains for Angular; anything else needs owner vetting.
- Vendor: Google Angular team (SSR runtime: Node.js project)
- Domains: `angular.dev`, `github.com/angular`, `nodejs.org`, `npmjs.com/package/@angular`
- Key pages: https://angular.dev/best-practices/security, https://angular.dev/cli/serve, https://angular.dev/reference/releases, https://angular.dev/reference/versions, https://angular.dev/roadmap, https://nodejs.org/en/blog/release/v22.20.0

## Post-Quantum Cryptography (PQC)

As of 2026-12, Angular has no PQC configuration: `HttpClient` in the browser uses the browser's TLS (the browser decides key exchange), and Angular SSR (`@angular/ssr` server) uses Node's: 22.20.0 bundles OpenSSL 3.5.2 and 24.9.0 bundles 3.5.3 (Angular 22 itself requires 22.22.3+ or 24.15.0+), whose default groups include hybrid `X25519MLKEM768`.

- Always run the SSR server on a Node line that bundles OpenSSL 3.5, or terminate TLS at a PQC-capable proxy; `HttpClient` calls made during SSR use the same Node TLS.
- Never RSA-encrypt credentials in an `HttpInterceptor` before sending; it is redundant over TLS and quantum-breakable.
- Verify the deployed origin with `openssl s_client -groups X25519MLKEM768 -tls1_3 -connect host:443`.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Component model, DI, change detection, modules vs standalone, routing, template syntax, RxJS, build system, forms. Read for "how does X work" questions.
- `references/best-practices.md` -- Component design patterns, state management, performance optimization, testing. Read for design and quality questions.
- `references/encryption.md` -- XSRF cookie/header, CSP, secrets in bundles, `ng serve --ssl`, SSR Node TLS, PQ status, actions and sources. Read for encryption, PQC or token-storage questions.
- `references/diagnostics.md` -- ExpressionChangedAfterItHasBeenCheckedError, NullInjectorError, template parse errors, build issues, performance debugging. Read when troubleshooting errors.

## Configuration References

- `assets/angular.json` -- Annotated workspace configuration with esbuild, SSR, HMR, and schematics defaults
- `assets/tsconfig.json` -- Annotated TypeScript configuration for Angular projects
- `assets/eslint.config.js` -- ESLint flat config for Angular with recommended rules

## Pattern Guides

- `references/patterns/signals.md` -- `signal()`, `computed()`, `effect()`, `linkedSignal()`, `resource()` patterns with examples
- `references/patterns/standalone-migration.md` -- NgModules to standalone step-by-step migration guide
- `references/patterns/ssr-hydration.md` -- Route-level render modes, incremental hydration, event replay

## Diagnostic Scripts

Ready-made build/budget audit (read-only) in `scripts/`.

- `scripts/01-build-budget-audit.sh` -- Bundle budgets, initial size, largest bundles, version health
