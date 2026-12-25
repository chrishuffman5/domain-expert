# SignalR Best Practices

## Authentication

### JWT Bearer Token

Browser clients pass the JWT in the query string for WebSockets and SSE, because browser APIs cannot set headers there. .NET and Java clients send it in the `Authorization` header:

```csharp
builder.Services.AddAuthentication(JwtBearerDefaults.AuthenticationScheme)
    .AddJwtBearer(options =>
    {
        options.Events = new JwtBearerEvents
        {
            OnMessageReceived = context =>
            {
                var token = context.Request.Query["access_token"];
                if (!string.IsNullOrEmpty(token) && context.Request.Path.StartsWithSegments("/hubs"))
                    context.Token = token;
                return Task.CompletedTask;
            }
        };
    });
```

JavaScript client:
```typescript
const connection = new signalR.HubConnectionBuilder()
    .withUrl("/hubs/chat", { accessTokenFactory: () => getToken() })
    .build();
```

**Warning:** Query string tokens appear in logs. Restrict extraction to hub paths only.

### Cookie Authentication

Cookies flow automatically for same-origin. No additional SignalR config needed.

### Hub Authorization

```csharp
[Authorize] public class ChatHub : Hub { }
[Authorize("AdminOnly")] public class AdminHub : Hub { }
```

Method-level: `[Authorize("Administrators")]` on individual hub methods.

### Custom User ID Provider

```csharp
public class EmailUserIdProvider : IUserIdProvider
{
    public string GetUserId(HubConnectionContext connection)
        => connection.User?.FindFirst(ClaimTypes.Email)?.Value!;
}
builder.Services.AddSingleton<IUserIdProvider, EmailUserIdProvider>();
```

### Token Expiry on Long-Lived Connections

WebSocket connections remain authenticated after JWT expires. Options:
- `CloseOnAuthenticationExpiration = true` in the `MapHub` options (default `false`): closes the connection on expiry
- .NET 11+: authentication refresh (below), which renews the token without dropping the connection
- Implement per-message validation in hub filter
- Client-side: watch for close event and reconnect with fresh token

### Authentication Refresh (.NET 11+)

```csharp
app.MapHub<ChatHub>("/hubs/chat", options =>
{
    options.EnableAuthenticationRefresh = true;
    options.CloseOnAuthenticationExpiration = true; // close connections that did not refresh in time
});
```

```typescript
const connection = new signalR.HubConnectionBuilder()
    .withUrl("/hubs/chat", { accessTokenFactory: () => getToken() })
    .withAuthenticationRefresh({ enableAutoRefresh: true, refreshBeforeExpirationInMilliseconds: 120_000 })
    .build();
```

- The server exposes a `/refresh` route next to `/negotiate`. Allow it through reverse proxies, WAFs and route-scoped CORS or authorization policies, or every refresh fails.
- The refreshed principal must map to the same SignalR user; otherwise the server answers 403.
- Use `OnAuthenticationRefresh` to inspect or reject the new identity.

## Azure SignalR Service

Managed service that handles connection management and scaling:

```csharp
// Prefer Entra ID (managed identity) over an access key in the connection string
builder.Services.AddSignalR().AddAzureSignalR(options =>
{
    options.Endpoints =
    [
        new ServiceEndpoint(new Uri("https://<resource-name>.service.signalr.net"), new ManagedIdentityCredential())
    ];
});
```

An access-key connection string (`Endpoint=...;AccessKey=...;Version=1.0;`) still works. Keep it in a secret store and rotate it.

### Benefits
- Scales to 1M concurrent connections per resource (Premium_P2, 1,000 units)
- No sticky sessions needed
- Serverless mode for event-driven architectures
- Built-in metrics and diagnostics

### Connection Modes
- **Default**: server maintains persistent connection to Azure SignalR Service
- **Serverless**: Azure SignalR Service receives REST API calls; no persistent server connection

### Pricing Considerations
- Standard (S1) tier: up to 100 units, each unit supports up to 1,000 concurrent connections
- Premium P1: up to 100 units; Premium P2: 100 to 1,000 units
- Autoscale is a Premium feature

## Redis Backplane

For self-hosted scaling in your own datacenter. For apps hosted on Azure, Microsoft recommends Azure SignalR Service instead:

```csharp
builder.Services.AddSignalR().AddStackExchangeRedis("redis-connection-string", options =>
{
    options.Configuration.ChannelPrefix = RedisChannel.Literal("ChatApp");
});
```

