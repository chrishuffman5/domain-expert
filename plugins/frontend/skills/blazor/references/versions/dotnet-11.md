# Blazor .NET 11

STS, released 2026-11-10, supported until 2028-11-14. Latest patch 11.0.1 (2026-12-08, SDK 11.0.101), as of 2026-12-25.

Requirements: .NET 11 SDK; `net11.0`; `Microsoft.AspNetCore.*` packages 11.0.x. AOT needs the `wasm-tools` workload.

## Static SSR

- **Client-side validation**: static SSR forms with `DataAnnotationsValidator` validate in the browser, enhanced or not. Server validation still runs.
- **TempData**: `[CascadingParameter] ITempData? TempData` or `[SupplyParameterFromTempData]` for flash messages and Post-Redirect-Get. Cookie-based and encrypted by default.
- **Session**: `[SupplyParameterFromSession(Name = "...")]`. Requires `AddDistributedMemoryCache()`, `AddSession()` and `app.UseSession()`; without them the page throws.
- TempData and session properties support only simple types, their collections and string-keyed dictionaries, not arbitrary classes.
- **CacheView** caches a subtree's rendered output:

```razor
<CacheView VaryByQuery="category" ExpiresAfter="TimeSpan.FromMinutes(5)">
    <ProductList Category="@Category" />
</CacheView>
```

## Forms and validation

- **Async validation**: `DataAnnotationsValidator` runs `AsyncValidationAttribute` and `IAsyncValidatableObject`; `EditForm` submit awaits them. Custom field checks use `EditContext.RegisterAsyncFieldValidator(field, token => ...)`, with `IsValidationPending` and `IsValidationFaulted` for UI.
- `[ValidatableType]` and `[SkipValidation]` are no longer experimental; remove `ASP0029` suppressions.
- `AddLocalization()` plus `AddValidation()` localizes messages and display names.
- `<DisplayName For="@(() => Model!.ProductionDate)" />` renders `[Display]` or `[DisplayName]` text.

## Interactive Server

- **Server-triggered pause**: `await circuit.RequestCircuitPauseAsync(token)` asks a client to pause (deployments, draining). The client can defer with the `onPauseRequested` start option. It is a request, not a guarantee.
- **Auto-pause** (package `Microsoft.AspNetCore.Components.Server.AutoPause`, opt-in, default delay 2 minutes). Do not rely on it for backgrounded mobile apps: the OS suspends JavaScript first.

```csharp
app.MapRazorComponents<App>()
    .AddInteractiveServerRenderMode(o =>
        o.ConfigureConnection = d => d.AllowStatefulReconnects = true)   // HttpConnectionDispatcherOptions
    .WithBrowserOptions(o => o.AddAutoPause(p => p.HiddenDelay = TimeSpan.FromSeconds(30)));
```

- `WithBrowserOptions` / `<ConfigureBrowser>` set startup options from C# instead of `Blazor.start`. Learn says `WithBrowserOptions` has known issues (dotnet/aspnetcore #70510); test that options take effect. Values sent this way are visible to users.
- Circuits receive refreshed authentication (`AuthenticationStateChanged`) without reconnecting.

## Components

- `Virtualize`: variable item heights are measured; `OverscanCount` default rose from 3 to 15 (more DOM and, for `ItemsProvider`, more rows per request). `AnchorMode` (`VirtualizeAnchorMode.None`, `Start`, `End`), `InitialItemIndex`, `ScrollToItemAsync(index)`.
- `QuickGrid`: paging and sorting live in the URL (`?page=2&sort=Name&direction=asc`) and work in static SSR; `OnRowClick`; `QueryParameterNameOptions`; `InitialItemIndex` and `ScrollToItemAsync` when virtualized (`AnchorMode` and `ItemComparer` are experimental there, `ASP0030`).
- `EnvironmentView Include="Development"`, `BasePath` (renders `<base href>`), MathML rendering.
- `NavigationManager.NavigateTo(..., new NavigationOptions { RelativeToCurrentUri = true })`, `NavLink RelativeToCurrentUri="true"`, `GetUriWithFragment("section")`.
- C# union types work as component parameters, in JS interop and in persistent state.
- `IComponentPropertyActivator` customizes `[Inject]` population.
- Experimental AI UI components: package `Microsoft.AspNetCore.Components.AI`. Do not treat their API as stable.

## WebAssembly

- `IHostedService` via `AddHostedService<T>()`.
- Environment variables are in `IConfiguration` by default.
- Standalone apps use `Microsoft.AspNetCore.Components.Gateway` as the host in place of `...WebAssembly.DevServer`; `StaticWebAssetSpaFallbackEnabled` provides fallback routing; `inspectUri` in `launchSettings.json` is no longer needed.
- Smaller publish output when metrics and Hot Reload are trimmed away.
- Templates: `blazorwebworker` (renamed Web Worker template), `blazorwasm-servicedefaults` (Aspire).

## Analyzers

`BL0010` flags `InvokeAsync<object>` where `InvokeVoidAsync` fits. A build with SDK 11.0.101 also reports `BL0016` for JS interop calls without `try`/`catch`; expect new warnings with `TreatWarningsAsErrors`.

## Breaking changes

| Change | Action |
|---|---|
| QuickGrid headers and paginator render as `<a>`, state in the query string | Update CSS (`a.col-title`, `nav a[aria-disabled="true"]`); give multiple grids distinct `QueryParameterNameOptions` and `PaginationState`; `AppContext` switch `Microsoft.AspNetCore.Components.QuickGrid.EnableUrlBasedQuickGridNavigationAndSorting` = false restores buttons (interactive only) |
| SSR form posts trust the middleware verdict | Automatic CSRF protection (`Sec-Fetch-Site`/`Origin`) applies by default. Keep `app.UseAntiforgery()` if you need tokens; without it forms emit none |
| Obsolete APIs removed | For example `Router.PreferExactMatches`, `EditContext.AddDataAnnotationsValidation()`, `EnableDataAnnotationsValidation(EditContext)` without `IServiceProvider`, `SignOutSessionStateManager`, `AccessTokenResult.RedirectUrl` (use `InteractiveRequestUrl`) |
| `Blazor.registerCustomEventType` throws when the name equals `browserEventName` | Rename the custom event |
| Enhanced navigation responses emit no preload hints | Add explicit `<link rel="preload">` in `<HeadContent>` if needed |
| WASM environment variables override `appsettings.json` keys | Rename clashing variables |
| `PasskeySignInAsync` enforces confirmation and lockout | Handle `LockedOut` and `NotAllowed` |
| OpenID Connect validates `auth_time` when `max_age` is sent | Confirm the identity provider returns it |

## Migration from .NET 10

1. Set `TargetFramework` to `net11.0`, update `global.json` and `Microsoft.*` packages to 11.0.x.
2. Work through the breaking changes, QuickGrid styling first.
3. Decide on `UseAntiforgery()`: keep it, or rely on automatic CSRF protection.
4. Re-test virtualized lists (new overscan default).
5. Optionally adopt the template's collocated `NavMenu.razor.js` to drop the inline `onclick` (CSP).

## Sources

Fetched 2026-12-25.

- https://learn.microsoft.com/en-us/aspnet/core/release-notes/aspnetcore-11
- https://learn.microsoft.com/en-us/aspnet/core/migration/100-to-110
- https://learn.microsoft.com/en-us/aspnet/core/breaking-changes/11/overview
- https://learn.microsoft.com/en-us/aspnet/core/blazor/state-management/server
- https://learn.microsoft.com/en-us/aspnet/core/blazor/fundamentals/startup
- https://github.com/dotnet/core/blob/main/releases.md
