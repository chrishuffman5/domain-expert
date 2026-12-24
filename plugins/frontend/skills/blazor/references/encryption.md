# Blazor Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- ASP.NET Core Data Protection (auth cookies, antiforgery, `ProtectedBrowserStorage`, circuit state): default AES-256-CBC for confidentiality plus HMACSHA256 for authenticity, sub-keys derived per payload from a 512-bit master key; keys last 90 days and roll automatically.
- Default key ring location: Azure App Service `%HOME%\ASP.NET\DataProtection-Keys` ("Keys aren't protected at rest"); user profile `%LOCALAPPDATA%\ASP.NET\DataProtection-Keys` (DPAPI-encrypted on Windows); IIS HKLM registry (DPAPI); otherwise in-memory only (lost on restart). Pointing at a custom repository disables automatic at-rest key encryption until you configure a protector.
- Linux/containers: Learn says persist keys to a volume or an external provider (Azure Key Vault, Redis); no default at-rest protection is described there.
- Blazor WebAssembly: Learn says never put app secrets, connection strings, credentials or private keys/tokens in client-side code ("always insecure"); call a secure web API instead. Avoid environment variables for secrets outside local dev; use Secret Manager locally.
- Never delete Data Protection keys: protected data becomes permanently unreadable.

## Transport encryption

- Static SSR and Interactive Server (SignalR circuit) run over Kestrel/IIS: `app.UseHttpsRedirection()` (307 by default) and `app.UseHsts()` (max-age defaults to 30 days; excludes localhost) outside Development. Dev cert: `dotnet dev-certs https --trust` (Windows/macOS); never bake a dev cert into a container image.
- Kestrel TLS follows the OS: SChannel on Windows, OpenSSL on Linux (details in the `aspnet-core` skill). Interactive WebAssembly and Blazor Hybrid web traffic use the browser/host OS TLS.

## Post-quantum status

- .NET 10 adds `MLKem`, `MLDsa`, `SlhDsa`. Learn's cross-platform tables mark all PQ algorithms unsupported on Browser (WASM); keep them server-side.
- TLS: Linux with OpenSSL 3.5+ offers hybrid `X25519MLKEM768`; Windows SChannel groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` exist but are off by default.

## Actions

1. Persist the key ring to shared storage and protect it at rest (Key Vault, certificate, DPAPI) in every multi-instance or container deployment.
2. Keep all secrets out of WebAssembly projects; proxy through a server API.
3. Enforce HTTPS + HSTS in production.
4. For PQ TLS host on Linux with OpenSSL 3.5+, enable SChannel hybrid groups on Windows (see `windows-server`), or terminate at a PQC-capable proxy.

## Sources

- https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/default-settings (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/blazor/security/ (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/security/enforcing-ssl (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/dotnet/standard/security/cross-platform-cryptography (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04 by an earlier agent)
- https://devblogs.microsoft.com/dotnet/post-quantum-cryptography-in-dotnet/ (fetched 2026-12-04 by an earlier agent)
