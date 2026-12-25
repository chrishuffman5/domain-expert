# RSC Patterns Reference

Data fetching, composition patterns, "use client" placement strategy, and caching.

---

## Data Fetching in Server Components

Direct data access in render is the defining RSC capability. No `useEffect`, no client-side `fetch` for initial data.

### Direct Database Access

```tsx
import { db } from '@/lib/database';

export default async function DashboardPage() {
  const [user, stats] = await Promise.all([
    db.users.findOne({ id: currentUserId() }),
    db.analytics.getStats({ period: '30d' }),
  ]);

  return (
    <main>
      <UserHeader user={user} />
      <StatsPanel stats={stats} />
    </main>
  );
}
```

### Key Principles

- Data flows DOWN through props (no callbacks from parent to child)
- Sibling components fetch independently and in parallel
- Secret keys and connection strings never reach the client bundle
- No loading/error state boilerplate -- Suspense and error boundaries handle it

### Fetch Deduplication

Next.js memoizes identical `GET` `fetch()` calls during a single render pass, so several components calling the same URL execute one request. This is framework behavior; do not assume it elsewhere.

For custom DB clients, or outside Next.js, use `React.cache()` for request-scoped memoization:

```tsx
import { cache } from 'react';

export const getUser = cache(async (id: string) => {
  return db.users.findOne({ id });
});
// Multiple components calling getUser(id) with same id -> one DB query per request
```

---

## Composition Patterns

### Pattern 1: Data-Down (Most Common)

Server Component fetches data and passes it as props to a Client Component for interactivity.

```tsx
// Server Component: fetches and passes
export default async function ProductPage({ id }) {
  const product = await fetchProduct(id);
  return <AddToCartButton product={product} />;
}

// Client Component: receives data, handles interaction
// AddToCartButton.tsx ("use client")
export default function AddToCartButton({ product }) {
  const [added, setAdded] = useState(false);
  return <button onClick={() => setAdded(true)}>{added ? 'Added' : product.name}</button>;
}
```

### Pattern 2: Slot (Server Component as Children)

Client Component wrapper receives Server Component content via `children` prop. Allows wrapping with context, animation, or layout without making content client-side.

```tsx
// Modal.tsx ("use client")
export default function Modal({ children }) {
  const [open, setOpen] = useState(true);
  return open ? <dialog>{children}</dialog> : null;
}

// page.tsx (Server Component)
export default async function Page() {
  const data = await fetchModalData();
  return <Modal><ServerContent data={data} /></Modal>;
}
```

### Pattern 3: Donut (Server -> Client -> Server via Children)

The "donut" or "hole" pattern enables Server Components deep inside Client Component subtrees. The Client Component acts as a shell with a hole filled by Server Component children.

```tsx
// layout.tsx (Server Component)
export default function RootLayout({ children }) {
  return (
    <html><body>
      <ClientThemeProvider>
        {children} {/* Filled by Server Components from the route */}
      </ClientThemeProvider>
    </body></html>
  );
}
```

### Pattern 4: Shared Components

Components without a directive render as Server or Client based on import context:
- Imported by Server Component -> Server Component
- Imported by Client Component -> Client Component

These must satisfy both environments: no hooks, no DB access, no browser APIs. Use sparingly for pure presentational components.

### Pattern 5: Server for Expensive Computation

Offload heavy parsing, formatting, or transformation to the server:

```tsx
import { marked } from 'marked'; // NOT shipped to client

export default function MarkdownContent({ raw }) {
  const html = sanitize(marked.parse(raw) as string); // marked does not sanitize
  return <div dangerouslySetInnerHTML={{ __html: html }} />;
}
```

Libraries used only in Server Components are excluded from the client bundle.

---

## "use client" Placement Strategy

### Core Principle

Push `"use client"` as far DOWN the component tree as possible.

### Cost of "use client" Too High

- Every component in that subtree becomes a Client Component
- All code ships in the client JS bundle
- Data must be fetched client-side instead of server-side
- RSC benefits (direct DB access, zero bundle, streaming) are lost

