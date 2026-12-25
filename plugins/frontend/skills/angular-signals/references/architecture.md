# Angular Signals Architecture Reference

Deep reference for signal primitives, computed values, effects, linkedSignal, resource, and signal-based component APIs. Names are Angular 22 (current).

---

## 1. Signal Primitives

### What Is a Signal

A signal is a reactive value container. Reading a signal inside a reactive context (computed, effect, template) automatically registers a dependency. When the signal's value changes, all dependents are notified synchronously.

```typescript
import { signal } from '@angular/core';

const count = signal(0);
console.log(count()); // 0
count.set(5);
count.update(v => v + 1);
```

### Equality Checking

Angular uses `Object.is` by default. Custom equality functions suppress unnecessary notifications:

```typescript
const user = signal<User>(
  { id: 1, name: 'Alice' },
  { equal: (a, b) => a.id === b.id }
);
```

| Scenario | Behavior |
|---|---|
| Primitive (number, string, boolean) | `Object.is` -- efficient |
| Object/Array (default) | Reference equality only |
| Object with custom equal fn | Structural comparison |
| NaN === NaN | `Object.is` returns true -- unchanged |

### Reactive Contexts

Places Angular tracks signal reads:
- Template expressions in a signal-aware component
- `computed()` derivations
- `effect()` callbacks
- `linkedSignal()` computations and `resource()` `params` functions

Reading outside a reactive context works but does not establish a tracked dependency.

---

## 2. computed()

Derived signal whose value recalculates when dependencies change. Lazy, cached, read-only.

```typescript
const firstName = signal('Jane');
const lastName = signal('Doe');
const fullName = computed(() => `${firstName()} ${lastName()}`);
```

### Dependency Tracking

Dependencies tracked per execution path. Conditional reads create dynamic graphs:

```typescript
const display = computed(() =>
  showEmail() ? email() : 'hidden'
);
// email tracked only when showEmail() is true
```

### Computed with Equality

```typescript
const expensiveList = computed(
  () => items().filter(i => i.active),
  { equal: (a, b) => a.length === b.length && a.every((v, i) => v === b[i]) }
);
```

### Chaining

Computeds depend on other computeds. Angular builds a dependency graph. Circular dependencies throw at runtime.

```typescript
const base = signal(100);
const taxed = computed(() => base() * 1.08);
const total = computed(() => taxed() + 5.00);
```

---

## 3. effect()

Schedules a side-effecting function to run when signal dependencies change. Runs once immediately to establish dependencies.

```typescript
effect(() => {
  document.body.className = theme();
});
```

### Injection Context

Must be called in an injection context or with an explicit injector:

```typescript
effect(() => { ... }, { injector: this.injector });
```

### onCleanup

```typescript
effect((onCleanup) => {
  const sub = interval(1000).subscribe(() => console.log(tick()));
  onCleanup(() => sub.unsubscribe());
});
```

### Execution Timing

Effects run asynchronously as part of change detection: component effects before their component is checked, root effects before all components. Several synchronous writes produce one run. Use `afterRenderEffect` for work that needs the updated DOM.

### Writing Signals in Effects

Signal writes are allowed (v19+; `allowSignalWrites` is a deprecated no-op). Prefer `computed()` or `linkedSignal()`; write from an effect only to sync with something that is not derivable.

---

## 4. linkedSignal()

Writable signal that auto-resets when a source signal changes. Bridges `signal()` (writable, no auto-reset) and `computed()` (auto-updating, read-only).

### Shorthand

```typescript
const selectedTab = signal('overview');
const scrollPosition = linkedSignal({ source: selectedTab, computation: () => 0 });
// resets to 0 whenever selectedTab changes
```

### Options Object

```typescript
const selected = linkedSignal<string[], string>({
  source: options,
  computation: (newOptions, previous) => {
    if (previous && newOptions.includes(previous.value)) return previous.value;
    return newOptions[0];
  },
  equal: (a, b) => a === b
});
```

### Custom set (22.1+)

```typescript
const celsius = signal(0);
const fahrenheit = linkedSignal(() => (celsius() * 9) / 5 + 32, {
  set: (f) => celsius.set(((f - 32) * 5) / 9),
});
```

### Comparison

