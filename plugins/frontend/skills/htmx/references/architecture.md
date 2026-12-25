# HTMX Architecture Reference

Attributes, swap strategies, out-of-band swaps, request/response model and extensions. Shown for htmx 4; **2.x** marks differences. Full lists: `versions/4.md`, `versions/2.md`.

---

## Core Attributes

### HTTP Method Attributes

```html
hx-get="/endpoint"        hx-post="/endpoint"
hx-put="/endpoint"        hx-patch="/endpoint"
hx-delete="/endpoint"
```

When activated, HTMX sends the HTTP request and swaps the response HTML into the target.

### hx-trigger

Controls what event initiates the request. Default: `change` for inputs, textareas and selects, `submit` for forms, `click` otherwise.

**Event-based:**
```html
hx-trigger="click"          hx-trigger="mouseenter"
hx-trigger="keyup"          hx-trigger="change"
hx-trigger="submit"
```

**Modifiers (space-separated):**
```html
hx-trigger="click once"                   <!-- fires only first time -->
hx-trigger="click changed"                <!-- only if value changed -->
hx-trigger="keyup delay:300ms"            <!-- debounce 300ms -->
hx-trigger="keyup changed delay:300ms"    <!-- debounce + only if changed -->
hx-trigger="click throttle:2s"            <!-- at most once per 2s -->
hx-trigger="click queue:last"             <!-- 2.x only; on 4 use hx-sync="this:queue last" -->
hx-trigger="click from:document"          <!-- listen on different element -->
hx-trigger="click consume"                <!-- stop event propagation -->
hx-trigger="click target:.btn"            <!-- filter by target selector -->
hx-trigger="keyup from:'closest form'"    <!-- 4 quotes selectors with spaces -->
```

**Special triggers:**
```html
hx-trigger="load"                          <!-- fires on page load -->
hx-trigger="load delay:1s"               <!-- fires 1s after load -->
hx-trigger="revealed"                     <!-- element scrolls into viewport -->
hx-trigger="intersect"                    <!-- Intersection Observer API -->
hx-trigger="intersect threshold:0.5"     <!-- 50% visible -->
hx-trigger="every 5s"                     <!-- polling every 5 seconds -->
```

**Multiple triggers:**
```html
hx-trigger="keyup, change"               <!-- keyup OR change -->
```

### hx-target

Specifies which element receives swapped content. Default: the element itself. Children inherit it only with `hx-target:inherited` on 4.

```html
hx-target="#result"                <!-- CSS ID selector -->
hx-target=".panel"                 <!-- CSS class (first match) -->
hx-target="this"                   <!-- the element itself -->
hx-target="closest div"            <!-- nearest ancestor -->
hx-target="find .child"            <!-- descendant -->
hx-target="next .sibling"         <!-- next sibling -->
hx-target="previous .sibling"     <!-- previous sibling -->
hx-target="body"                   <!-- full body replacement -->
```

### hx-swap

Controls how response HTML is inserted relative to the target. Default: `innerHTML`.

```html
hx-swap="innerHTML"       <!-- replace inner content (default) -->
hx-swap="outerHTML"        <!-- replace entire target element -->
hx-swap="beforebegin"     <!-- insert before target -->
hx-swap="afterbegin"      <!-- insert as first child -->
hx-swap="beforeend"       <!-- insert as last child (append) -->
hx-swap="afterend"        <!-- insert after target -->
hx-swap="delete"          <!-- delete target, ignore response -->
hx-swap="none"            <!-- no DOM change -->
hx-swap="innerMorph"      <!-- 4: morph children; also outerMorph, textContent -->
```

**Modifiers:**
```html
hx-swap="innerHTML swap:500ms"                <!-- wait before swapping -->
hx-swap="innerHTML settle:300ms"              <!-- wait before removing settling class -->
hx-swap="innerHTML scroll:top"                <!-- scroll target to top -->
hx-swap="outerHTML transition:true"           <!-- use View Transitions API -->
hx-swap="beforeend scroll:bottom scrollTarget:#container"  <!-- 2.x: scroll:#container:bottom -->
```

