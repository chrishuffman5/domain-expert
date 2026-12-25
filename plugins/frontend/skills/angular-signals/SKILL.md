---
name: angular-signals
description: "Covers Angular Signals in depth: the full reactive primitives system (signal, computed, effect, linkedSignal, resource, rxResource), signal-based component APIs (input, output, model, viewChild, viewChildren, contentChild, contentChildren), zoneless change detection and Zone.js migration, RxJS interop (toSignal, toObservable), state management patterns, Signal Forms, and signal diagnostics. Use for \"Angular signals\", \"signal()\", \"computed()\", \"effect()\", \"linkedSignal\", \"resource angular\", \"rxResource\", \"toSignal\", \"toObservable\", \"signal input\", \"signal query\", \"viewChild signal\", \"zoneless\", \"zoneless migration\", \"Zone.js removal\", \"signal forms\" questions. Do NOT use for general Angular questions (DI, routing, template syntax, RxJS) that don't involve signals -- use the `angular` skill."
license: MIT
---

# Angular Signals

This skill covers Angular's Signals system -- the reactive primitives that power modern Angular applications -- across the full signal lifecycle from v16 (developer preview) through v22 (current: 22.3.4 as of 2026-12-25), including:

- Core primitives: `signal()`, `computed()`, `effect()`, `linkedSignal()`, `resource()`/`rxResource()`/`httpResource()`
- Signal-based component APIs: `input()`, `output()`, `model()`, `viewChild()`, `viewChildren()`, `contentChild()`, `contentChildren()`
- Zoneless change detection: how it works, migration from Zone.js, hybrid strategies
- RxJS interop: `toSignal()`, `toObservable()`, bridging patterns
- State management: signal stores, service patterns, comparison with NgRx
- Signal Forms (experimental in v21, stable in v22)
- Diagnostics: common pitfalls, debugging techniques, Angular DevTools signal inspector

## How to Approach Tasks

1. **Classify** the request:
   - **Primitives / API** -- Load `references/architecture.md`
   - **Zoneless Migration** -- Load `references/migration.md`
   - **RxJS Interop** -- Load `references/migration.md` (interop section)
   - **State Management** -- Use signal store patterns in this file
   - **Troubleshooting** -- Use the diagnostics section below

2. **Identify version** -- Signal API stability varies by version:
   - v19: `linkedSignal` preview, `resource()` experimental with `request`/`loader` (end of life)
   - v20: core signal APIs stable; `request` became `params` (end of life)
   - v21 (LTS): zoneless default; resources and Signal Forms experimental
   - v22 (current): resources and Signal Forms stable; `OnPush` default

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Recommend** -- Provide signal-idiomatic solutions. Prefer `computed()` over `effect()` for derived state, `linkedSignal()` over manual reset patterns, `resource()`/`httpResource()` over effects with HTTP calls. Examples use v22 names.

## Core Primitives

### signal() -- Writable Reactive State

```typescript
import { signal } from '@angular/core';

const count = signal(0);
count();                  // read: 0
count.set(5);             // replace
count.update(n => n + 1); // derive from current
```

Custom equality suppresses unnecessary notifications:

```typescript
const user = signal<User>(
  { id: 1, name: 'Alice' },
  { equal: (a, b) => a.id === b.id }
);
```

Read-only view for service APIs:

```typescript
private _items = signal<CartItem[]>([]);
readonly items = this._items.asReadonly();
```

### computed() -- Derived Reactive State

Lazy, cached, read-only. Recalculates only when signal dependencies change.

```typescript
const firstName = signal('Jane');
const lastName = signal('Doe');
const fullName = computed(() => `${firstName()} ${lastName()}`);
```

Dependencies are tracked per execution path -- conditional reads create dynamic dependency graphs.

**When NOT to use computed():**
- Side effects needed (use `effect()`)
- Write access needed (use `linkedSignal()`)
- Depends on non-signal external state

### effect() -- Side Effects

Runs once immediately, then re-runs when signal dependencies change.

```typescript
effect(() => {
  document.body.className = theme();
});
```

Must be called in an injection context (constructor/field initializer) or with an explicit injector. Use `onCleanup` for teardown.

```typescript
effect((onCleanup) => {
  const sub = interval(1000).subscribe(() => console.log(tick()));
  onCleanup(() => sub.unsubscribe());
});
```

**Do not write signals in effects** -- use `computed()` or `linkedSignal()` for derived state. **Do not make API calls in effects** -- use `resource()`.

### linkedSignal() -- Writable Derived State (v19+)

A writable signal that auto-resets when a source signal changes.

```typescript
const country = signal('US');
const city = linkedSignal(() => getDefaultCity(country()));
// v22.1+: linkedSignal(computation, { set }) can write back to the source

city.set('Boston');    // writable override
country.set('CA');     // city resets to default for CA
```

