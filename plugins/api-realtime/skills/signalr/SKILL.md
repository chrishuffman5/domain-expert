---
name: signalr
description: "ASP.NET Core SignalR covering .NET 10 LTS and .NET 11. Deep expertise in hubs, transport negotiation, groups, streaming, authentication, Azure SignalR Service, Redis backplane, MessagePack, and scaling patterns. Use for \"SignalR\", \"hub\", \"HubContext\", \"SignalR group\", \"SignalR streaming\", \"Azure SignalR Service\", \"SignalR backplane\", \"SignalR Redis\", \"SignalR authentication\", \"SignalR reconnect\", \"MessagePack\", \"SignalR scale-out\", \"strongly typed hub\", \"IHubContext\", \"SignalR .NET\", \"Hub filter\". Do NOT use for general ASP.NET Core framework questions unrelated to real-time hubs (middleware, minimal APIs, EF Core) — use the `aspnet-core` skill in the `backend` plugin for that."
license: MIT
---

# SignalR (.NET 10 and 11)

This skill covers ASP.NET Core SignalR, Microsoft's real-time communication library for .NET. It targets the supported releases, .NET 10 and .NET 11. It has deep knowledge of:

- Hub model: methods, strongly-typed hubs, client targeting, lifecycle
- Transport negotiation: WebSocket > SSE > Long Polling
- Groups, user targeting, and connection management
- Streaming: `IAsyncEnumerable<T>`, `ChannelReader<T>` (server and client)
- Authentication: JWT, cookies, custom user ID providers
- Scale-out: Redis backplane, Azure SignalR Service
- Stateful reconnect (.NET 8+) and authentication refresh (.NET 11+)
- Hub protocols: JSON (default), MessagePack (binary)
- Hub filters (`IHubFilter`) for cross-cutting concerns
- `IHubContext<T>` for sending messages from outside hubs

## Current Versions (checked 2026-12-25)

| Component | Latest | Support |
|---|---|---|
| .NET 11 | 11.0.1 (2026-12-08) | STS, until 2028-11-14 |
| .NET 10 | 10.0.16 | LTS, until 2028-11-14 |
| .NET 9 and .NET 8 | 9.0.23 and 8.0.34 | **End of life since 2026-11-10**; upgrade |
| `@microsoft/signalr` (JS/TS client) | 11.0.0 | |
| `Microsoft.Azure.SignalR` (Azure SDK) | 1.34.2 | |

SignalR itself ships in the ASP.NET Core shared framework, so patching .NET patches the server.

## How to Approach Tasks

1. **Classify** the request:
   - **Architecture / hub design** -- Load `references/architecture.md` for hub model, transports, protocols, lifecycle, streaming
   - **Performance / scaling** -- Load `references/best-practices.md` for Azure SignalR Service, Redis backplane, reconnection, security
   - **Troubleshooting** -- Load `references/diagnostics.md` for connection failures, transport issues, auth problems, scaling issues
   - **Cross-technology comparison** -- Read the `overview` skill for SignalR vs Socket.IO, WebSocket, SSE

2. **Gather context** -- .NET version, transport in use, scaling approach (single server vs Azure SignalR Service vs Redis), authentication method

3. **Analyze** -- Apply SignalR-specific reasoning: hub lifecycle (transient), group persistence, transport fallback behavior, backplane latency.

4. **Recommend** -- Provide C# code, JavaScript client code, and Azure configuration.

## Core Architecture

### Hub Model

Hubs are the central abstraction. Server defines methods callable by clients and vice versa. Hubs are **transient** -- do NOT store state in hub properties.

```csharp
var builder = WebApplication.CreateBuilder(args);
builder.Services.AddSignalR();
var app = builder.Build();
app.MapHub<ChatHub>("/chathub");
```

### Transport Negotiation

Priority: WebSocket (preferred) > SSE > Long Polling. Skip negotiation for performance:
```csharp
options.SkipNegotiation = true;
options.Transports = HttpTransportType.WebSockets;
```

### Client Targeting

`Clients.All`, `Clients.Caller`, `Clients.Others`, `Clients.Client(id)`, `Clients.Group(name)`, `Clients.User(userId)`, `Clients.OthersInGroup(name)`.

