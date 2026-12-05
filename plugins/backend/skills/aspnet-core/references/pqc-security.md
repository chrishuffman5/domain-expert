# ASP.NET Core: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

ASP.NET Core does not implement TLS or primitives itself. Kestrel and HttpClient use `SslStream`, which delegates to the OS: **SChannel** on Windows, **OpenSSL** on Linux, Network.framework/SecureTransport on macOS. Primitives (`System.Security.Cryptography`) use **Windows CNG** or **OpenSSL**. PQC availability therefore depends on .NET version AND OS build.

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Kestrel HTTPS / HTTP/3 (QUIC) termination | TLS key exchange (ECDHE) | Harvest-now-decrypt-later | High |
| Outbound `HttpClient` / gRPC client calls | TLS key exchange | Harvest-now-decrypt-later | High |
| Kestrel mTLS client certificates | RSA/ECDSA signatures | Forgery once CRQC exists | Medium |
| JWT bearer validation / token issuance (`Microsoft.IdentityModel`, Duende, OpenIddict) | RS256/ES256/PS256 signatures | Token forgery later; tokens short-lived | Medium (signing-key lifetime matters) |
| Data Protection API key ring (cookies, antiforgery) | Symmetric AES + HMAC; key ring optionally wrapped with X.509 cert (RSA) | Symmetric part is fine at 256-bit; RSA cert wrapping is quantum-vulnerable | Medium |
| Signed NuGet packages / Authenticode | RSA signatures | Long-lived; matters for supply chain | Medium |

## Vendor PQC status