Options object form for preserving previous values:

```typescript
const selected = linkedSignal<string[], string>({
  source: options,
  computation: (newOptions, previous) => {
    if (previous && newOptions.includes(previous.value)) return previous.value;
    return newOptions[0];
  },
});
```

### resource(), rxResource() and httpResource() -- Async Data (stable in v22)

```typescript
productResource = resource({
  params: () => this.productId(),
  loader: async ({ params: id, abortSignal }) => {
    const res = await fetch(`/api/products/${id}`, { signal: abortSignal });
    return res.json();
  },
});
```

```typescript
import { rxResource } from '@angular/core/rxjs-interop';

productResource = rxResource({
  params: () => this.productId(),
  stream: ({ params: id }) => this.http.get<Product>(`/api/products/${id}`),
});
```

```typescript
import { httpResource } from '@angular/common/http';

product = httpResource<Product>(() => `/api/products/${this.productId()}`);
```

Status values: `idle`, `loading`, `reloading`, `resolved`, `error`, `local`. `params` returning `undefined` gives `idle`. `value()` throws in `error`: check `hasValue()`. Use `resource` for reads only; send mutations with `HttpClient`.

## Signal Forms (stable in v22, experimental in v21)

The form model is a writable signal; `form()` wraps it in a field tree. Call a field to read its state.

```typescript
import { Component, signal } from '@angular/core';
import { form, FormField, FormRoot, required, email, validateHttp } from '@angular/forms/signals';

@Component({
  selector: 'app-signup',
  imports: [FormField, FormRoot],
  template: `
    <form [formRoot]="f">
      <input type="email" [formField]="f.email" />
      @if (f.email().touched()) {
        @for (error of f.email().errors(); track error) { <p>{{ error.message }}</p> }
      }
      <button type="submit" [disabled]="f().submitting()">Sign up</button>
    </form>
  `,
})
export class Signup {
  readonly model = signal({ email: '' });

  readonly f = form(
    this.model,
    (p) => {
      required(p.email, { message: 'Email is required' });
      email(p.email);
      validateHttp(p.email, {
        request: ({ value }) => `/api/check?email=${value()}`,
        onSuccess: (taken: boolean) => (taken ? { kind: 'taken', message: 'Email in use' } : undefined),
        onError: () => ({ kind: 'network', message: 'Could not check' }),
      });
    },
    {
      submission: {
        action: async (field) => {
          const res = await fetch('/api/signup', { method: 'POST', body: JSON.stringify(field().value()) });
          return res.ok ? undefined : { kind: 'server', message: 'Sign-up failed' };
        },
      },
    },
  );
}
```

- Field state: `value`, `errors()`, `getError(kind)`, `valid()`, `invalid()`, `pending()`, `touched()`, `dirty()`, `submitting()`.
- Other rules: `validate`, `validateTree`, `validateAsync`, `disabled`, `hidden`, `readonly`, `debounce`, `applyEach`, `schema`, `min`, `max`, `minLength`, `maxLength`, `pattern`.
- Arrays: change the model signal (`model.update(...)`); iterate `@for (item of f.items; track item)`.
- Without `FormRoot`, call `submit(f, action)`.
- Reactive Forms interop: `compatForm` and `SignalFormControl` from `@angular/forms/signals/compat`.
- There is no `@angular/forms/experimental`, `formGroup()`, `formField()` factory or `[signalField]`.

## Signal-Based Component APIs

### input() and input.required()

```typescript
name = input<string>('');         // optional with default
userId = input.required<string>(); // required, no default
```

Returns `InputSignal<T>` -- read-only, reactive in computed/effect.

### model() -- Two-Way Binding

```typescript
isExpanded = model(false); // ModelSignal<boolean>
```

Parent: `<app-panel [(isExpanded)]="panelOpen" />`

### output()

```typescript
searched = output<string>();
this.searched.emit(query);
```

### viewChild(), viewChildren()

```typescript
canvas = viewChild<ElementRef<HTMLCanvasElement>>('canvas');
canvasRequired = viewChild.required<ElementRef<HTMLCanvasElement>>('canvas');
items = viewChildren(ItemComponent);
```

### contentChild(), contentChildren()

```typescript
icon = contentChild(IconComponent);
tabs = contentChildren(TabComponent);
```

All signal queries update reactively and work naturally in `computed()` and `effect()`.

## State Management with Signals

### Service with Signals (Recommended)