### Audit Checklist

A component needs `"use client"` if it uses:
- `useState`, `useReducer`, `useContext`
- `useEffect`, `useLayoutEffect`, `useInsertionEffect`
- `useRef` for DOM manipulation
- Event handlers: `onClick`, `onChange`, `onSubmit`, etc.
- Browser APIs: `window`, `document`, `localStorage`
- Third-party libraries that use any of the above

### Refactoring: Extract the Interactive Leaf

```tsx
// WRONG: entire card marked "use client" for one button
// ProductCard.tsx ("use client")
export default function ProductCard({ product }) {
  const [liked, setLiked] = useState(false);
  return (
    <div>
      <img src={product.image} />
      <h2>{product.name}</h2>
      <p>{product.description}</p>
      <span>{product.price}</span>
      <button onClick={() => setLiked(!liked)}>Like</button>
    </div>
  );
}

// CORRECT: only the interactive button is a Client Component
// LikeButton.tsx ("use client")
export default function LikeButton() {
  const [liked, setLiked] = useState(false);
  return <button onClick={() => setLiked(!liked)}>Like</button>;
}

// ProductCard.tsx (Server Component)
import LikeButton from './LikeButton';
export default function ProductCard({ product }) {
  return (
    <div>
      <img src={product.image} />
      <h2>{product.name}</h2>
      <p>{product.description}</p>
      <span>{product.price}</span>
      <LikeButton />
    </div>
  );
}
```

### Common Mistake Locations

- `app/layout.tsx` -- making the root layout a Client Component cascades to every route
- `components/providers.tsx` -- Context providers often carry `"use client"` too high. Use the children slot pattern:

```tsx
// providers.tsx ("use client")
export function ThemeProvider({ children }) {
  const [theme, setTheme] = useState('light');
  return <ThemeContext value={{ theme, setTheme }}>
    {children}
  </ThemeContext>;
}

// layout.tsx (Server Component)
import { ThemeProvider } from './providers';
export default function Layout({ children }) {
  return <ThemeProvider>{children}</ThemeProvider>;
  // children are still Server Components
}
```

### Decision Tree

```
Does the component use hooks, events, or browser APIs?
  -> YES: Can you extract ONLY the interactive part?
    -> YES: Extract. Keep the rest as Server Component.
    -> NO: Add "use client" to the whole component.
  -> NO: Keep as Server Component.
```

---

## Caching and Revalidation

### RSC Payload Caching

RSC payloads can be cached at the HTTP level (CDN) or in memory. Navigation between cached routes is near-instant.

### Next.js 16 with Cache Components

Enable `cacheComponents: true` in `next.config.ts`.

```tsx
import { cacheLife, cacheTag, updateTag, revalidateTag } from 'next/cache';

async function getProducts() {
  'use cache';
  cacheLife('hours');
  cacheTag('product-list');
  return db.products.findMany();
}

export async function updateProduct(id: string, data: ProductInput) {
  'use server';
  await requireProductEditor(id);       // authorize first
  await db.products.update(id, data);
  updateTag('product-list');            // Server Actions: the next read waits for fresh data
  // revalidateTag('product-list', 'max');  // alternative: serve stale while revalidating
}
```

### Previous model (without Cache Components)

```tsx
export const revalidate = 60;                          // route segment, seconds
await fetch(url, { cache: 'force-cache' });            // opt in; fetch is not cached by default
await fetch(url, { cache: 'no-store' });               // never cache
await fetch(url, { next: { revalidate: 3600 } });      // time-based
await fetch(url, { next: { tags: ['product-list'] } }); // tag for invalidation
```

`revalidateTag` takes a second argument in Next.js 16; the single-argument form is deprecated.

### Cache Invalidation Strategy

- Tag cached data and invalidate the tag on mutation (most predictable)
- Avoid time-based for data requiring immediate consistency
- Never put user-specific data in a shared cache
