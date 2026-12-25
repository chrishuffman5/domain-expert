# HTMX Diagnostics Reference

Troubleshooting guide. First check `htmx.version`: 2.x and 4 differ.

---

## Request Not Firing

1. **Trigger not matching** -- Check `hx-trigger` value. Default for `<div>` is `click`; is the element receiving click events? Add `hx-trigger="click"` explicitly to verify.

2. **Target missing** -- If `hx-target` references an element that does not exist, the swap silently fails. Check the console. Set `htmx.config.logAll = true` (**2.x:** `htmx.logAll()`) to see all events.

3. **Cross-origin blocked** -- 4: `mode: 'same-origin'`, set `htmx.config.mode = 'cors'`. 2.x: `htmx:invalidPath`, set `htmx.config.selfRequestsOnly = false`. Configure CORS on the server too.

4. **Extension not loaded** -- include the script after htmx. 2.x also needs `hx-ext`; 4 ignores it and uses new attribute names (`hx-sse:connect`).

5. **Form inside form** -- Nested forms are invalid HTML; browsers ignore inner forms. Restructure markup.

6. **hx-on event name format** -- 4: `hx-on::after:swap`. 2.x: `hx-on::after-swap` (kebab-case).

7. **Inherited attribute ignored (4)** -- add `:inherited` on the ancestor.

8. **Listener never fires after upgrade** -- 4 renamed events (`htmx:configRequest` to `htmx:config:request`).

---

## Swap Not Working

1. **Wrong strategy** -- `innerHTML` vs `outerHTML` mismatch. If response returns `<div id="target">` wrapper and strategy is `innerHTML`, the ID appears twice.

2. **OOB ID mismatch** -- `hx-swap-oob` finds targets by ID. If the response has `id="status"` but the DOM has `id="status-bar"`, nothing updates.

3. **204 response** -- no swap, including `hx-swap="delete"`. Return 200 with an empty body to delete.

3a. **4xx/5xx** -- not swapped on 2.x (`responseHandling`); swapped on 4 (`hx-status`, `noSwap`).

4. **Response not HTML** -- htmx inserts JSON as text. Return `text/html`.

5. **hx-select filtering everything** -- If `hx-select` selector matches nothing in the response, an empty swap occurs.

6. **View Transition blocking** -- `transition:true` requires browser View Transition API support. Fallback is no transition, not failure.

---

## Extension Issues

- Verify extension script URL and version are correct.
- 2.x: put `hx-ext` on an ancestor of the requesting element and the target.
- **SSE**: Verify endpoint returns `Content-Type: text/event-stream` and does not buffer responses.
- **WebSocket**: Verify server speaks WS protocol on the configured path.
- **Morphing**: built in on 4 (`innerMorph`); 2.x needs the Idiomorph extension for `morph:innerHTML`.
- **response-targets (2.x)**: `hx-target-422`. On 4 use `hx-status:422="target:#errors"`.

---

## Debugging Tools

```javascript
htmx.config.logAll = true;       // htmx 4
htmx.logAll();                   // htmx 2.x

console.log(htmx.version, htmx.config);

htmx.ajax("GET", "/test", {target: "#output", swap: "innerHTML"});
```

**Browser DevTools:** htmx requests appear in the Network tab with `HX-Request: true`. Inspect response headers for `HX-Trigger`, `HX-Redirect`, etc.

Breaking-change tables: `versions/4.md` (2.x to 4) and `versions/2.md` (1.x to 2.x).
