---
name: aspnet-core
description: "Expert skill for ASP.NET Core Web API across .NET 8 through 11. Covers middleware pipeline, dependency injection, Kestrel, routing, controllers vs Minimal APIs, model binding, filters, configuration, error handling, and deployment. WHEN: \"ASP.NET Core\", \"ASP.NET\", \".NET Web API\", \"Kestrel\", \"Minimal API\", \"controller API\", \"[ApiController]\", \"MapGet\", \"MapPost\", \"middleware pipeline\", \"UseRouting\", \"UseAuthorization\", \"ProblemDetails\", \"IExceptionHandler\", \"output caching\", \"SignalR\", \"Blazor Web App\", \"WebApplication.CreateBuilder\". For deep Minimal API patterns (parameter binding, endpoint filters, organizing at scale), use the `aspnet-minimal-apis` skill instead."
license: MIT
---

# ASP.NET Core Web API

This skill covers ASP.NET Core Web API development across .NET 10 LTS and .NET 11 STS (both supported), plus .NET 8 and .NET 9 (both end of support since November 10, 2026). ASP.NET Core is a cross-platform, high-performance web framework built on the .NET runtime. It uses Kestrel as its web server, a middleware pipeline for request processing, and built-in dependency injection as a first-class citizen.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture** -- Load `references/architecture.md` for middleware pipeline internals, DI container, Kestrel, routing engine, filter pipeline, hosting models
   - **Best practices** -- Load `references/best-practices.md` for configuration patterns, security hardening, performance tuning, testing, deployment
   - **Troubleshooting** -- Load `references/diagnostics.md` for common errors, middleware ordering issues, DI resolution failures, performance profiling
   - **Minimal APIs** -- Use the `aspnet-minimal-apis` skill for deep Minimal API patterns, parameter binding, endpoint filters, organizing at scale
   - **Version-specific** -- Read the matching version reference (see Version-specific guidance below)

2. **Identify version** -- Determine the target .NET version from the project's `<TargetFramework>` (net8.0, net9.0, net10.0, net11.0), `global.json`, or explicit mention. Default to .NET 10 LTS for new projects; choose .NET 11 when the project needs its features (both reach end of support on November 14, 2028). Always flag net8.0 and net9.0 as unsupported.

3. **Load context** -- Read the relevant reference file before answering.

4. **Analyze** -- Apply ASP.NET Core-specific reasoning. Consider middleware order, DI lifetimes, Kestrel configuration, and the controller vs Minimal API trade-off.

5. **Recommend** -- Provide concrete C# code examples with explanations. Always qualify trade-offs.

6. **Verify** -- Suggest validation steps: `dotnet build`, `dotnet test`, checking middleware order, DI scope validation.

## Core Architecture

### Request Pipeline

Every HTTP request flows through a linear chain of middleware components. Each component receives `HttpContext`, optionally calls `next()`, and can act on both the request (inbound) and response (outbound).

```csharp
var app = builder.Build();

app.UseExceptionHandler("/error");     // 1. Must be FIRST
app.UseHsts();                          // 2. Strict-Transport-Security
app.UseHttpsRedirection();              // 3. Before auth
app.UseStaticFiles();                   // 4. Before routing (no auth overhead)
app.UseRouting();                       // 5. Before CORS, Auth, Endpoints
app.UseCors("MyPolicy");               // 6. After routing, before auth
app.UseAuthentication();                // 7. Identify user
app.UseAuthorization();                 // 8. Check permissions
app.MapControllers();                   // 9. Endpoints
```

**Critical ordering rules:**
- `UseExceptionHandler` first -- catches all downstream exceptions
- `UseStaticFiles` before `UseRouting` -- avoids routing overhead for static content
- `UseRouting` before `UseCors` -- CORS needs the matched endpoint
- `UseCors` before `UseAuthentication` -- preflight OPTIONS must not require auth
- `UseAuthentication` before `UseAuthorization` -- identity before permissions

### Dependency Injection