### CSS Lifecycle Classes

- `htmx-request` -- added to element while request is in-flight
- `htmx-settling` -- added to new content during settle phase
- `htmx-swapping` -- added to old content before swap

---

## Out-of-Band Swaps

A single HTTP response can update multiple DOM elements. The primary response body swaps into `hx-target`. Additional elements marked with `hx-swap-oob` swap into matching IDs.

```html
<!-- Primary content -->
<div id="search-results">
  <p>Result 1</p>
  <p>Result 2</p>
</div>

<!-- OOB updates -->
<span id="result-count" hx-swap-oob="true">2 results</span>
<div id="status-bar" hx-swap-oob="innerHTML">Search complete</div>
```

**hx-swap-oob values:**
```html
hx-swap-oob="true"          <!-- outerHTML (replaces element by ID) -->
hx-swap-oob="innerHTML"     <!-- replaces inner content -->
hx-swap-oob="beforeend"     <!-- appends to element -->
hx-swap-oob="afterbegin"    <!-- prepends to element -->
```

---

## Request/Response Model

### Request Headers

| Header | htmx 4 | 2.x |
|---|---|---|
| `HX-Request` | `true` | `true` |
| `HX-Current-URL` | current URL | same |
| `HX-Boosted` | on boosted requests | same |
| Source element | `HX-Source: button#save` | `HX-Trigger` (ID), `HX-Trigger-Name` |
| `HX-Target` | `div#results` | ID only |
| `HX-Request-Type` | `full` or `partial` | not sent |
| `HX-History-Restore-Request` | on history refetch | on history cache miss |

### Response Headers

| Header | Effect |
|---|---|
| `HX-Trigger` | Fire client events (name or JSON) |
| `HX-Location` | Client-side navigation without full reload |
| `HX-Redirect` | Full redirect |
| `HX-Refresh: true` | Reload the page |
| `HX-Retarget` / `HX-Reswap` / `HX-Reselect` | Override target, swap, selection |
| `HX-Push-Url` / `HX-Replace-Url` | Update history |
| `HX-Trigger-After-Swap` / `-After-Settle` | 2.x only |

204 and 304 do not swap. 4xx/5xx swap on 4, not on 2.x.

```
HX-Trigger: {"itemAdded": {"id": 42, "name": "Widget"}, "cartUpdated": true}
```

---

## Extensions

Include the script after htmx. 4 needs nothing else; **2.x** also needs `hx-ext`.

| Need | htmx 4 | 2.x |
|---|---|---|
| Server-Sent Events | `hx-sse:connect="/s"` (`ext/hx-sse.min.js`) | `hx-ext="sse" sse-connect="/s" sse-swap="update"` |
| WebSockets | `hx-ws:connect`, `hx-ws:send` | `hx-ext="ws" ws-connect`, `ws-send` |
| Morphing | built in | `idiomorph`, `hx-ext="morph"` |
| Per-status targets | `hx-status:422="target:#e"` (core) | `response-targets`, `hx-target-422` |
| Preload | `hx-preload` | `hx-ext="preload"`, `preload` |
| Head merging | `hx-head` | `head-support` |
| Loading UI | `hx-indicator`, `hx-disable`, `hx-pending` | `loading-states` |

```html
<!-- htmx 2.x -->
<!-- copied from npm: htmx-ext-sse@2.2.4/dist/sse.min.js -->
<script src="/static/vendor/htmx-ext-sse-2.2.4.min.js"></script>
<div hx-ext="sse" sse-connect="/stream" sse-swap="update">Waiting...</div>

<div hx-ext="response-targets">
  <button hx-get="/data" hx-target="#success" hx-target-422="#error-msg">Load</button>
  <div id="success"></div><div id="error-msg"></div>
</div>
```
