# SignalR Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Runtime-level detail (Kestrel TLS, Data Protection, .NET PQC APIs) lives in the backend plugin's `aspnet-core` skill.

## Storage encryption

- **SignalR itself persists nothing.** Hub messages are in-memory; the Redis backplane only relays them: "SignalR doesn't buffer messages ... Any messages sent while the Redis server is down are lost." Redis at-rest encryption is the Redis deployment's job (see the database plugin's `redis` skill).
- **Azure SignalR Service:** security baseline states "Stores customer content at rest: False". No CMK/BYOK option is listed. Customer certificates (custom domain) can be held in Key Vault (customer-configured, off by default).
- **Secrets SignalR depends on:** JWT signing keys (bearer auth), the Azure SignalR **access key** in the connection string (local auth, enabled by default), and the Data Protection key ring that protects auth cookies (classical wrapping unless protected; see `aspnet-core` `references/encryption.md`).
- **Logs leak tokens:** browsers send the access token in the query string for WebSockets/SSE, and ASP.NET Core logs the request URL (including the query string) by default at `Info`. Raise `Microsoft.AspNetCore.Hosting` to `Warning` or filter `access_token`.
- Keep the `ConnectionToken` secret (3.0+); do not expose `ConnectionId` either.

## Transport encryption

- **Client to self-hosted hub:** whatever terminates HTTPS/WSS: Kestrel/IIS use the OS stack (SChannel on Windows, OpenSSL on Linux), or a fronting proxy/LB. SignalR has no TLS settings of its own; Microsoft says only "Always use HTTPS".
- **Client to Azure SignalR Service and app server to service:** the service supports TLS 1.2 and TLS 1.3, Microsoft-managed; TLS 1.2 is the minimum (Azure SignalR troubleshooting guide, checked 2026-12-25). Public network access stays on until you disable it (customer task); Private Link is supported.
- **Redis backplane link:** the Learn page says nothing about TLS; enable TLS in the StackExchange.Redis connection string yourself and keep Redis in the same datacenter. Use a distinct `ChannelPrefix` per app.
- **CORS** does not protect WebSockets; enforce origin checks separately. Allow specific origins only.

## Post-quantum status

- Self-hosted: inherits the OS TLS stack. Linux OpenSSL 3.5+ offers `X25519MLKEM768` by default; Windows SChannel hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are TLS 1.3 only and **off by default**.
- Azure SignalR Service: no PQC statement found. TLS 1.3 is available, but do not assume ML-KEM hybrid groups [UNVERIFIED].
- Exposed regardless: RS256/ES256 JWTs and the Azure SignalR access-key-signed tokens are classical; ML-DSA JWT support in `Microsoft.IdentityModel` is not announced [UNVERIFIED].

## Actions

1. Terminate WSS on a PQ-capable stack (Linux OpenSSL 3.5+, or SChannel hybrids enabled after testing) and prefer TLS 1.3.
2. Azure SignalR Service: prefer Entra ID over access keys, disable public network access, rotate keys.
3. Enable TLS (and auth) on the Redis backplane connection; same-datacenter only.
4. Stop logging `access_token` query strings; keep tokens short-lived.
5. Keep the Data Protection key ring persisted and `ProtectKeysWith*` in multi-instance deployments.

## Verification gaps

- Azure SignalR Service minimum-TLS control and PQC plans: not stated in the security baseline (last updated 2025-02-25, flagged as based on MCSB v1.0).
- Redis backplane TLS: not stated on the redis-backplane page as of 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/aspnet/core/signalr/security (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/signalr/redis-backplane (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/security/benchmark/azure/baselines/azure-signalr-service-security-baseline (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/azure-signalr/signalr-howto-troubleshoot-guide (checked 2026-12-25)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified in an earlier round via `aspnet-core`, not re-fetched)