```typescript
@Service() // v21 and earlier: @Injectable({ providedIn: 'root' })
export class CartService {
  private _items = signal<CartItem[]>([]);

  readonly items = this._items.asReadonly();
  readonly total = computed(() => this._items().reduce((sum, i) => sum + i.price * i.qty, 0));
  readonly count = computed(() => this._items().reduce((sum, i) => sum + i.qty, 0));
  readonly isEmpty = computed(() => this._items().length === 0);

  addItem(item: CartItem) {
    this._items.update(items => {
      const existing = items.find(i => i.id === item.id);
      if (existing) {
        return items.map(i => i.id === item.id ? { ...i, qty: i.qty + 1 } : i);
      }
      return [...items, { ...item, qty: 1 }];
    });
  }

  removeItem(id: string) {
    this._items.update(items => items.filter(i => i.id !== id));
  }

  clear() { this._items.set([]); }
}
```

### Comparison: Signals vs NgRx vs ComponentStore

| Concern | Signal service | NgRx SignalStore (`@ngrx/signals`) | NgRx Store |
|---|---|---|---|
| Boilerplate | Minimal | Low | High |
| Extra dependency | None | Yes | Yes |
| Best for | Local and simple shared state | Feature state with structure | App-wide event-driven state, time-travel debugging |

Match the NgRx major to Angular (22.x for Angular 22).

## Effect Patterns

### Legitimate Use Cases

| Use Case | Pattern |
|---|---|
| localStorage sync | Read signal, write to localStorage |
| Analytics tracking | Read signals, call analytics API |
| DOM manipulation | Canvas, video, third-party libraries |
| Third-party library sync | Migration pattern from Zone.js |

### Anti-Patterns

- Writing signals in effects (infinite loop risk)
- API calls in effects (use `resource()`)
- Derived state in effects (use `computed()`)

### untracked()

Read a signal without registering a dependency:

```typescript
effect(() => {
  const log = auditLog();  // tracked dependency
  const userId = untracked(() => currentUser()?.id); // not tracked
});
```

## Common Issues and Diagnostics

### Forgetting () in Templates

```html
<!-- WRONG -->
<span>{{ count }}</span>

<!-- CORRECT -->
<span>{{ count() }}</span>
```

### Writing Signals in computed()

`computed()` must be pure. Signal writes throw at runtime.

### Circular Effect Dependencies

Effects that write to signals read by other effects can create infinite loops. Angular detects some cycles and throws.

### Stale Values in Non-Reactive Context

Reading `doubled()` in a plain method captures the current value -- it is not reactive outside a reactive context (template, computed, effect).

### Memory Leaks from Manual toSignal()

With `manualCleanup: true`, `toSignal()` stays subscribed until the Observable completes. Use it only for streams that complete.

### resource() with Undefined Params

When `params` returns `undefined`, the resource is `idle` and the loader does not run. `null` is a normal value and runs it.

### Third-Party Libraries After Removing Zone.js

Callbacks that mutate plain fields do not refresh the view. Fix: write to a signal in the callback, or call `markForCheck()`.

## Version History

| Version | Signals Milestone |
|---|---|
| v16 | Developer preview: `signal()`, `computed()`, `effect()` |
| v17 | `signal()`/`computed()` stable. Signal inputs developer preview |
| v18 | Zoneless experimental |
| v19 | Signal inputs, outputs, queries, `model()` stable. `linkedSignal()` preview, `resource()` experimental |
| v20 | `effect()`, `linkedSignal()`, `toSignal()`, `toObservable()` stable. Zoneless stable in 20.2 |
| v21 | Zoneless default. Signal Forms experimental (`references/versions/21.md`) |
| v22 | Resources and Signal Forms stable, `OnPush` default (`references/versions/22.md`) |

## Official Vendor Sources
Cite and fetch only these domains for Angular Signals; anything else needs owner vetting.
- Vendor: Google Angular team
- Domains: `angular.dev`, `github.com/angular`
- Key pages: https://angular.dev/best-practices/security, https://angular.dev/guide/signals, https://angular.dev/guide/signals/resource, https://angular.dev/guide/forms/signals/overview

## Post-Quantum Cryptography (PQC)

As of 2026-12, signals are an in-memory reactivity primitive with no cryptography; PQC for a signal-driven app is decided where `HttpClient`, `resource()` and `httpResource()` requests terminate TLS (browser and SSR details are in the `angular` skill).

- Never keep secrets in signals or derive keys in `computed()` to protect data client-side; browser memory is visible to the user, and browser WebCrypto has no standardized ML-KEM/ML-DSA.
- Add each `httpResource()` URL to the PQC inventory like any other origin; it needs a hybrid-capable TLS endpoint.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Signal primitives, computed, effect, linkedSignal, resource, signal inputs/queries
- `references/encryption.md` -- Secrets in signals, token storage, where TLS/PQ is decided, actions and sources
- `references/migration.md` -- Zone.js to zoneless migration, RxJS interop patterns
- `references/versions/22.md` -- Angular 22 stability, new signal APIs, migration
- `references/versions/21.md` -- Angular 21 stability and Signal Forms naming