### Redis Backplane Characteristics
- All messages published to Redis Pub/Sub
- All server instances subscribe and forward to local connections
- Adds latency (Redis round-trip)
- No message persistence -- lost if Redis is down
- Sticky sessions stay required, unless all clients use WebSockets only with `SkipNegotiation`
- Keep Redis in the same datacenter as the app; network latency limits throughput
- Redis is the only backplane Microsoft ships. SQL Server and other backplanes are third-party packages

## Reconnection

### JavaScript Client

```typescript
const connection = new signalR.HubConnectionBuilder()
    .withUrl("/chathub")
    .withAutomaticReconnect([0, 2000, 10000, 30000])
    .build();

connection.onreconnecting((error) => {
    console.warn("Reconnecting...", error);
});

connection.onreconnected((connectionId) => {
    console.log("Reconnected:", connectionId);
    // Re-join groups, refresh state
});

connection.onclose((error) => {
    console.error("Connection closed permanently:", error);
    // Implement manual reconnect with backoff
});
```

### .NET Client

```csharp
connection.Reconnecting += error => { /* update UI */ return Task.CompletedTask; };
connection.Reconnected += connectionId => { /* re-join groups */ return Task.CompletedTask; };
connection.Closed += async (error) => {
    await Task.Delay(new Random().Next(0, 5) * 1000);
    await connection.StartAsync();
};
```

### Server-Side Group Re-Join

Groups do not persist across reconnects. Persist membership and re-join:
```csharp
public override async Task OnConnectedAsync()
{
    var userId = Context.UserIdentifier;
    var groups = await _groupStore.GetGroupsForUser(userId);
    foreach (var group in groups)
        await Groups.AddToGroupAsync(Context.ConnectionId, group);
    await base.OnConnectedAsync();
}
```

## Performance

### MessagePack Protocol

Binary format with smaller messages than JSON. Use for high-throughput scenarios, and measure the gain on your own payloads.

### Limit Message Size

```csharp
builder.Services.AddSignalR(options =>
{
    options.MaximumReceiveMessageSize = 32 * 1024; // 32KB default
});
```

### Connection Throttling

```csharp
// A hub option, not a MapHub option
builder.Services.AddSignalR(options =>
{
    options.MaximumParallelInvocationsPerClient = 1; // default: one invocation at a time per client
});
```

### Keep-Alive and Timeout

```csharp
builder.Services.AddSignalR(options =>
{
    options.KeepAliveInterval = TimeSpan.FromSeconds(15);
    options.ClientTimeoutInterval = TimeSpan.FromSeconds(30);
});
```

### Skip Negotiation

Eliminates the `/negotiate` round-trip. Only works with WebSocket transport.

## Security

### CORS Configuration

```csharp
builder.Services.AddCors(options =>
{
    options.AddPolicy("SignalR", policy =>
    {
        policy.WithOrigins("https://app.example.com")
              .AllowAnyHeader()
              .AllowAnyMethod()
              .AllowCredentials();
    });
});
app.UseCors("SignalR");
```

### Rate Limiting

Implement via Hub Filter:
```csharp
public class RateLimitFilter : IHubFilter
{
    public async ValueTask<object?> InvokeMethodAsync(
        HubInvocationContext ctx, Func<HubInvocationContext, ValueTask<object?>> next)
    {
        if (IsRateLimited(ctx.Context.ConnectionId))
            throw new HubException("Rate limit exceeded");
        return await next(ctx);
    }
}
```

### Input Validation

Validate all hub method parameters. Do not trust client input. Use model validation or manual checks in hub methods.

## .NET Version Specifics

### .NET 8 (end of life 2026-11-10)
- Keyed services in hub methods (`[FromKeyedServices]`)
- Stateful reconnect (`AllowStatefulReconnects`, `withStatefulReconnect`)

### .NET 9 (end of life 2026-11-10)
- Trimming and Native AOT support, JSON protocol only. Strongly typed hubs are unsupported with AOT, and streaming methods cannot use `IAsyncEnumerable<T>` or `ChannelReader<T>` of a value type
- Polymorphic hub method arguments
- `ActivitySource` tracing for hub invocations: `Microsoft.AspNetCore.SignalR.Server` and `Microsoft.AspNetCore.SignalR.Client`

### .NET 10 (LTS, supported until 2028-11-14)
- The ASP.NET Core 10 release notes list no new SignalR features

### .NET 11 (STS, supported until 2028-11-14)
- Authentication refresh without reconnecting (see above)
- Client cancellation of non-streaming `InvokeAsync` calls
- C# union types as hub arguments and results, JSON protocol only
