# HTMX Best Practices Reference

Guidelines for progressive enhancement, backend integration, scripting companions, and security.

---

## Progressive Enhancement

### hx-boost as Foundation

Apply `hx-boost="true"` to `<body>` or a container. All `<a>` and `<form>` elements within scope use HTMX AJAX, swapping only the `<body>` and updating the URL via pushState. The page works without JavaScript.

```html
<body hx-boost:inherited="true">  <!-- 2.x: hx-boost="true" -->
  <a href="/about">About</a>          <!-- AJAX navigation -->
  <form method="post" action="/save">  <!-- AJAX submit -->
    <input name="title" />
    <button>Save</button>
  </form>
</body>
```

Disable boost on specific elements:

```html
<a href="/external" hx-boost="false">External link</a>
```

### Server-Side HX-Request Detection

Return fragments for HTMX requests, full pages for regular requests. The same URL serves both:

```python
# Django
def my_view(request):
    context = {"items": Item.objects.all()}
    if request.headers.get("HX-Request"):
        return render(request, "partials/item_list.html", context)
    return render(request, "full_page.html", context)
```

### Graceful Degradation Principle

- All links and forms should work as standard HTML first.
- HTMX attributes layer on AJAX behavior.
- Users without JavaScript get a fully functional (but slower) experience.
- Use `hx-push-url="true"` to keep browser history correct during AJAX navigation.

---

## Backend Integration

### Template Partials Pattern

Structure templates so a partial can be rendered standalone or embedded in a full layout:

```html
<!-- base.html (full page) -->
<!DOCTYPE html>
<html><body>{% block content %}{% endblock %}</body></html>

<!-- items.html (full page with partial) -->
{% extends "base.html" %}
{% block content %}{% include "partials/item_list.html" %}{% endblock %}

<!-- partials/item_list.html (standalone fragment) -->
<ul id="item-list">
  {% for item in items %}
    <li>{{ item.name }}</li>
  {% endfor %}
</ul>
```

The view checks `HX-Request` and returns the partial or the full page. Send `Vary: HX-Request`. On 4 use `HX-Request-Type` (`full` for body-level requests such as boosted links). On 2.x set `htmx.config.historyRestoreAsHxRequest = false` so history restores get the full page.

### Response Headers for Server-Driven Control

Use `HX-Trigger` to fire client-side events from server responses:

```python
response = render(request, "partials/item_row.html", {"item": item})
response["HX-Trigger"] = "itemCreated"  # fire event after swap
return response
```

Use `HX-Redirect` for server-initiated redirects. Use `HX-Reswap` to change swap strategy dynamically.

### HTTP 204 for No-Swap Operations

Return 204 No Content when the server processes a request but no DOM change is needed:

```python
def delete_item(request, pk):
    item = get_object_or_404(Item, pk=pk)
    item.delete()
    return HttpResponse("")  # 200 and empty, so hx-swap="delete" runs
```

A 204 skips the swap entirely, so never use it when the client must remove an element.

---

## Scripting Companions

### Alpine.js

Alpine handles client-only state (dropdowns, toggles, form validation) without server round-trips. Complementary to HTMX:

```html
<div x-data="{ open: false }">
  <button @click="open = !open">Toggle Menu</button>
  <nav x-show="open" x-transition>
    <a hx-get="/profile" hx-target="#content">Profile</a>
  </nav>
</div>
```

### Hyperscript

From the htmx project. Readable event/behavior DSL in HTML attributes:

```html
<button _="on click toggle .hidden on #menu">Toggle</button>
<input _="on keyup if my value's length > 2 remove .error from #field-error">
```

### Vanilla JS + HTMX Events

```javascript
// Initialize third-party libraries on new content (both lines)
htmx.onLoad(function(elt) {
  initDatePickers(elt);
  initTooltips(elt);
});

// Add custom headers to all requests: htmx 4
document.addEventListener("htmx:config:request", function(evt) {
  evt.detail.ctx.request.headers["X-Custom-Header"] = "value";
});

// htmx 2.x
document.addEventListener("htmx:configRequest", function(evt) {
  evt.detail.headers["X-Custom-Header"] = "value";
});
```

---

## Security

### CSRF Tokens

htmx sends cookies automatically; the token must be added. On 4 an attribute on `<body>` reaches child elements only with `:inherited`.

**Django:**
```html
<body hx-headers:inherited='{"X-CSRFToken": "{{ csrf_token }}"}'>   <!-- 2.x: hx-headers -->
```

**Rails:**
```html
<body hx-headers:inherited='{"X-CSRF-Token": "<%= form_authenticity_token %>"}'>
```

**ASP.NET (token in a form field):**
```html
<form hx-post="/save">@Html.AntiForgeryToken()<button>Save</button></form>
```

`hx-delete` on 4 does not send the form's fields, so send the token as a header for deletes.

### Request origins

| | htmx 4 | htmx 2.x |
|---|---|---|
| Default | `htmx.config.mode = "same-origin"` | `htmx.config.selfRequestsOnly = true` |
| Allow cross-origin | `htmx.config.mode = "cors"` | `selfRequestsOnly = false`, filter in `htmx:validateUrl` |

Pair either with CSP `connect-src`.

### Content injection and CSP

- Escape all user content. Wrap untrusted HTML in `hx-ignore` (**2.x:** `hx-disable`).
- `hx-on`, `js:` values and trigger filters use `Function`/`eval`. Under a CSP without `unsafe-eval` they do not run; plain requests still work. On 4 the `hx-csp` extension offers a nonce-based alternative. On 2.x set `allowEval = false` and `allowScriptTags = false` when unused.

### Auth Token Forwarding

Prefer `HttpOnly` cookies. If a header is required:

```html
<div hx-headers='{"Authorization": "Bearer token-here"}' hx-get="/api/data">
```

---

## Design Principles

### Prefer Server-Side Logic

Do not replicate business logic on the client. Let the server decide what HTML to return. The server controls available actions by including or excluding hypermedia controls.

### Small, Focused Responses

Return only the HTML fragment that changed, not the entire page. Use OOB swaps when multiple regions need updating.

### Use hx-indicator for Loading States

```html
<button hx-post="/save" hx-indicator="#spinner">Save</button>
<span id="spinner" class="htmx-indicator">Saving...</span>
```

The `htmx-indicator` class hides the element by default and shows it during requests.

### Avoid Deep Nesting of hx- Attributes

Keep HTMX attributes close to the triggering element. Use `:inherited` (implicit on 2.x) only to remove real duplication.
