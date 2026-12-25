# ASP.NET Core on .NET 11 STS

This reference covers ASP.NET Core on .NET 11, a Standard Term Support release (GA November 10, 2026; patch 11.0.1 on December 8, 2026; end of support November 14, 2028). It covers only what is new or changed relative to .NET 10.

For foundational ASP.NET Core knowledge (middleware pipeline, DI, Kestrel, routing, controllers vs Minimal APIs), see the `aspnet-core` skill's SKILL.md.

**Choosing 10 or 11:** .NET 10 LTS and .NET 11 STS reach end of support on the same day, so the LTS label gives .NET 10 no extra time. Prefer .NET 10 when dependencies have not yet shipped `net11.0` support; prefer .NET 11 when its features below matter.

## Security

### Automatic CSRF Protection (new default)

Apps built with `WebApplication.CreateBuilder` get cross-origin CSRF protection without any registration. The middleware runs after authentication and authorization, issues no tokens, and records a verdict that form-consuming components enforce with `400 Bad Request`.

| Request | Verdict |
|---|---|
| `Sec-Fetch-Site: same-origin` or `none` | Allowed |
| Origin trusted by a matching CORS policy with an allowed origin **and** `AllowCredentials()` | Allowed |
| Any other `Sec-Fetch-Site` value (`same-site`, `cross-site`) | Denied |
| No `Sec-Fetch-Site`, `Origin` matches the request host | Allowed |
| Neither header (curl, mobile apps, server-to-server) | Allowed |

- A form posted from `app.contoso.com` to `api.contoso.com` is `same-site`, not `same-origin`, so it is **rejected by default**. Trust the origin with a credentialed CORS policy.
- Prefer per-endpoint opt-outs. The global switch is the `DisableCsrfProtection` configuration key (`ASPNETCORE_DisableCsrfProtection=true`).
- Replace the rules by registering your own `ICsrfProtection`.
- `UseAntiforgery()` still works and still issues tokens. Blazor SSR apps that do **not** call it no longer emit or validate tokens; they rely on this middleware instead.

### Other Security Changes

- **mTLS:** `SslStream` servers no longer download missing intermediate certificates (AIA) when validating client certificates. Clients must send the full chain, or the server supplies intermediates through `CertificateChainPolicy.ExtraStore`.
- **Passkeys:** `PasskeySignInAsync` now enforces lockout and email, phone and account confirmation, and can return `LockedOut` or `NotAllowed`.
- **Identity:** external login provider names and keys must match exactly (ordinal), not by database collation.
- **OpenID Connect:** when `max_age` is sent, the handler validates `auth_time`.
- **Kestrel:** HTTP/2 and HTTP/3 requests carrying `Proxy-Connection`, `Keep-Alive`, `Transfer-Encoding` or `Upgrade` are rejected. An HTTP/1.1 request with both `Content-Length` and `Transfer-Encoding` is served and then the connection is closed.
- **Device Bound Session Credentials:** `AddDeviceBoundSession(...)` in the prerelease `Microsoft.AspNetCore.Authentication.DeviceBoundSessions` package. Experimental; do not depend on it in production.

## Minimal APIs

### Async Validation

```csharp
public sealed class UniqueEmailAttribute : AsyncValidationAttribute
{
    // The synchronous path is abstract; throw when the rule is async-only.
    protected override ValidationResult? IsValid(object? value, ValidationContext context) =>
        throw new InvalidOperationException("Validate this attribute with IsValidAsync.");

    protected override async Task<ValidationResult?> IsValidAsync(
        object? value, ValidationContext context, CancellationToken cancellationToken)
    {
        var users = context.GetRequiredService<IUserService>();
        return value is string email && await users.EmailExistsAsync(email, cancellationToken)
            ? new ValidationResult("That email is already registered.")
            : ValidationResult.Success;
    }
}

builder.Services.AddValidation(); // runs sync and async validators before the handler
```

For rules that span properties, implement `IAsyncValidatableObject.ValidateAsync` (returns `IAsyncEnumerable<ValidationResult>`) and throw from the synchronous `Validate`.

**Localized messages:** call `AddLocalization()` and `AddValidation()`; `ErrorMessage` and `[Display(Name)]` values become resource keys.

### Binding, Filters, Routing

- Endpoint filters now run even when parameter binding fails; read `HttpContext.Response.StatusCode == 400` to return your own body.
- `[ShortCircuit]` (optionally with a status code) works on Minimal API endpoints and MVC controllers:

```csharp
app.MapGet("/health", [ShortCircuit] () => "Healthy");
```

- C# 15 union types work in JSON bodies (System.Text.Json), MVC, and SignalR's JSON protocol. They are not supported for route, query, header or form binding.