Built-in DI container (`Microsoft.Extensions.DependencyInjection`) with three lifetimes:

```csharp
services.AddTransient<IEmailSender, SmtpEmailSender>();   // New instance every request
services.AddScoped<IOrderRepo, EfOrderRepo>();             // One per HTTP request
services.AddSingleton<IMemoryCache, MemoryCache>();        // One for app lifetime
```

**Captive dependency trap:** Never inject Scoped/Transient into Singleton -- the short-lived service gets captured for the app's lifetime. Enable scope validation:

```csharp
builder.Host.UseDefaultServiceProvider(options =>
{
    options.ValidateScopes = true;
    options.ValidateOnBuild = true;
});
```

### Kestrel Server

Cross-platform, high-performance web server. Always the "inner" server behind a reverse proxy in production:

```
Client -> [Reverse Proxy: Nginx/IIS/YARP] -> [Kestrel] -> ASP.NET Core Pipeline
```

Supports HTTP/1.1, HTTP/2 (default with TLS), and HTTP/3 (QUIC, .NET 7+).

### Routing

Endpoint routing decouples route matching (`UseRouting`) from execution. Middleware between routing and endpoints can inspect `HttpContext.GetEndpoint()` metadata.

**Attribute routing (controllers):**
```csharp
[ApiController]
[Route("api/[controller]")]
public class OrdersController : ControllerBase
{
    [HttpGet("{id:int}")]
    public async Task<IActionResult> GetById(int id) => Ok();
}
```

**Minimal API routing:**
```csharp
var orders = app.MapGroup("/api/orders").RequireAuthorization();
orders.MapGet("/{id:int}", (int id, IOrderService svc) =>
    svc.GetById(id) is Order o ? Results.Ok(o) : Results.NotFound());
```

## Controllers vs Minimal APIs

| Dimension | Controllers | Minimal APIs |
|---|---|---|
| **Performance** | Slightly higher overhead | Faster startup and throughput |
| **Organization** | Natural grouping per class | Route groups + extension methods |
| **Filter pipeline** | Full MVC filters (auth, resource, action, exception, result) | Endpoint filters only (lighter) |
| **Validation** | Auto via `[ApiController]` | Manual (.NET 6-9); auto with `AddValidation()` in .NET 10+ (async validators in .NET 11) |
| **AOT support** | Not supported | Full (with RDG) |
| **OpenAPI** | Attributes + ApiExplorer | Built-in `AddOpenApi()` (.NET 9+) |

**Use Controllers when:** custom model binders, full MVC filter pipeline, large teams with MVC experience.
**Use Minimal APIs when:** New projects, microservices, performance-critical, Native AOT required.

Both coexist in the same app -- migrate incrementally.

## Key Patterns

### Error Handling with ProblemDetails

```csharp
// Register ProblemDetails service
builder.Services.AddProblemDetails(options =>
{
    options.CustomizeProblemDetails = ctx =>
    {
        ctx.ProblemDetails.Extensions["traceId"] =
            Activity.Current?.Id ?? ctx.HttpContext.TraceIdentifier;
    };
});

// IExceptionHandler (.NET 8+) -- structured exception handling
public class GlobalExceptionHandler : IExceptionHandler
{
    public async ValueTask<bool> TryHandleAsync(
        HttpContext httpContext, Exception exception, CancellationToken ct)
    {
        httpContext.Response.StatusCode = 500;
        await httpContext.Response.WriteAsJsonAsync(new ProblemDetails
        {
            Title = "Internal Server Error",
            Status = 500
        }, ct);
        return true;
    }
}

builder.Services.AddExceptionHandler<GlobalExceptionHandler>();
app.UseExceptionHandler(_ => { });
```

### Configuration with Options Pattern

```csharp
// Bind configuration section to strongly-typed options
builder.Services.AddOptions<OrderServiceOptions>()
    .Bind(builder.Configuration.GetSection("OrderService"))
    .ValidateDataAnnotations()
    .ValidateOnStart();

// IOptions<T>      -- Singleton, reads once at startup
// IOptionsSnapshot  -- Scoped, re-reads per request
// IOptionsMonitor   -- Singleton, reflects changes via OnChange callback
```

