
# Blazor .NET 9

**Out of support since 2026-11-10** (STS, released 2024-11-12, final patch 9.0.23). Upgrade to .NET 10 (LTS) or 11.

.NET 9 focused on developer ergonomics: cleaner DI, richer runtime introspection, simplified authentication, and performance improvements.

## Constructor Injection in Razor Components

Components can now use constructor injection instead of `[Inject]`-attributed properties. This enables `readonly` fields, aligns with standard .NET DI conventions, and improves testability.

```razor
@code {
    private readonly IWeatherService _weatherService;
    private readonly ILogger<Weather> _logger;

    public Weather(IWeatherService weatherService, ILogger<Weather> logger)
    {
        _weatherService = weatherService;
        _logger = logger;
    }

    protected override async Task OnInitializedAsync()
        => forecasts = await _weatherService.GetForecastAsync();
}
```

The constructor is named after the component class (the file name).

Constructor and property injection (`[Inject]`) can be mixed in the same component.

---

## RendererInfo API

`RendererInfo` exposes the current rendering environment for conditional branching. Accessible via `ComponentBase.RendererInfo`.

```razor
@if (RendererInfo.IsInteractive)
{
    <RealTimeChart />
}
else
{
    <StaticChartImage />
}

<p>Running in: @RendererInfo.Name</p>
<!-- "Static", "Server", "WebAssembly", or "WebView" (Blazor Hybrid) -->
```

`IsInteractive` is `false` during prerendering even if the component's render mode is `InteractiveServer` -- the SignalR circuit has not yet connected. This is the correct gate for deferring JS-dependent initialization.

Replaces the old patterns of `OperatingSystem.IsBrowser()` and injecting `IJSRuntime` to detect environment.

---

## [ExcludeFromInteractiveRouting]

Forces a specific page to always render as Static SSR even in a globally interactive app:

```razor
@page "/terms"
@attribute [ExcludeFromInteractiveRouting]
<h1>Terms of Service</h1>
```

Navigating to an excluded page performs a full-page navigation, discarding the active circuit. Useful for legal pages, login redirects, or high-traffic static pages where circuit overhead is undesirable.

---

## Simplified Auth State Serialization

.NET 9 automates sharing `ClaimsPrincipal` across the prerender/WASM boundary, eliminating the flash of unauthenticated UI from .NET 8:

```csharp
// Server Program.cs
builder.Services.AddRazorComponents()
    .AddInteractiveWebAssemblyComponents()
    .AddAuthenticationStateSerialization();

// WASM Program.cs
builder.Services.AddAuthorizationCore();
builder.Services.AddCascadingAuthenticationState();
builder.Services.AddAuthenticationStateDeserialization();
```

No manual `PersistentAuthenticationStateProvider` needed. The client call comes from `Microsoft.AspNetCore.Components.WebAssembly.Authentication`. Only name and role claims are serialized unless you set `SerializeAllClaims = true`.

---

## WebSocket Compression Default

WebSocket compression is now enabled by default for Blazor Server connections. The `permessage-deflate` extension compresses SignalR frames. No code changes required. Keep the default `frame-ancestors` CSP (or stricter), or set `DisableWebSocketCompression = true` for secrets-bearing UIs.

---

## MapStaticAssets

Replaces `UseStaticFiles` as the recommended static file middleware. Generates fingerprinted URLs, sets cache headers, and compresses assets at build and publish time (not available on .NET 8):

```csharp
app.MapStaticAssets();  // replaces app.UseStaticFiles()
```

```razor
<link rel="stylesheet" href="@Assets["app.css"]" />
```

---

## KeyboardEventArgs.IsComposing

`KeyboardEventArgs` gains the `IsComposing` boolean, matching the DOM `isComposing` property. Critical for correct IME handling (Chinese, Japanese, Korean input):

```csharp
private void HandleKeyDown(KeyboardEventArgs e)
{
    if (e.IsComposing) return;  // composition in progress -- skip
    if (e.Key == "Enter") SubmitSearch();
}
```

---

## Migration from .NET 8

Key changes when upgrading:

- Update `TargetFramework` to `net9.0`.
- Replace `app.UseStaticFiles()` with `app.MapStaticAssets()` for improved caching.
- Adopt constructor injection for cleaner component DI.
- Use `RendererInfo` instead of environment-detection workarounds.
- Add `AddAuthenticationStateSerialization()` to simplify WASM auth.
- WebSocket compression is automatic -- no action needed.

## Upgrading off .NET 9

Follow `dotnet-10.md` (LTS) or `dotnet-11.md`.

## Sources

- https://github.com/dotnet/core/blob/main/releases.md and release-notes/releases-index.json. Fetched 2026-12-25.
- https://learn.microsoft.com/en-us/aspnet/core/release-notes/aspnetcore-9.0. Fetched 2026-12-25.
