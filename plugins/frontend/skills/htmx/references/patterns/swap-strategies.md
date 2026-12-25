# HTMX Swap Strategy Patterns

Choosing the right swap strategy and implementing common interaction patterns.

---

## Strategy Selection Guide

| Strategy | Use When |
|---|---|
| `innerHTML` | Replacing content inside a container (default, most common) |
| `outerHTML` | Replacing the element itself (inline edit to display) |
| `beforeend` | Appending to a list (infinite scroll, chat messages) |
| `afterbegin` | Prepending to a list (newest-first feeds) |
| `delete` | Deleting an element after server confirms removal |
| `none` | Server action with no DOM change (logging, analytics) |
| `innerMorph` / `outerMorph` (2.x: `morph:innerHTML`) | Re-rendering complex UI while keeping nodes and focus |

---

## Morphing

`innerHTML` replaces DOM nodes, losing focus, scroll and transitions. A morph swap changes only what differs.

```html
<!-- htmx 4: built in -->
<div hx-get="/dashboard" hx-trigger="every 10s" hx-swap="innerMorph">
  <div class="scrollable-panel">...</div>
</div>

<!-- htmx 2.x: Idiomorph extension -->
<!-- copied from npm: idiomorph@0.8.0/dist/idiomorph-ext.min.js -->
<script src="/static/vendor/idiomorph-ext-0.8.0.min.js"></script>
<body hx-ext="morph">
<div hx-get="/dashboard" hx-trigger="every 10s" hx-swap="morph:innerHTML">...</div>
```

Do not assume typed input values survive: with the 2.x Idiomorph extension the response's value wins, even on the focused field. Use `hx-preserve` (with an `id`) for fields that must not change.

---

## Active Search Pattern

```html
<input
  name="q"
  type="search"
  placeholder="Search..."
  hx-get="/search"
  hx-trigger="input changed delay:300ms, search"
  hx-target="#search-results"
  hx-swap="innerHTML"
  hx-indicator="#spinner"
/>
<div id="spinner" class="htmx-indicator">Searching...</div>
<div id="search-results"></div>
```

`input changed delay:300ms` -- fires 300ms after typing stops, only if value changed. `search` -- also fires on the browser's native search event (clearing the field).

---

## Infinite Scroll Pattern

```html
<div id="item-list">
  {% for item in items %}
    <div class="item">{{ item.name }}</div>
  {% endfor %}

  {% if has_next %}
  <div hx-get="/items?page={{ next_page }}" hx-trigger="revealed" hx-swap="outerHTML">
    Loading more...
  </div>
  {% endif %}
</div>
```

`revealed` fires once when the element enters the viewport. The response holds the next items followed by a new sentinel (none on the last page), and `outerHTML` replaces the old sentinel with them.

---

## Inline Edit Pattern

```html
<!-- Display mode -->
<div id="item-42">
  <span>Widget Name</span>
  <button hx-get="/items/42/edit" hx-target="#item-42" hx-swap="outerHTML">Edit</button>
</div>

<!-- Edit mode (returned by GET /items/42/edit) -->
<form id="item-42" hx-put="/items/42" hx-target="this" hx-swap="outerHTML">
  <input name="name" value="Widget Name" />
  <button type="submit">Save</button>
  <button type="button" hx-get="/items/42" hx-target="#item-42" hx-swap="outerHTML">Cancel</button>
</form>
```

`outerHTML` replaces the entire element -- toggling between display and edit modes.

---

## Delete with Confirmation

```html
<tr id="row-42">
  <td>Widget</td>
  <td>
    <button
      hx-delete="/items/42"
      hx-target="closest tr"
      hx-swap="delete swap:500ms"
      hx-confirm="Delete this item?"
    >Delete</button>
  </td>
</tr>
```

`hx-confirm` shows a native browser confirm dialog. `swap:500ms` delays removal for a CSS fade-out. The server returns 200 with an empty body; a 204 would leave the row in place.

---

## OOB Multi-Update Pattern

Update a list, a counter, and a toast notification from a single POST:

```html
<!-- Response from POST /items -->
<li id="item-42">New Item</li>

<span id="item-count" hx-swap-oob="true">43 items</span>

<div id="toast" hx-swap-oob="innerHTML">
  <div class="toast success">Item created!</div>
</div>
```

Primary content (the `<li>`) goes into `hx-target` via `hx-swap="beforeend"`. OOB elements update their matching IDs anywhere in the DOM. htmx 4 swaps the primary content first; 2.x swaps OOB first. `<hx-partial>` (4, 2.0.11+) names a target and swap explicitly.
