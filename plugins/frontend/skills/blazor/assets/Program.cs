// Program.cs -- Blazor Web App server project, .NET 11 (notes for 8, 9, 10)
// Static SSR + Interactive Server + Interactive WebAssembly (Auto).
// App, IWeatherService, ApiClient and BlazorApp.Client are placeholders for your own types.
// Packages: Microsoft.AspNetCore.Components.WebAssembly.Server,
//           Microsoft.AspNetCore.Authentication.OpenIdConnect

using BlazorApp.Components;
using Microsoft.AspNetCore.Components.Server;

var builder = WebApplication.CreateBuilder(args);

// -- Razor components ----------------------------------------------------------
builder.Services.AddRazorComponents()
    .AddInteractiveServerComponents(options =>           // @rendermode InteractiveServer
    {
        // Circuit state persistence is on by default (.NET 10+); in memory unless HybridCache is registered.
        options.PersistedCircuitInMemoryMaxRetained = 1000;                  // .NET 10+, default 1,000
        options.PersistedCircuitInMemoryRetentionPeriod = TimeSpan.FromHours(2); // .NET 10+, default 2 h
        options.DisconnectedCircuitRetentionPeriod = TimeSpan.FromMinutes(3);
    })
    .AddHubOptions(options =>                            // SignalR limits for the Blazor hub only
    {
        options.MaximumReceiveMessageSize = 32 * 1024;   // default 32 KB; raising it widens DoS exposure
        options.ClientTimeoutInterval = TimeSpan.FromSeconds(30);
    })
    .AddInteractiveWebAssemblyComponents()               // @rendermode InteractiveWebAssembly
    .AddAuthenticationStateSerialization();              // .NET 9+: auth state to the WASM client

// Multi-server circuit persistence: register HybridCache with a distributed backend, e.g.
// builder.Services.AddStackExchangeRedisCache(o => o.Configuration = "...");
// builder.Services.AddHybridCache();                   // see references/versions/dotnet-10.md

// -- Authentication ------------------------------------------------------------
builder.Services.AddCascadingAuthenticationState();
builder.Services.AddAuthentication(options =>
{
    options.DefaultScheme = "Cookies";
    options.DefaultChallengeScheme = "oidc";
})
    .AddCookie("Cookies")
    .AddOpenIdConnect("oidc", options =>
    {
        // Configure the provider (Entra ID, Auth0, Keycloak, ...). Read secrets from configuration.
    });
builder.Services.AddAuthorization();

// -- Application services ------------------------------------------------------
builder.Services.AddScoped<IWeatherService, WeatherService>();   // per circuit / per request
builder.Services.AddHttpClient<ApiClient>(client =>              // server-side calls to a backend API
    client.BaseAddress = new Uri(builder.Configuration["ApiBase"]!));

// -- Azure SignalR Service (package Microsoft.Azure.SignalR) -------------------
// builder.Services.AddSignalR().AddAzureSignalR();

var app = builder.Build();

// -- Middleware pipeline -------------------------------------------------------
if (!app.Environment.IsDevelopment())
{
    app.UseExceptionHandler("/Error", createScopeForErrors: true);
    app.UseHsts();
}

app.UseStatusCodePagesWithReExecute("/not-found", createScopeForStatusCodePages: true); // .NET 10+ template
app.UseHttpsRedirection();

app.UseAuthentication();
app.UseAuthorization();
// Required on .NET 8-10 (after authentication/authorization). Optional on .NET 11: automatic
// CSRF protection covers Blazor SSR forms and the template no longer calls it.
app.UseAntiforgery();

app.MapStaticAssets();                                   // .NET 9+; on .NET 8 use app.UseStaticFiles()

// -- Blazor endpoint mapping ---------------------------------------------------
app.MapRazorComponents<App>()
    .AddInteractiveServerRenderMode()
    .AddInteractiveWebAssemblyRenderMode()
    .AddAdditionalAssemblies(typeof(BlazorApp.Client._Imports).Assembly);  // routable components in the client

// -- Additional API endpoints --------------------------------------------------
app.MapGet("/api/weather", async (IWeatherService svc) =>
    await svc.GetForecastAsync());

app.Run();
