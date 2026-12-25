---
name: htmx
description: "Covers htmx 4 and 2.x: the hypermedia-driven architecture (HATEOAS), HTML-over-the-wire, hx-get/hx-post/hx-put/hx-patch/hx-delete, hx-trigger modifiers, hx-target, hx-swap strategies including morphing, out-of-band swaps and hx-partial, attribute inheritance, hx-boost, request/response headers, events, extensions (SSE, WebSocket, preload, response handling), 2.x to 4 migration, CSRF, backend integration (Django, Flask, Rails, ASP.NET, Go, FastAPI), and diagnostics. Use for \"HTMX\", \"htmx\", \"hx-get\", \"hx-post\", \"hx-swap\", \"hx-trigger\", \"hx-target\", \"HTML over the wire\", \"HATEOAS\", \"hx-boost\", \"htmx extension\" questions."
license: MIT
---

# htmx

htmx extends HTML: any element can issue any HTTP request on any event and swap the returned HTML into any target. The server holds application state and returns HTML. There is no build step; the script has no dependencies.

## Versions (as of 2026-12-25)

| Line | Latest | npm tag | Status |
|---|---|---|---|
| 4.x | 4.0.2 (2026-11-18) | `next` | Current. The website documents it. Becomes `latest` in early 2027 |
| 2.x | 2.0.11 (2026-09-22) | `latest` | Supported; the project says indefinitely |
| 1.x | 1.9.12 | | 1.9.x still gets security fixes; needed only for IE |

The vendor keeps 2.x as `latest` so that unversioned CDN URLs do not force-upgrade anyone. Consequences:

- `npm i htmx.org` installs 2.x. Use `htmx.org@next` or `htmx.org@4.0.2` for 4.
- Always pin an exact version in script URLs. An unversioned URL will jump to 4 in 2027.
- **Identify the version before answering.** Much 2.x markup behaves differently on 4 without raising an error.

This file shows htmx 4. Lines marked **2.x** show the older behaviour. New projects: use 4. Working 2.x apps: no need to upgrade.

```html
<!-- htmx 4 -->
<script src="https://cdn.jsdelivr.net/npm/htmx.org@4.0.2/dist/htmx.min.js"
        integrity="sha384-6NzMyCdh08UZ4b4M17SJJKQLdDijx4z2IqqKLKD0Q/PzCFQLpFuk3konY0WgqbTy" crossorigin="anonymous"></script>
<!-- htmx 2.x -->
<script src="https://cdn.jsdelivr.net/npm/htmx.org@2.0.11/dist/htmx.min.js"
        integrity="sha384-2OatzQy1H+Zd/IIrjr1TcuDGqLXeHhbooAyJY1KdQMKnr4LZ22k31GBLdYKHmVjg" crossorigin="anonymous"></script>
```

## What differs most between 4 and 2.x

| Topic | htmx 4 | htmx 2.x |
|---|---|---|
| Inheritance | Explicit: `hx-target:inherited` | Implicit |
| 4xx/5xx responses | Swapped | Not swapped |
| `hx-delete` | Does not send the enclosing form | Sends it as query parameters |
| Events | `htmx:after:swap` | `htmx:afterSwap` |
| Extensions | Include the script; no `hx-ext` | Script plus `hx-ext` |
| Transport | `fetch()`, 60s default timeout | `XMLHttpRequest`, no timeout |
| Cross-origin | `htmx.config.mode` = `same-origin` | `htmx.config.selfRequestsOnly` = `true` |
| History | Refetches from the server | Snapshots in `sessionStorage` |

## How to Approach Tasks

1. **Find the version** (script tag, `package.json`, `htmx.version` in the console), then read `references/versions/4.md` or `2.md`.
2. **Classify** the request:
   - **Swap/targeting/attributes** -- `references/architecture.md`
   - **Backend integration** -- `references/patterns/backend-integration.md`
   - **Progressive enhancement** -- `references/patterns/progressive-enhancement.md`
   - **Swap strategy selection** -- `references/patterns/swap-strategies.md`
   - **Debugging** -- `references/diagnostics.md`
   - **Design / security** -- `references/best-practices.md`
3. **Ask for the backend** when the answer depends on it.
4. **Prefer hypermedia solutions.** Do not propose JSON APIs or client-side state where an HTML fragment does the job.
5. **Verify** in the browser Network tab, and with `htmx.config.logAll = true` (**2.x:** `htmx.logAll()`).

## Core Expertise

### Requests and triggers

```html
<button hx-post="/clicked" hx-swap="outerHTML">Click me</button>
<input name="q" hx-get="/search" hx-trigger="input changed delay:300ms" hx-target="#results">
```

Default trigger: `change` for inputs, textareas and selects, `submit` for forms, `click` otherwise.

```html
hx-trigger="click once"
hx-trigger="click throttle:2s"
hx-trigger="load delay:1s"
hx-trigger="revealed"                 <!-- once, when it enters the viewport -->
hx-trigger="intersect threshold:0.5"
hx-trigger="every 5s"
hx-trigger="keyup from:'closest form'"   <!-- 2.x: from:closest form -->
```

`queue:` is not a trigger modifier in 4; use `hx-sync="this:queue all"`.

### Targets and swaps