### Hub Protocols

JSON (built-in, default) and MessagePack (binary, smaller messages than JSON). Add MessagePack: `builder.Services.AddSignalR().AddMessagePackProtocol()`.

### IHubContext for External Messages

```csharp
public class NotificationService(IHubContext<ChatHub> hubContext) : BackgroundService {
    protected override async Task ExecuteAsync(CancellationToken ct) {
        await hubContext.Clients.All.SendAsync("Notification", "Heartbeat", ct);
    }
}
```

## Anti-Patterns

1. **Storing state in hub properties** -- Hubs are transient. Each method call creates a new instance. Use external state (Redis, database).
2. **Not re-joining groups after reconnect** -- Groups are cleaned up on disconnect. Persist group membership and re-join in `OnConnectedAsync`.
3. **Calling `RemoveFromGroupAsync` in `OnDisconnectedAsync`** -- Groups auto-cleanup. No need to remove.
4. **Setting `EnableDetailedErrors` in production** -- Exposes internal error details to clients. Only use in development.
5. **Ignoring token expiry on long-lived connections** -- WebSocket connections remain authenticated after token expires. Set `CloseOnAuthenticationExpiration = true` in the `MapHub` options (default `false`). On .NET 11, also enable authentication refresh so the client can renew without reconnecting.
6. **Not using `IHubContext` from outside hubs** -- Never instantiate a hub directly. Use DI-injected `IHubContext<T>`.
7. **Blocking hub methods** -- Hub methods block the connection pipeline. Use `async/await` and return quickly.
8. **Strongly typed hubs with Native AOT** -- `Hub<T>` is not compatible with Native AOT. AOT and trimming support arrived in .NET 9 and covers the JSON protocol only.
9. **Redis backplane without sticky sessions** -- Session affinity is still required, unless every client uses WebSockets only with `SkipNegotiation`. Azure SignalR Service removes the requirement.

## Official Vendor Sources
Cite and fetch only these domains for SignalR; anything else needs owner vetting.
- Vendor: Microsoft (ASP.NET Core SignalR, Azure SignalR Service)
- Domains: `learn.microsoft.com`, `devblogs.microsoft.com`, `github.com/dotnet`, `github.com/Azure`
- Key pages: https://learn.microsoft.com/en-us/aspnet/core/signalr/security, https://learn.microsoft.com/en-us/aspnet/core/signalr/redis-backplane, https://learn.microsoft.com/en-us/security/benchmark/azure/baselines/azure-signalr-service-security-baseline, https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

## Post-Quantum Cryptography (PQC)

As of 2026-12, SignalR inherits PQC from ASP.NET Core: Kestrel/IIS on Windows use SChannel, whose hybrid groups (`x25519_mlkem768` etc.) are **off by default**; on Linux, .NET uses OpenSSL (3.5+ offers `X25519MLKEM768` by default). Azure SignalR Service PQC status: no statement found [UNVERIFIED].
- Always enable PQ at the terminator (Azure Front Door, whose hybrid ML-KEM default is not confirmed on Learn [UNVERIFIED]; a PQ proxy; or SChannel hybrids after testing) rather than in SignalR.
- Keep access tokens (`accessTokenFactory`) short-lived; ML-DSA JWT support in Microsoft.IdentityModel is not announced [UNVERIFIED].
- See the `aspnet-core` skill in the backend plugin for runtime configuration. Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/architecture.md` -- Hub model, transports, protocols, lifecycle, streaming, groups, strongly-typed hubs, hub filters, client results
- `references/best-practices.md` -- Authentication (JWT, cookies), Azure SignalR Service, Redis backplane, reconnection, MessagePack, performance, security
- `references/diagnostics.md` -- Connection failures, transport negotiation issues, auth problems, scaling issues, streaming errors, group management
- `references/encryption.md` -- Backplane/Azure SignalR Service at-rest, token handling, TLS termination, PQ status, actions, sources

## Cross-References

- `overview` skill -- SignalR vs Socket.IO, WebSocket, SSE comparisons
- `aspnet-core` skill (in the `backend` plugin) -- ASP.NET Core framework context