### Model Binding

Controllers use `[FromBody]`, `[FromQuery]`, `[FromRoute]`, `[FromHeader]`, `[FromForm]`, `[FromServices]`. The `[ApiController]` attribute enables automatic inference and 400 responses on invalid model state.

Minimal APIs infer binding sources automatically: route template parameters from route, simple types from query string, complex types from body JSON, registered services from DI.

### Filters (Controller Pipeline)

```
Request ->
  [Authorization Filters]
  [Resource Filters - Before]
    [Model Binding]
  [Action Filters - Before]
    [Action Method]
  [Action Filters - After]
  [Result Filters - Before/After]
<- Response
  [Exception Filters]
```

### Keyed DI Services (.NET 8+)

```csharp
builder.Services.AddKeyedSingleton<ICache, MemoryCache>("memory");
builder.Services.AddKeyedSingleton<ICache, RedisCache>("redis");

app.MapGet("/data", ([FromKeyedServices("redis")] ICache cache) =>
    cache.Get("key"));
```

## Version-specific guidance

Read the matching reference when the question involves features introduced in a specific .NET release:

| Version | Status | Reference | What's version-specific |
|---|---|---|---|
| .NET 8 | **End of support** Nov 10, 2026 (final patch 8.0.34) | `references/versions/dotnet-8.md` | Native AOT, Identity API, output caching, keyed DI, IExceptionHandler, metrics |
| .NET 9 | **End of support** Nov 10, 2026 (final patch 9.0.23) | `references/versions/dotnet-9.md` | Built-in OpenAPI, HybridCache, MapStaticAssets, SignalR AOT |
| .NET 10 | LTS (Nov 2025 - Nov 14, 2028) | `references/versions/dotnet-10.md` | OpenAPI 3.1, built-in validation, SSE TypedResults, Aspire 13, .NET 8 migration |
| .NET 11 | STS, latest release (Nov 10, 2026 - Nov 14, 2028) | `references/versions/dotnet-11.md` | Automatic CSRF protection, async validation, OpenAPI 3.2 default, zstd, native OpenTelemetry tags, C# 15 unions |

**Enterprise migration path:** .NET 8 or 9 -> .NET 10 LTS now, because neither receives security patches. .NET 11 is STS but ends on the same day as .NET 10, so going straight to it costs no support time.

## Feature Skills

| Topic | Skill |
|---|---|
| Minimal APIs deep dive (parameter binding, filters, route groups, organizing at scale, controllers vs minimal) | `aspnet-minimal-apis` |

## Hosting Models

| Model | Server | Use Case |
|---|---|---|
| In-process (IIS) | IISHttpServer | Windows/IIS, highest throughput |
| Out-of-process (IIS) | Kestrel behind IIS | Process isolation |
| Self-hosted | Kestrel behind Nginx/YARP | Linux, containers |
| Docker | Kestrel | Cloud-native, Kubernetes |

**Docker default port changed to 8080 in .NET 8** (non-root). Use `ASPNETCORE_HTTP_PORTS=8080`.

**IIS hosts need Windows updates too.** Updating the .NET runtime does not patch IIS, HTTP.sys, or .NET Framework. For the December 2026 IIS flaws, read "Patching IIS Hosts" in `references/architecture.md`.

## Official Vendor Sources
Cite and fetch only these domains for ASP.NET Core; anything else needs owner vetting.
- Vendor: Microsoft (.NET / ASP.NET Core)
- Domains: `learn.microsoft.com`, `devblogs.microsoft.com`, `support.microsoft.com`, `github.com/dotnet`, `msrc.microsoft.com`, `www.microsoft.com/en-us/security/blog`
- Key pages: https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/default-settings, https://learn.microsoft.com/en-us/aspnet/core/fundamentals/servers/kestrel/endpoints, https://devblogs.microsoft.com/dotnet/post-quantum-cryptography-in-dotnet/, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, .NET 10 ships `MLKem`, `MLDsa` (stable) and `SlhDsa`, `CompositeMLDsa` (experimental) on Windows 11 (Nov 2025+) and Linux with OpenSSL 3.5+; Kestrel TLS key exchange is decided by the OS: OpenSSL 3.5+ offers hybrid `X25519MLKEM768` by default, Windows SChannel supports `x25519_mlkem768` only on recent builds and not by default.

