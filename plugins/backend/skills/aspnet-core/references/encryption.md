# ASP.NET Core Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Also covers the `aspnet-minimal-apis` skill (same runtime, same Data Protection and Kestrel stack).

Read this for: Data Protection key ring storage and encryption at rest, Kestrel TLS defaults, mTLS, outbound `HttpClient` TLS, hybrid ML-KEM status.

## Storage encryption

ASP.NET Core stores no application data itself; the framework-level secret material is the **Data Protection key ring** (protects auth cookies, antiforgery tokens, TempData, `IDataProtector` payloads).

- **Payload algorithms (default):** AES-256-CBC for confidentiality + HMACSHA256 for authenticity, sub-keys derived from a 512-bit master key. Keys expire after **90 days** and roll automatically; retired keys stay to decrypt old payloads. Change with `UseCryptographicAlgorithms(new AuthenticatedEncryptorConfiguration { EncryptionAlgorithm = EncryptionAlgorithm.AES_256_CBC, ValidationAlgorithm = ValidationAlgorithm.HMACSHA256 })`; affects new keys only.
- **Key ring location and at-rest protection (defaults):**

| Environment | Default location | Keys encrypted at rest? |
|---|---|---|
| Azure App Service | `%HOME%\ASP.NET\DataProtection-Keys` (synced share) | **No** ("Keys aren't protected at rest") |
| Windows with user profile | `%LOCALAPPDATA%\ASP.NET\DataProtection-Keys` | Yes, DPAPI |
| IIS without profile | HKLM registry, ACLed to worker account | Yes, DPAPI |
| Anything else (typical Linux container) | In memory only | N/A: keys lost on restart |

- **Insecure default to know:** calling `PersistKeysToFileSystem`, `PersistKeysToDbContext<T>`, Redis or `PersistKeysToAzureBlobStorage` **disables automatic encryption at rest**. Always pair a custom repository with `ProtectKeysWithCertificate(...)` or `ProtectKeysWithAzureKeyVault(keyId, credential)` (DPAPI/DPAPI-NG variants on Windows).
- Apps are isolated by content root path; set `SetApplicationName("...")` identically on every instance that must share payloads. App Service staging/production slots have separate key rings unless an external store is used.
- Certificate wrapping of the key ring uses the certificate's (RSA/ECC) key: classical, quantum-vulnerable, but only the wrapping layer; payload crypto is symmetric.
- Configuration secrets (`appsettings.json`, user-secrets) are plaintext files; keep production secrets in a vault, not in config.

## Transport encryption

- **Kestrel inbound:** `SslProtocols.None` is the default and means "use the operating system defaults"; Microsoft advises keeping it unless there is a reason. Pin with `ConfigureHttpsDefaults(o => o.SslProtocols = SslProtocols.Tls13)` or `"SslProtocols": ["Tls13"]` in config.
- TLS library is the OS: **SChannel** on Windows, **OpenSSL** on Linux (via `SslStream`). Cipher filtering via `OnAuthenticate` + `CipherSuitesPolicy` is documented for Linux.
- No endpoint config: Kestrel binds `http://localhost:5000` only. Production HTTPS must be configured explicitly with a default certificate, or startup fails when the dev cert is absent.
- **mTLS:** `ClientCertificateMode` defaults to `NoCertificate`; set `RequireCertificate`/`AllowCertificate` and add certificate authentication. SNI-based cert selection via `TlsHandshakeCallbackOptions`. **.NET 11:** the server no longer downloads missing intermediate certificates (AIA) while validating a client certificate, so clients must send the full chain or the server must supply intermediates in `CertificateChainPolicy.ExtraStore`.
- HTTP/3 always requires TLS 1.3 (QUIC); HTTP/2 requires TLS except prior-knowledge mode.
- **Reverse proxy termination** (IIS, YARP, nginx, cloud LB): use `UseForwardedHeaders` with `KnownProxies`/`KnownIPNetworks` (`KnownNetworks` before .NET 10) so scheme detection, HSTS and `UseHttpsRedirection` work.
- **Outbound `HttpClient` / gRPC:** same `SslStream` stack and OS group list as inbound.

## Post-quantum status

- .NET 10 adds `MLKem`, `MLDsa` (stable), `SlhDsa`, `CompositeMLDsa` (experimental); gate on `IsSupported` (Windows 11 Nov 2025+ / Server 2025 via KB5068861, Linux OpenSSL 3.5+).
- Hybrid key exchange is decided by the OS: Linux OpenSSL 3.5+ offers `X25519MLKEM768` by default; Windows SChannel `x25519_mlkem768` / `secp256r1_mlkem768` / `secp384r1_mlkem1024` are TLS 1.3 only, **disabled by default**, and the Learn page (updated 2026-05-29) still describes them as Insider Preview builds (24H2/25H2 26100.8514+, 26H2 28000.2173+, Server 2025 29550).
- Data Protection payloads (AES-256 + HMAC-SHA256) are not materially weakened by quantum attacks; certificate-wrapped key rings and RS256/ES256 JWTs are.
- Full inventory, SChannel/OpenSSL configuration and verification commands: `pqc-security.md`.

## Actions

1. Configure an external Data Protection key store **and** `ProtectKeysWith*` in every multi-instance or container deployment; never rely on App Service's unencrypted default.
2. Restrict Kestrel (or the terminating proxy) to TLS 1.3 where clients allow; hybrid ML-KEM groups are TLS 1.3 only.
3. On Linux, ship a base image with OpenSSL 3.5+; on Windows, enable ML-KEM groups via the ECC Curve Order policy only after testing on supported builds.
4. Set `UseForwardedHeaders` correctly behind proxies and enable HSTS in production.
5. Keep JWT signing keys asymmetric, short-lived and in Key Vault/HSM so the algorithm can be swapped centrally.

## Verification gaps

- No .NET API to set TLS named groups on `SslStream`/Kestrel found in the fetched docs (pqc-security.md keeps this [UNVERIFIED]).
- Whether SChannel ML-KEM groups are GA on non-Insider builds is not stated on the Learn page as of 2026-12-05.
- `Microsoft.IdentityModel` ML-DSA JOSE support: not found.

## Sources

- https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/default-settings?view=aspnetcore-10.0 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/overview?view=aspnetcore-9.0 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/aspnet/core/fundamentals/servers/kestrel/endpoints?view=aspnetcore-10.0 (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://devblogs.microsoft.com/dotnet/post-quantum-cryptography-in-dotnet/ (fetched 2026-12-04, via pqc-security.md)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified in an earlier round, not re-fetched)
