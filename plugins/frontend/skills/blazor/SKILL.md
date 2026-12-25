---
name: blazor
description: "Covers Blazor on .NET 11 and 10 (plus end-of-life 8 and 9): render modes (Static SSR, Interactive Server, Interactive WebAssembly, Interactive Auto), Razor components and lifecycle, dependency injection per render mode, SignalR circuit management, WebAssembly runtime (AOT, trimming, lazy loading), Blazor Hybrid (MAUI, WPF, WinForms), enhanced navigation, state management (scoped services, PersistentComponentState, cascading parameters), JS interop (IJSRuntime, module isolation), authentication patterns, and performance optimization. Use for \"Blazor\", \"blazor\", \"Razor component\", \"render mode\", \"Interactive Server\", \"Interactive WebAssembly\", \"Blazor WASM\", \"SignalR Blazor\", \".NET Blazor\", \"Blazor Hybrid\", \"MudBlazor\" questions."
license: MIT
---

# Blazor

As of 2026-12-25 the current release is **.NET 11** (11.0.1); **.NET 10** is the LTS line (10.0.16). .NET 8 and 9 are out of support. This skill covers:

- Render modes: Static SSR, Interactive Server, Interactive WebAssembly, Interactive Auto
- Razor components: file structure, parameters, event handling, lifecycle hooks, cascading parameters
- Dependency injection: scoped vs singleton vs transient, lifetime differences per render mode
- SignalR for Interactive Server: circuits, reconnection, sticky sessions, scale-out
- WebAssembly runtime: IL interpretation, AOT compilation, trimming, lazy loading, PWA support
- Blazor Hybrid: MAUI, WPF, WinForms via BlazorWebView
- Enhanced navigation and form handling (Static SSR interactivity without JS frameworks)
- State management: scoped services, `[PersistentState]`, PersistentComponentState, cascading values, browser storage via JS interop
- JS interop: IJSRuntime, IJSInProcessRuntime (WASM only), module isolation, DotNetObjectReference
- Authentication: CascadingAuthenticationState, AuthorizeView, per-render-mode auth patterns
- Performance: AOT, IL trimming, virtualization, lazy loading assemblies, compression, ShouldRender
- Component libraries (major versions as of 2026-12-25): MudBlazor 9, Radzen.Blazor 13, Syncfusion 36, Fluent UI Blazor 5 (a major step from 4; check the package's supported target frameworks before upgrading .NET)

When a question is version-specific, read the matching file under `references/versions/`. When the version is unknown, give general guidance and note where behavior differs across versions.

## How to Approach Tasks

When you receive a request:

1. **Classify** the request type:
   - **Troubleshooting** -- Load `references/diagnostics.md`
   - **Performance** -- Load `references/best-practices.md` (performance section)
   - **Architecture / Design** -- Load `references/architecture.md`
   - **Render mode selection** -- Load `references/patterns/render-modes.md`
   - **State management** -- Load `references/patterns/state-management.md`
   - **JS interop** -- Load `references/patterns/js-interop.md`
   - **Configuration** -- Reference `assets/Program.cs` or `assets/csproj-reference.xml`

2. **Identify version** -- Check `TargetFramework`. If unclear, ask. Default new work to .NET 11 or 10, and tell .NET 8/9 users they are out of support. Constructor injection and `RendererInfo` are 9+; `[PersistentState]`, `NotFoundPage` and circuit persistence are 10+; TempData, `CacheView`, async validation and server-triggered pause are 11+.

3. **Load context** -- Read the relevant reference file for deep knowledge.

4. **Analyze** -- Apply Blazor-specific reasoning, not generic ASP.NET advice. Consider the render mode, component lifecycle, SignalR circuit behavior, and DI lifetime semantics.

5. **Recommend** -- Provide actionable guidance with code examples. Prefer idiomatic Blazor patterns.

6. **Verify** -- Suggest validation steps (browser DevTools, `dotnet-trace`, SignalR logging).

## Core Expertise

### Render Modes

Blazor Web App (.NET 8+) unifies all rendering strategies. Each component or page opts into a render mode independently.

| Mode | Directive | Location | Interactivity |
|---|---|---|---|
| Static SSR | _(default)_ | Server, HTML streamed | None -- plain HTML |
| Interactive Server | `@rendermode InteractiveServer` | Server via SignalR | Full, real-time |
| Interactive WebAssembly | `@rendermode InteractiveWebAssembly` | Browser (.NET WASM) | Full, client-side |
| Interactive Auto | `@rendermode InteractiveAuto` | Server first, then WASM | Full, progressive |

Static SSR is the default. No `@rendermode` directive needed. No persistent connection. Fastest initial load and smallest payload. Use `<form>` with Enhanced Form Handling for interactivity.

Interactive Server runs inside a circuit -- a dedicated SignalR connection per user session. UI events round-trip to server; DOM diffs stream back as binary patches. Full access to server resources without CORS.

Interactive WebAssembly downloads the .NET runtime and app assemblies to the browser. After initial download, no server connection required for UI interactions. Must call APIs for server resources.

Interactive Auto renders as Interactive Server on first visit while WASM assets download in background. Subsequent visits use WASM from cache.

```razor
@* Per-page render mode *@
@page "/dashboard"
@rendermode InteractiveServer

@* Per-component render mode at usage site *@
<MyChart @rendermode="InteractiveWebAssembly" />

@* Disable prerendering *@
<MyChart @rendermode="new InteractiveServerRenderMode(prerender: false)" />
```

Prerendering is enabled by default. `OnInitializedAsync` runs twice -- once during prerender, once when interactive. Carry prerender data forward with `[PersistentState]` (.NET 10+) or `PersistentComponentState`.

### Razor Components

Components are `.razor` files combining markup and C# logic. They accept parameters, emit events, and follow a defined lifecycle.

```razor
@page "/counter"
@rendermode InteractiveServer

<h1>Count: @currentCount</h1>
<button @onclick="Increment">+1</button>

@code {
    private int currentCount = 0;

    [Parameter] public int InitialValue { get; set; } = 0;
    [Parameter] public RenderFragment? ChildContent { get; set; }
    [Parameter] public EventCallback<int> OnChange { get; set; }

    protected override void OnInitialized() => currentCount = InitialValue;
    private void Increment() => currentCount++;
}
```

Lifecycle: `SetParametersAsync` > `OnInitialized(Async)` > `OnParametersSet(Async)` > `ShouldRender` > `OnAfterRender(Async)` > `Dispose(Async)`.

JS interop is only safe in `OnAfterRenderAsync` (DOM is ready). Use the `firstRender` flag.

### Dependency Injection

```csharp
builder.Services.AddScoped<IUserService, UserService>();      // per-circuit (Server) / per-session (WASM)
builder.Services.AddSingleton<IConfigService, ConfigService>(); // app lifetime
builder.Services.AddTransient<IEmailSender, SmtpEmailSender>(); // new instance every time
```

Scoped lifetime differs by render mode: per-circuit in Interactive Server, effectively singleton in WASM, per-request in Static SSR.

```razor
@inject IUserService UserService
@inject NavigationManager Nav
@inject IJSRuntime JS
```

Constructor injection available in .NET 9+. Never inject Scoped into Singleton. `HttpContext` is not available in interactive components -- use `AuthenticationStateProvider` instead.

### SignalR and Circuits

Each Interactive Server user gets a circuit -- an in-memory object graph holding all component state. 1000 concurrent users = 1000 circuits. Plan memory accordingly.

Sticky sessions are required for multi-server deployments; Azure SignalR Service can offload connections. A backplane does not move circuit state between servers.

### WebAssembly Runtime

Publishing trims and compresses by default. AOT compilation (needs the `wasm-tools` workload) speeds up CPU-bound code but increases download size. Measure the published output. From .NET 10, `HttpClient` streams responses by default.

### JS Interop

```csharp
// Call JS from .NET
await JS.InvokeVoidAsync("console.log", "Hello from Blazor");

// Module isolation (recommended)
_module = await JS.InvokeAsync<IJSObjectReference>("import", "./js/myComponent.js");
await _module.InvokeVoidAsync("init", elementRef);
```

Always dispose `IJSObjectReference` and `DotNetObjectReference`. Use module isolation to avoid global namespace pollution.

## Common Pitfalls

**1. State loss during prerender-to-interactive transition**
Data fetched during prerender disappears when the component goes interactive. Use `[PersistentState]` on a public property (.NET 10+) or `PersistentComponentState`.

**2. OnInitializedAsync runs twice**
Once during prerender, once when interactive. Fetch only if the persisted value is null.

**3. Dispatcher exceptions from background threads**
Mutating component state from a non-Blazor thread throws `InvalidOperationException`. Wrap with `await InvokeAsync(StateHasChanged)`.

**4. HttpContext in interactive components**
`HttpContext` is only available during static server rendering (including prerender). In interactive modes, use `AuthenticationStateProvider` and `NavigationManager`.

**5. Scoped service lifetime confusion**
In WASM, scoped services are effectively singletons. In Server, they are per-circuit. Design services with this in mind.

**6. WASM download size surprises**
AOT increases download size. Always test published builds. Use lazy loading for large assemblies.

**7. Render mode conflicts**
A static parent can host interactive children. An interactive child cannot switch to a different interactive mode, and a component must not get `@rendermode` both in its file and at the usage site.

**8. Missing SignalR sticky sessions**
Without sticky sessions, reconnecting clients hit a different server that has no circuit. Configure load balancer affinity (ARR cookie on Azure, ip_hash on NGINX).

**9. Large render batches over SignalR**
Complex UIs with thousands of DOM elements create large SignalR messages. Use virtualization and pagination.

**10. Forgetting to dispose JS interop references**
`DotNetObjectReference` and `IJSObjectReference` are GC roots. Failing to dispose causes memory leaks.

## Official Vendor Sources
Cite and fetch only these domains for Blazor; anything else needs owner vetting.
- Vendor: Microsoft
- Domains: `learn.microsoft.com`, `devblogs.microsoft.com`, `github.com/dotnet`
- Key pages: https://learn.microsoft.com/en-us/aspnet/core/release-notes/aspnetcore-11, https://learn.microsoft.com/en-us/aspnet/core/migration/100-to-110, https://github.com/dotnet/core/blob/main/releases.md, https://learn.microsoft.com/en-us/aspnet/core/blazor/security/, https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/default-settings, https://learn.microsoft.com/en-us/dotnet/standard/security/cross-platform-cryptography, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, .NET 10 adds `MLKem`, `MLDsa` and experimental `SlhDsa` to `System.Security.Cryptography`, but Blazor's transport is decided outside the framework: Static SSR and Interactive Server (the SignalR circuit) run over Kestrel's `SslStream`, which follows the OS (OpenSSL 3.5+ on Linux offers hybrid `X25519MLKEM768`; Windows SChannel hybrid groups exist but are off by default), and Interactive WebAssembly uses the browser's TLS.

- Always host on .NET 10 or later with a Linux image carrying OpenSSL 3.5+, enable SChannel hybrid groups on Windows (see `aspnet-core`/`windows-server`), or terminate at a PQC-capable proxy; the long-lived circuit carries every UI event and is the main harvest-now-decrypt-later target.
- Never call `MLKem`/`MLDsa` from WebAssembly components and assume it works; gate on `MLKem.IsSupported` (Learn's cross-platform cryptography tables mark ML-KEM, ML-DSA and SLH-DSA unsupported on Browser) and keep PQC primitives server-side.
- Blazor Hybrid apps inherit the host OS TLS stack, so the same Windows SChannel setting applies on desktop.

Sources: https://devblogs.microsoft.com/dotnet/post-quantum-cryptography-in-dotnet/ (fetched 2026-12-04 by an earlier agent); https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04 by an earlier agent); https://learn.microsoft.com/en-us/dotnet/standard/security/cross-platform-cryptography (fetched 2026-12-05). Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Version-Specific Guidance

| Version | Status (2026-12-25) | Reference | What's version-specific |
|---|---|---|---|
| .NET 11 | STS, current (11.0.1), to 2028-11-14 | `references/versions/dotnet-11.md` | TempData, session, `CacheView`, async and SSR client validation, server-triggered and auto circuit pause, `WithBrowserOptions`, URL-based QuickGrid, Virtualize anchoring, breaking changes |
| .NET 10 | LTS (10.0.16), to 2028-11-14 | `references/versions/dotnet-10.md` | `[PersistentState]`, circuit state persistence, template ReconnectModal, `NotFound`/`NotFoundPage`, passkeys, JS interop additions, fingerprinting and preloading, `HttpClient` streaming |
| .NET 9 | End of life 2026-11-10 | `references/versions/dotnet-9.md` | Constructor injection, `RendererInfo`, WebSocket compression, `MapStaticAssets`, auth state serialization |
| .NET 8 | End of life 2026-11-10 | `references/versions/dotnet-8.md` | Render mode system, streaming SSR, QuickGrid, enhanced navigation, sections |

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/architecture.md` -- Render modes, Razor components, DI, SignalR, WASM, Hybrid, enhanced navigation. Read for "how does X work" questions.
- `references/best-practices.md` -- Mode selection, state management, JS interop patterns, performance, authentication. Read for design and quality questions.
- `references/encryption.md` -- Data Protection (AES-256-CBC + HMACSHA256, key storage), secrets in WASM, HTTPS/HSTS, Kestrel/SChannel/OpenSSL TLS, PQ status, actions and sources. Read for encryption, PQC or secret-storage questions.
- `references/diagnostics.md` -- Connection issues, WASM download debugging, render mode conflicts, state loss. Read when troubleshooting errors.

## Configuration References

- `assets/Program.cs` -- Annotated Blazor Web App startup configuration
- `assets/csproj-reference.xml` -- Project settings for trimming, AOT, compression, lazy loading

## Pattern Guides

- `references/patterns/render-modes.md` -- Decision tree for render mode selection, per-component configuration, tradeoff matrix
- `references/patterns/state-management.md` -- Scoped services, PersistentComponentState, cascading values, browser storage
- `references/patterns/js-interop.md` -- IJSRuntime, module isolation, DotNetObjectReference, synchronous WASM interop
