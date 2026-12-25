# Blazor Diagnostics Reference

Troubleshooting guide for common Blazor issues across render modes.

---

## SignalR / Interactive Server Issues

### "Attempting to reconnect" banner appears frequently

- Check server memory and restarts -- circuits consume RAM. Scale out, or pause idle circuits (.NET 10+).
- Verify sticky sessions (load balancer affinity) are configured.
- Check SignalR WebSocket upgrade: proxy must not strip `Upgrade: websocket` headers.
- Enable detailed logging: `builder.Logging.SetMinimumLevel(LogLevel.Debug)` (dev only).

### UI freezes or is slow

- Long-running synchronous work blocks the circuit. Use `await Task.Yield()` to release, or offload to background services.
- Avoid large object graphs in component state -- SignalR serializes diffs.

### InvalidOperationException: current thread not associated with Dispatcher

- Component state mutated from non-Blazor thread (e.g., background timer).
- Fix: wrap with `await InvokeAsync(StateHasChanged)`.

### Circuit disconnects under load

- Each circuit holds the full component tree in memory. Monitor with `dotnet-counters`.
- For multi-instance deployments keep session affinity; Azure SignalR Service can carry the connections.
- Reduce circuit memory by using `ShouldRender` and avoiding large collections in component state.

---

## WASM Download Issues

### Large initial download

```bash
dotnet publish -c Release
du -sh bin/Release/net*/publish/wwwroot/_framework/
```

- Use browser DevTools Network tab, filter by `.wasm` (assemblies ship as Webcil `.wasm`) -- look for unintended large assemblies.
- Show trimmer warnings with `<SuppressTrimAnalysisWarnings>false</SuppressTrimAnalysisWarnings>`.
- Use lazy loading for assemblies not needed on startup.

### Trimming breaks functionality

- Reflection-heavy code (Newtonsoft.Json, EF Core) may fail after trimming.
- Keep members with `[DynamicDependency]` or a `<TrimmerRootDescriptor Include="ILLink.Descriptors.xml" />` item.
- Set `<TrimMode>partial</TrimMode>` for less aggressive trimming.

### AOT build fails or takes too long

- AOT requires `dotnet workload install wasm-tools` (`wasm-tools-net9`/`-net8` for older targets on newer SDKs).
- AOT publishing is much slower than interpreted publishing; size CI runners and timeouts for it.
- Validate with `dotnet publish -c Release -p:RunAOTCompilation=true`.

---

## Render Mode Conflicts

### Interactive render mode fails at runtime

- Interactive modes require `AddInteractiveServerComponents()` / `AddInteractiveWebAssemblyComponents()` and the matching `Add...RenderMode()` in `Program.cs`.

### "has a fixed rendermode ... not valid to specify any rendermode"

- The component declares `@rendermode` and the usage site also sets one. Keep one of the two.

### Child needs a different mode than its parent

- A static parent can host interactive children, declared at the usage site or in the child's file. An interactive parent cannot host a child with a different interactive mode.

### Mixed mode state sharing

- Server and WebAssembly components cannot share DI state (different processes).
- Use APIs, browser storage, or server-side persistence for cross-mode communication.

---

## State Loss During Prerender

### Data fetched during prerender disappears

- Root cause: prerender runs in a temporary DI scope that is discarded.
- Fix: use `[PersistentState]` on a public property (.NET 10+) or `PersistentComponentState` (.NET 8/9).

### API called twice on load

- Same root cause as state loss. The component initializes during prerender, then again during hydration.
- Fix: persist fetched data with `PersistentComponentState`. Or disable prerendering.

---

## Enhanced Navigation Issues

### Form submission causes full page reload

- Add `Enhance` to `EditForm`, or `data-enhance` to a `<form>`.

### Form post returns 400

- Plain `<form>` posts need `<AntiforgeryToken />` when `app.UseAntiforgery()` is used (required on .NET 8-10).
- On .NET 11, a cross-origin post is rejected by automatic CSRF protection; allow the origin with CORS rather than disabling the check.

### Navigation breaks after swap

- Enhanced navigation patches the DOM. If JavaScript modifies the DOM outside Blazor's knowledge, patches may conflict.
- Disable enhanced navigation for problematic links: `data-enhance-nav="false"`.

---

## Debug Tools

### Browser Console

```javascript
// script tag needs autostart="false"
Blazor.start({ circuit: { configureSignalR: b => b.configureLogging("debug") } });
```

### Server-Side Profiling

```bash
dotnet-trace collect --process-id <PID>   # trace circuit activity
dotnet-counters monitor --process-id <PID>  # real-time metrics
```

### ASP.NET Core Health Checks

Add health checks for circuit and SignalR hub monitoring in production.

### WebAssembly Diagnostics

.NET 10+ adds performance profiling and diagnostic counters for the browser developer tools and EventPipe. See `learn.microsoft.com/en-us/aspnet/core/blazor/performance/`.