| | signal() | computed() | linkedSignal() |
|---|---|---|---|
| Writable | Yes | No | Yes |
| Auto-updates from source | No | Yes | Yes |
| User can override | Yes | No | Yes (until source changes) |

---

## 5. resource() and rxResource()

Async data loading with signals as the reactive layer.

Experimental in 19-21, stable in 22. In v19 `params` was `request`, and the `rxResource` `stream` was `loader`.

### resource() -- Promise-Based

```typescript
productResource = resource({
  params: () => this.productId(),
  loader: async ({ params: id, abortSignal }) => {
    const res = await fetch(`/api/products/${id}`, { signal: abortSignal });
    return res.json();
  },
});
```

Use `stream` instead of `loader` for sources that emit many values (WebSocket, SSE).

### rxResource() -- Observable-Based

```typescript
import { rxResource } from '@angular/core/rxjs-interop';

productResource = rxResource({
  params: () => this.productId(),
  stream: ({ params: id }) => this.http.get<Product>(`/api/products/${id}`),
});
```

### httpResource() -- HttpClient-Based

```typescript
import { httpResource } from '@angular/common/http';

products = httpResource<Product[]>(() => `/api/products?q=${this.query()}`, { defaultValue: [] });
readme = httpResource.text(() => '/api/readme');
```

Runs through interceptors. Returns `headers`, `statusCode` and `progress` signals in addition to the resource API. Do not use it for POST/PUT mutations.

### Resource API

```typescript
r.value()       // throws in 'error' state
r.hasValue()    // guard; narrows the type
r.status()      // ResourceStatus
r.error()       // Error | undefined
r.isLoading()
r.snapshot()    // status plus value or error
r.reload()      // load again with the current params
r.set(value)    // status -> 'local'
r.update(fn)
```

### Status Values

| Status | Meaning |
|---|---|
| `idle` | `params` returned `undefined` |
| `loading` | Loading because `params` changed |
| `reloading` | Loading because of `reload()`; previous value kept |
| `resolved` | Data available |
| `error` | Loader failed |
| `local` | Value set locally |

### Params

- Return the value the loader needs: `params: () => ({ id: this.productId(), locale: this.locale() })`.
- `undefined` means idle; `null` runs the loader.
- v22: `params: ({ chain }) => chain(userResource)?.companyId` depends on another resource and mirrors its state.

---

## 6. Signal Inputs, Outputs, and Model

### input()

```typescript
title = input<string>('Default Title');  // optional
count = input.required<number>();         // required
```

Returns `InputSignal<T>` -- read-only signal. Use in templates: `{{ title() }}`.

### input() vs @Input()

| Feature | @Input() | input() |
|---|---|---|
| Type safety | Weaker | Strong (`input.required<T>()`) |
| Reactive | No (need ngOnChanges) | Yes (it is a signal) |
| Works with computed() | No | Yes |
| Transform support | `@Input({ transform })` | `input({ transform })` |

### model() -- Two-Way Binding

```typescript
count = model(0); // ModelSignal<number>
```

Both an InputSignal (receives) and an OutputEmitterRef (emits `countChange` automatically).

Parent: `<app-counter [(count)]="parentCount" />`

### output()

```typescript
searched = output<string>();
searched.emit(query);
```

Equivalent to `@Output() EventEmitter<T>` but integrates better with signals.

---

## 7. Signal Queries

### viewChild()

```typescript
canvas = viewChild<ElementRef<HTMLCanvasElement>>('canvas');       // T | undefined
canvas2 = viewChild.required<ElementRef<HTMLCanvasElement>>('canvas'); // T (throws if missing)
```

### viewChildren()

```typescript
items = viewChildren<ItemComponent>(ItemComponent); // Signal<readonly ItemComponent[]>
```

### contentChild() and contentChildren()

```typescript
icon = contentChild(IconComponent);
children = contentChildren(ListItemComponent);
```

### Signal Queries vs Decorator Queries

| Feature | @ViewChild | viewChild() |
|---|---|---|
| Reactive in computed/effect | No | Yes |
| Required enforcement | Runtime error | `viewChild.required()` |
| Type safety | Weaker | Stronger |

Signal queries update when the view is initialized. In templates, they are always current. In code, read them after view initialization.