- **.NET 10** adds `MLKem` (FIPS 203), `MLDsa` (FIPS 204), `SlhDsa` (FIPS 205), and `CompositeMLDsa` (IETF draft) in `System.Security.Cryptography`. `SlhDsa` and `CompositeMLDsa` are `[Experimental]`; `MLKem`/`MLDsa` are stable at class level but some members (PKCS#8/SPKI import/export, `SignPreHash`) still carry diagnostic `SYSLIB5006`. Source: .NET blog.
- Platform requirement: Linux needs **OpenSSL 3.5+**; Windows support arrived with the November 2025 update (KB5068861: CNG ML-KEM/ML-DSA on Windows 11 24H2 / Server 2025). Always gate on `MLKem.IsSupported` / `MLDsa.IsSupported`. Source: .NET blog.
- **Certificates:** `CertificateRequest` accepts `MLDsa`, `SlhDsa`, `CompositeMLDsa` keys; ML-DSA/SLH-DSA certs work with `SslStream`/`SslStreamCertificateContext` over TLS 1.3 when OS and peer support them; Kestrel's `CertificateConfigLoader` was updated for ML-DSA/SLH-DSA certs. ML-KEM certificate keys cannot be used for TLS. Source: .NET blog.
- **COSE:** `CoseSigner` accepts ML-DSA via `CoseKey`; SLH-DSA not supported in COSE. Source: .NET blog.
- **TLS key exchange:** the .NET blog does not describe hybrid key exchange in SslStream; it is decided by the OS TLS stack.
  - Windows SChannel (Windows 11 24H2/25H2 build 26100.8514+, 26H2 28000.2173+, Windows Server 2025 build 29550, Insider at time of writing) supports `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`, `mlkem512/768/1024`, TLS 1.3 only, **not enabled by default**. Source: Microsoft Learn TLS supported groups.
  - Linux OpenSSL 3.5+ offers `X25519MLKEM768` by default (subject to distro crypto policy; see the os plugin's `rhel`/`ubuntu`/`debian` skills). Source: OpenSSL 3.5 default group list; .NET blog for the OpenSSL 3.5+ requirement.
- **FIPS:** CNG and OpenSSL FIPS providers determine validation; no .NET-specific FIPS claim for ML-KEM found [UNVERIFIED].
- **JWT/JOSE:** ML-DSA for JOSE/COSE is published as RFC 9964 (IETF datatracker). `Microsoft.IdentityModel.Tokens` support for ML-DSA `alg` values was not found in vendor docs [UNVERIFIED].

## Configuration

Check capability at startup:

```csharp
logger.LogInformation("MLKem={Kem} MLDsa={Dsa} SlhDsa={Slh}",
    MLKem.IsSupported, MLDsa.IsSupported, SlhDsa.IsSupported);
```

Kestrel: force TLS 1.3 so hybrid groups can be negotiated (they are TLS 1.3 only):

```csharp
builder.WebHost.ConfigureKestrel(k => k.ConfigureHttpsDefaults(h =>
    h.SslProtocols = SslProtocols.Tls13));
```

Windows (SChannel): enable ML-KEM groups via Group Policy **Computer Configuration > Administrative Templates > Network > SSL Configuration Settings > ECC Curve Order**, listing e.g. `x25519_mlkem768` first, then `curve25519`, `nistP256`, `nistP384`; or with the TLS PowerShell cmdlets (`Get-TlsEccCurve` / `Enable-TlsEccCurve` [exact support for ML-KEM names via cmdlet UNVERIFIED]). Requires the OS builds listed above.

Linux (OpenSSL): .NET inherits OpenSSL's default group list. With OpenSSL 3.5+, `X25519MLKEM768` is in the default keyshare. On RHEL-family distros the system crypto policy can restrict groups (see the os plugin's `rhel` skill). Containers: use a base image whose OpenSSL is 3.5+ (check `openssl version` in the image).

ML-DSA signatures / certs (private PKI, internal mTLS):

```csharp
using MLDsa key = MLDsa.GenerateKey(MLDsaAlgorithm.MLDsa65);
var req = new CertificateRequest("CN=internal-api", key);
using X509Certificate2 cert = req.CreateSelfSigned(DateTimeOffset.UtcNow, DateTimeOffset.UtcNow.AddDays(90));
```

Never deploy ML-DSA server certificates on public endpoints yet: browsers and public CAs do not accept them.

## Verification

```bash
# From a client with OpenSSL 3.5+: does Kestrel negotiate hybrid?
openssl s_client -connect api.example.com:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>/dev/null | grep -iE 'Negotiated TLS1.3 group|Server Temp Key'
# Which OpenSSL does .NET load on Linux?
dotnet --info; openssl version
```

- Wireshark: inspect ClientHello/ServerHello `key_share` for group `0x11EC` (X25519MLKEM768) [codepoint per IANA TLS registry; UNVERIFIED here].
- Chrome DevTools > Security shows the key exchange group for the connection.

## Interim hardening

- Front Kestrel with a PQC-capable reverse proxy or load balancer (OpenSSL 3.5+ nginx/HAProxy, Cloudflare, Azure Front Door if supported) when the host OS cannot yet do hybrid groups.
- TLS 1.3 only on Kestrel; drop TLS 1.2 where clients allow.
- Keep JWT signing keys short-lived and rotated via JWKS; keep access tokens short (minutes). Prefer asymmetric keys held in Key Vault/HSM so the algorithm can be swapped centrally.
- Data Protection: persist the key ring to a protected store and wrap it with `ProtectKeysWith*` (custom repositories disable automatic at-rest encryption); payloads already default to AES-256-CBC + HMACSHA256. Source: Learn Data Protection default settings.
- Inventory all `RSA`, `ECDsa`, `ECDiffieHellman` usages (`grep -rn "RSA\.\|ECDsa\.\|ECDiffieHellman" src/`) to plan crypto agility.

## Gaps and roadmap

- No Kestrel/SslStream API to choose TLS named groups; group policy lives in the OS [UNVERIFIED that no API exists in .NET 10].
- SChannel ML-KEM groups are off by default and, as of the Microsoft Learn page, shipped in Insider/preview builds.
- macOS: no PQ TLS via .NET found in vendor docs.
- JOSE ML-DSA support in Microsoft.IdentityModel not announced [UNVERIFIED].

## Sources

- https://devblogs.microsoft.com/dotnet/post-quantum-cryptography-in-dotnet/ (fetched 2026-12-04)
- https://learn.microsoft.com/dotnet/api/system.security.cryptography.mlkem (fetched 2026-12-04)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05; page updated 2026-05-29, still Insider Preview, off by default)
- https://learn.microsoft.com/en-us/aspnet/core/security/data-protection/configuration/default-settings?view=aspnetcore-10.0 (fetched 2026-12-05)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified in an earlier round)
- https://datatracker.ietf.org/doc/rfc9964/ (ML-DSA for JOSE and COSE) (fetched 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (NIST IR 8547, PQC transition: quantum-vulnerable algorithms deprecated 2030, disallowed 2035) (fetched 2026-12-04)