```csharp
public union UnionIntString(int, string);
app.MapGet("/value", () => new UnionIntString(42));
```

## OpenAPI

- **OpenAPI 3.2 is the default** (3.1 in .NET 10). Pin the version when tooling lags:

```csharp
builder.Services.AddOpenApi(options =>
    options.OpenApiVersion = Microsoft.OpenApi.OpenApiSpecVersion.OpenApi3_1);
```

- `Microsoft.OpenApi` moved from 2.x to **3.x** (source breaking): update document, operation and schema transformers that set extensions or walk schemas.
- SSE endpoints returning `SseItem<T>` through `TypedResults.ServerSentEvents` get a typed `itemSchema`.
- HTTP QUERY endpoints (`MapMethods("/search", ["QUERY"], ...)`) appear as `query` operations in 3.2 documents.
- Several `Produces`/`[ProducesResponseType]` declarations for one status code are all emitted, instead of only one.
- `[Obsolete]` becomes `deprecated: true` for operations, schemas and properties.
- `<OpenApiGenerationEnvironment>` selects the host environment for build-time generation.

## SignalR

- **Authentication refresh:** set `EnableAuthenticationRefresh = true` in `MapHub` options so a connection survives access-token expiry. The .NET client refreshes automatically; configure it with `WithAuthenticationRefresh`.
- **Cancel hub invocations:** cancelling the token passed to `InvokeAsync` now triggers the hub method's `CancellationToken` for non-streaming calls too.

## Observability and Performance

- **Native OpenTelemetry tags:** the HTTP server activity carries the semantic-convention attributes. Subscribe with `.AddSource("Microsoft.AspNetCore")`; `OpenTelemetry.Instrumentation.AspNetCore` is no longer required for them. Upgrade that package if you keep it, or tags may be duplicated. `Activity.StatusDescription` is no longer set on unhandled exceptions.
- **Zstandard:** response compression and request decompression support zstd, enabled by default. Tune it with `ZstandardCompressionProviderOptions`.
- **Output caching:** `IOutputCachePolicyProvider` resolves policies dynamically, for example per tenant.
- **Kestrel:** faster handling of malformed requests, earlier HTTP/3 request processing, `ITlsHandshakeFeature.Exception` for failed handshakes, and `RequestHeadersTimeout` applied to trailers.
- **Runtime async:** the shared framework is compiled with it; no code change needed.
- **MCP server template:** `dotnet new mcpserver` ships in the SDK.

## C# 15

`net11.0` projects default to C# 15: union types, `closed` hierarchies with exhaustive `switch`, collection expression arguments (`[with(capacity: 10), .. items]`), extension indexers, and labeled `break`/`continue`.

## Migration from .NET 10

1. Set `<TargetFramework>net11.0</TargetFramework>` and the SDK in `global.json` to `11.0.100` or later.
2. Move `Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore.*` and `Microsoft.Extensions.*` packages to 11.0.x.
3. Test every cross-origin form post, then fix trust through CORS.
4. Work through the table below.

| Change | Type | Action |
|---|---|---|
| Automatic CSRF protection | Behavioral | Trust cross-origin form clients through CORS, or opt endpoints out |
| OpenAPI 3.2 default, `Microsoft.OpenApi` 3.x | Behavioral / source | Pin 3.1 if needed; update transformers |
| SqlClient 7.x: Entra ID authentication in a separate package | Runtime | Add `Microsoft.Data.SqlClient.Extensions.Azure` for `Authentication=Active Directory *` |
| `Microsoft.AspNetCore.ConcurrencyLimiter` removed | Source | Use `AddRateLimiter` with `AddConcurrencyLimiter` |
| MVC compatibility options removed | Source | Delete the obsolete options |
| Response compression always sends `Vary: Accept-Encoding` | Behavioral | Check cache keys |
| `IHost.RunAsync`/`StopAsync` throw when a `BackgroundService` fails | Behavioral | Handle the exception; expect a non-zero exit |
| OpenTelemetry tags on by default | Behavioral | Check span enrichers and metric cardinality (`error.type`) |
| Minimum hardware requirements raised | Runtime | Check old build agents and VMs |

## Compatibility

- **STS:** Supported until November 14, 2028
- **TFM:** `net11.0`
- **C# version:** C# 15

## Sources

- https://learn.microsoft.com/en-us/aspnet/core/release-notes/aspnetcore-11
- https://learn.microsoft.com/en-us/aspnet/core/breaking-changes/11/overview
- https://learn.microsoft.com/en-us/aspnet/core/migration/100-to-110
- https://learn.microsoft.com/en-us/aspnet/core/security/anti-request-forgery
- https://learn.microsoft.com/en-us/dotnet/csharp/whats-new/csharp-15
- https://github.com/dotnet/core/blob/main/releases.md
