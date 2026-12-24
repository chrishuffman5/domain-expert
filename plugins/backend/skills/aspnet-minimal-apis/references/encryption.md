# ASP.NET Core Minimal APIs Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Minimal APIs add no cryptography of their own; the full treatment lives in the `aspnet-core` skill's `references/encryption.md` and `references/pqc-security.md`.

## Storage encryption

- Minimal APIs store nothing themselves. Framework secret material is the shared **Data Protection key ring** (auth cookies, antiforgery for form binding in .NET 8+, `IDataProtector`).
- Defaults: AES-256-CBC + HMACSHA256 payloads, 90-day key rotation. Keys are DPAPI-encrypted on Windows profile/IIS, **not** encrypted on Azure App Service, and **memory-only** in a typical Linux container (lost on restart).
- Pointing the ring at a custom store (`PersistKeysToFileSystem`, `PersistKeysToDbContext<T>`, `PersistKeysToAzureBlobStorage`) disables automatic at-rest encryption: always add `ProtectKeysWithCertificate` or `ProtectKeysWithAzureKeyVault`.
- Native AOT does not change any of this; the Data Protection stack is the same.

## Transport encryption

- Endpoints run on Kestrel (or behind IIS/YARP/a cloud LB). Kestrel `SslProtocols.None` (default) defers to the OS: SChannel on Windows, OpenSSL on Linux.
- No HTTPS endpoint exists unless configured; production needs an explicit default certificate.
- mTLS: `ClientCertificateMode` defaults to `NoCertificate`; configure it at Kestrel, then use `.RequireAuthorization()` on route groups.
- Behind a proxy, call `UseForwardedHeaders` before HTTPS redirection/HSTS so the scheme is correct.
- Outbound calls (`HttpClient` from `IHttpClientFactory`) share the same OS TLS stack.

## Post-quantum status

- Identical to `aspnet-core`: hybrid `X25519MLKEM768` is negotiated by OpenSSL 3.5+ on Linux by default; Windows SChannel ML-KEM groups are TLS 1.3 only, disabled by default and documented for Insider Preview builds (Learn page updated 2026-05-29).
- .NET 10 `MLKem`/`MLDsa` APIs are usable in handlers but gate on `IsSupported`.
- Symmetric Data Protection payloads are not materially weakened by quantum attacks; RS256/ES256 JWTs and certificate-wrapped key rings are.

## Actions

1. Configure Data Protection persistence plus `ProtectKeysWith*` once in `Program.cs`, not per endpoint.
2. Restrict TLS to 1.3 at Kestrel or the terminating proxy; verify the negotiated group there, not in endpoint code.
3. Use the authentication middleware for JWT validation (never hand-rolled signing in handlers) so algorithms change centrally.
4. Ship Linux images with OpenSSL 3.5+; enable SChannel ML-KEM groups only after testing on supported builds.

## Sources

- https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/default-settings?view=aspnetcore-10.0 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/overview?view=aspnetcore-9.0 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/fundamentals/servers/kestrel/endpoints?view=aspnetcore-10.0 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://devblogs.microsoft.com/dotnet/post-quantum-cryptography-in-dotnet/ (fetched 2026-12-04 for the aspnet-core skill)