```html
hx-target="#result" | "this" | "closest tr" | "find .child" | "next .x" | "previous .x"
hx-swap="innerHTML | outerHTML | beforebegin | afterbegin | beforeend | afterend | delete | none"
```

4 adds `innerMorph`, `outerMorph`, `textContent` and the aliases `before`, `prepend`, `append`, `after`. **2.x:** morphing needs the Idiomorph extension. Common modifiers: `swap:500ms`, `settle:300ms`, `scroll:top`, `show:top`, `transition:true`.

### Inheritance

```html
<!-- htmx 4 -->
<div hx-target:inherited="#list" hx-confirm:inherited="Sure?">
  <button hx-delete="/items/1">Delete</button>
</div>
<!-- 2.x: the same without :inherited -->
```

A CSRF token in `hx-headers` on `<body>` reaches children on 4 only with `hx-headers:inherited`.

### Multiple targets

```html
<!-- response body -->
<li>New item</li>
<span id="count" hx-swap-oob="true">43 items</span>
<hx-partial hx-target="#toasts" hx-swap="beforeend"><p>Saved</p></hx-partial>
```

`<hx-partial>` works on 4 and on 2.0.11+. In 4 the main content swaps before OOB elements; in 2.x OOB swaps first.

### hx-boost

```html
<body hx-boost:inherited="true">   <!-- 2.x: hx-boost="true" -->
  <a href="/about">About</a>
  <form method="post" action="/save">...</form>
</body>
```

On 4, plain `hx-boost="true"` on a container boosts nothing inside it.

### Headers

| Sent by htmx 4 | Note |
|---|---|
| `HX-Request`, `HX-Current-URL`, `HX-Boosted` | As in 2.x |
| `HX-Source`, `HX-Target` | `tag#id` format. **2.x:** `HX-Trigger`, `HX-Trigger-Name`, and `HX-Target` as bare ID |
| `HX-Request-Type` | `full` (body target or `hx-select`) or `partial` |

Response headers: `HX-Trigger`, `HX-Location`, `HX-Redirect`, `HX-Refresh`, `HX-Retarget`, `HX-Reswap`, `HX-Reselect`, `HX-Push-Url`, `HX-Replace-Url`. **2.x** also has `HX-Trigger-After-Swap` and `-After-Settle`.

204 and 304 never swap, in either line.

### CSS lifecycle classes

`htmx-request` (in flight), `htmx-swapping` (old content), `htmx-settling` and `htmx-added` (new content).

## Common Pitfalls

**1. Inherited attribute ignored on 4** -- add `:inherited`.

**2. Error page swapped into the target on 4** -- design 4xx/5xx fragments, or use `hx-status:5xx="swap:none"`.

**3. 422 validation errors never appear on 2.x** -- allow the code in `responseHandling`, or use the `response-targets` extension.

**4. Row stays after delete** -- a 204 skips the swap, including `hx-swap="delete"`. Return 200 with an empty body.

**5. innerHTML vs outerHTML mismatch** -- returning the wrapper with `innerHTML` nests a duplicate ID.

**6. OOB ID mismatch** -- the element is not updated; htmx only reports it through events and the console.

**7. Cross-origin request blocked** -- set `htmx.config.mode = "cors"` (**2.x:** `selfRequestsOnly = false`), configure CORS, and limit origins with CSP `connect-src`.

**8. Third-party widgets after a swap** -- initialise them in `htmx.onLoad(...)`.

**9. Cached fragment served as a page** -- when one URL returns both, send `Vary: HX-Request`.

**10. JSON response** -- htmx inserts it as text. Return HTML.

## Official Vendor Sources
Cite and fetch only these domains for htmx; anything else needs owner vetting.
- Vendor: htmx project (Big Sky Software)
- Domains: `htmx.org`, `github.com/bigskysoftware`
- Key pages: https://htmx.org/docs/, https://htmx.org/docs/whats-new-in-htmx-4, https://htmx.org/reference/, https://github.com/bigskysoftware/htmx/blob/master/SECURITY.md

## Post-Quantum Cryptography (PQC)

As of 2026-12, htmx issues ordinary browser requests to your server, so its PQC posture is the browser's (the browser decides its side) plus whatever backend or proxy terminates TLS for the hypermedia endpoints.

- Always include every origin `hx-get`/`hx-post` reach, plus SSE and WebSocket extension endpoints (`wss://` uses the same TLS handshake), in the check.
- Put PQC work in the backend runtime or reverse proxy (see `nginx`); there is nothing to configure in htmx.
- Never add RSA encryption of fields in request event handlers; TLS already covers the request.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/versions/4.md` -- htmx 4: breaking changes, renames, new features, migration
- `references/versions/2.md` -- htmx 2.x: status, defaults, extensions, 1.x changes
- `references/architecture.md` -- Attributes, swaps, request/response model, extensions
- `references/best-practices.md` -- Progressive enhancement, backend integration, security
- `references/encryption.md` -- History storage, CSRF headers, origin limits, TLS/PQ ownership
- `references/diagnostics.md` -- Request debugging, swap issues, extensions

## Pattern Guides

- `references/patterns/swap-strategies.md` -- Swap choice, morphing, infinite scroll, delete, OOB
- `references/patterns/backend-integration.md` -- Django, Flask, Rails, ASP.NET, Go, FastAPI
- `references/patterns/progressive-enhancement.md` -- hx-boost, graceful degradation