- Always check `MLKem.IsSupported` / `MLDsa.IsSupported` before using PQC APIs; availability depends on OS and OpenSSL, not just the target framework.
- Always restrict Kestrel to TLS 1.3 where clients allow; hybrid ML-KEM groups are TLS 1.3 only.
- Never deploy ML-DSA certificates on public endpoints; browsers and public CAs do not accept them. Use them only for internal mTLS/private PKI.
- Keep JWT signing keys asymmetric, short-lived, and rotated through JWKS; ML-DSA for JOSE is RFC 9964 but `Microsoft.IdentityModel` support is unconfirmed.

Read `references/encryption.md` for storage (Data Protection key ring) and transport (Kestrel/proxy/HttpClient) encryption, PQ status, actions and sources; read `references/pqc-security.md` for the exposure inventory, SChannel group policy and Linux OpenSSL configuration, ML-DSA certificate creation, and handshake verification.

## Cross-Version Feature Matrix

| Feature | .NET 8 | .NET 9 | .NET 10 | .NET 11 |
|---|---|---|---|---|
| Minimal APIs + Route Groups | Yes | Yes | Yes | Yes |
| Keyed DI | Yes | Yes | Yes | Yes |
| Native AOT (Minimal APIs) | Partial | Partial | Expanded | Expanded |
| Built-in OpenAPI | No | Yes (3.0) | Yes (3.1 + YAML) | Yes (3.2 default) |
| Built-in Validation (Minimal) | No | No | Yes | Yes (+ async, localized) |
| Automatic CSRF protection (Fetch Metadata) | No | No | No | Yes |
| HybridCache | No | Stable (package 9.3+) | Stable | Stable |
| IExceptionHandler | Yes | Yes | Yes | Yes |
| Server-Sent Events | No | No | Yes | Yes (typed in OpenAPI) |
| Zstandard compression | No | No | No | Yes |
| HTTP/3 | Stable | Stable | Stable | Stable |

## Reference Files

Load these for deep knowledge on specific topics:

- `references/architecture.md` -- Middleware pipeline internals, DI container patterns, Kestrel configuration, routing engine, filter pipeline, hosting models. **Load when:** architecture questions, middleware ordering, DI lifetime issues, Kestrel tuning, reverse proxy setup.
- `references/best-practices.md` -- Configuration patterns, security hardening, performance tuning, testing strategies, deployment patterns. **Load when:** "how should I configure", security review, performance optimization, CI/CD setup.
- `references/diagnostics.md` -- Common errors and fixes, middleware ordering bugs, DI resolution failures, authentication debugging, performance profiling. **Load when:** troubleshooting errors, debugging auth issues, diagnosing performance problems.
- `references/encryption.md` -- Data Protection key ring storage and at-rest protection, Kestrel TLS defaults, mTLS, proxy termination, PQ status, actions, sources. **Load when:** encryption at rest/in transit, key ring, TLS configuration, or compliance questions.
- `references/pqc-security.md` -- Post-quantum cryptography: quantum exposure inventory, vendor PQC status by version, hybrid ML-KEM TLS configuration, verification commands, interim hardening, sources. **Load when:** PQC, quantum-safe, ML-KEM/ML-DSA, X25519MLKEM768, or TLS hardening questions.

## Diagnostic Scripts

Ready-made dotnet CLI audit (read-only) in `scripts/`.

- `scripts/01-project-audit.sh` -- Target frameworks, vulnerable/deprecated/outdated packages, build health
