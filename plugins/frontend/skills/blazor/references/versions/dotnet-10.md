# Blazor .NET 10

LTS, released 2025-11-11, supported until 2028-11-14. Latest patch 10.0.16 (2026-12-08), as of 2026-12-25. .NET 11 is the newer STS release; both end support on the same day. Choose 10 when you want the LTS line, 11 when you want its features.

Requirements: .NET 10 SDK (or newer targeting `net10.0`), `Microsoft.AspNetCore.*` 10.0.x packages. AOT and native relinking need the `wasm-tools` workload.

## [PersistentState]

Declarative replacement for `PersistentComponentState` plumbing. It applies to **public properties** only: a field does not compile, and a non-public property throws during prerender.

```razor
@code {
    [PersistentState]
    public WeatherForecast[]? Forecasts { get; set; }

    protected override async Task OnInitializedAsync()
        => Forecasts ??= await WeatherService.GetAsync();
}
```

- There is no `Key` parameter. Put `@key` on repeated component instances so each gets its own state.
- `AllowUpdates = true` accepts new values during enhanced navigation (off by default so user edits survive).
- `RestoreBehavior.SkipInitialValue` skips restore after prerender; `SkipLastSnapshot` skips restore after reconnection.
- Register `PersistentComponentStateSerializer<T>` for a custom format; otherwise `System.Text.Json`.
- For services: put `[PersistentState]` on public properties, then call `RegisterPersistentService<T>(RenderMode.InteractiveAuto)` on the Razor components builder. Register scoped on the server and **singleton** in the `.Client` project.
- State for WebAssembly is readable in the browser. Never persist secrets.

## Circuit state persistence and pause/resume

On by default with `AddInteractiveServerComponents()`; there is no `Enabled` switch or provider interface to add. It covers Interactive Server only, saves `[PersistentState]` data (not the UI tree) and is lost on a full page refresh.

```csharp
// Optional, web farms: HybridCache over a distributed cache
builder.Services.AddStackExchangeRedisCache(o => o.Configuration = "...");
builder.Services.AddHybridCache();

builder.Services.Configure<CircuitOptions>(o =>
{
    o.PersistedCircuitInMemoryMaxRetained = 1000;                       // default
    o.PersistedCircuitInMemoryRetentionPeriod = TimeSpan.FromHours(2);  // default
    // o.PersistedCircuitDistributedRetentionPeriod  (default 8 hours)
});
```

From JavaScript, `Blazor.pauseCircuit()` and `Blazor.resumeCircuit()` pause and resume on your own policy (for example on `visibilitychange`). Server-triggered and automatic pause are .NET 11.

## Reconnection UI

The Blazor Web App template ships a `ReconnectModal` component (`Components/Layout/ReconnectModal.razor` with `.css` and `.js`). It is project code you own, not a framework component, and it has no content parameters. It avoids inline styles (CSP-friendly).

- Element `id="components-reconnect-modal"`; CSS classes `components-reconnect-show`, `-retrying`, `-failed`, `-rejected`, `-paused`, `-hide`.
- The `components-reconnect-state-changed` event reports transitions. On `failed` call `Blazor.reconnect()`; on `rejected` reload the page.

## NotFound

`NavigationManager.NotFound()` works in static SSR (sets 404) and in interactive rendering. Point the router at a routable page; the `<NotFound>` fragment is not supported from .NET 10.

```razor
<Router AppAssembly="typeof(Program).Assembly" NotFoundPage="typeof(Pages.NotFound)">
    <Found Context="routeData">
        <RouteView RouteData="routeData" DefaultLayout="typeof(Layout.MainLayout)" />
    </Found>
</Router>
```

The template also adds `app.UseStatusCodePagesWithReExecute("/not-found", createScopeForStatusCodePages: true);`.

## Navigation and forms

- `<BlazorDisableThrowNavigationException>true</BlazorDisableThrowNavigationException>` (template default): `NavigateTo` in static SSR redirects without throwing, so code after it runs. `return` explicitly.
- `NavigateTo` to the same page no longer scrolls to the top.
- `NavLinkMatch.All` ignores query string and fragment.
- `InputHidden` is new.

## Nested validation

Call `builder.Services.AddValidation()`, declare models in `.cs` files (not `.razor`) and mark the root type `[ValidatableType]`; nested objects and collections are then validated. In .NET 10 the attribute is experimental (`ASP0029` warning).

```csharp
[ValidatableType]
public class Order
{
    public Address ShippingAddress { get; set; } = new();
}
```

## Passkeys (ASP.NET Core Identity)

The template with individual accounts includes passkey login and management. There is no `IPasskeyService`.

- Schema: `options.Stores.SchemaVersion = IdentitySchemaVersions.Version3;` adds `AspNetUserPasskeys`; add a migration.
- Server: `SignInManager.MakePasskeyCreationOptionsAsync`, `MakePasskeyRequestOptionsAsync`, `PerformPasskeyAttestationAsync`, `PasskeySignInAsync`; `UserManager.AddOrUpdatePasskeyAsync`.
- Browser: `PublicKeyCredential.parseCreationOptionsFromJSON` / `parseRequestOptionsFromJSON` plus `navigator.credentials` (see the template's `PasskeySubmit.razor.js`).

## JS interop

```csharp
var url = await JS.InvokeConstructorAsync("URL", "https://example.com/a");  // returns IJSObjectReference; not generic
var path = await url.GetValueAsync<string>("pathname");
var ua = await JS.GetValueAsync<string>("navigator.userAgent");
await JS.SetValueAsync("document.title", "My Page");
```

`IJSInProcessRuntime` has `InvokeConstructor`, `GetValue` and `SetValue`.

## WebAssembly and assets

- The Blazor script is a static web asset, compressed and fingerprinted. Reference it as `@Assets["_framework/blazor.web.js"]`.
- `<ResourcePreloader />` after `<base>` in `App.razor` preloads WebAssembly assets. Remove it if `loadBootResource` rewrites URLs.
- Standalone WASM fingerprinting: `<OverrideHtmlAssetPlaceholders>true</OverrideHtmlAssetPlaceholders>`, `<script type="importmap"></script>` and `_framework/blazor.webassembly#[.{fingerprint}].js` in `index.html`; add `<link rel="preload" id="webassembly" />` to preload.
- Standalone environment: `<WasmApplicationEnvironmentName>`; `launchSettings.json` and the `Blazor-Environment` header no longer set it.
- `blazor.boot.json` is inlined into `dotnet.js`; `BlazorCacheBootResources` is removed.
- `HttpClient` **streams responses by default**. `ReadAsStreamAsync()` returns a `BrowserHttpReadStream` with no synchronous reads. Opt out per request with `SetBrowserResponseStreamingEnabled(false)`, or globally with `<WasmEnableStreamingResponse>false</WasmEnableStreamingResponse>`.
- Hot Reload is on for Debug builds (`WasmEnableHotReload`).
- PWA: register the service worker with `{ updateViaCache: 'none' }`.

## Other

`QuickGrid` adds `RowClass` and `HideColumnOptionsAsync`. `OwningComponentBase` implements `IAsyncDisposable`. Metrics and tracing cover components, navigation, events and circuits.

## Migration from .NET 8 or 9

1. Set `TargetFramework` to `net10.0` and update `Microsoft.*` packages to 10.0.x.
2. Replace `<NotFound>` with `NotFoundPage`.
3. Add `BlazorDisableThrowNavigationException`; remove code that expects `NavigationException`.
4. Check synchronous reads of WASM `HttpClient` streams.
5. Add `<ResourcePreloader />` and, if you want it, the template's `ReconnectModal`.
6. Remove `BlazorCacheBootResources`; set the standalone environment in the project file.
7. Optionally replace persistence plumbing with `[PersistentState]`.

## Sources

Fetched 2026-12-25.

- https://learn.microsoft.com/en-us/aspnet/core/release-notes/aspnetcore-10.0
- https://learn.microsoft.com/en-us/aspnet/core/blazor/state-management/server
- https://learn.microsoft.com/en-us/aspnet/core/blazor/state-management/prerendered-state-persistence
- https://learn.microsoft.com/en-us/aspnet/core/blazor/fundamentals/signalr
- https://learn.microsoft.com/en-us/aspnet/core/security/authentication/passkeys/blazor
- https://github.com/dotnet/core/blob/main/releases.md
