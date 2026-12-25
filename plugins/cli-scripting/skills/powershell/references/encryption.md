# PowerShell Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify with `$PSVersionTable` and the .NET runtime version.

## Storage encryption

- `ConvertFrom-SecureString` with no key uses the Windows **DPAPI** (user/machine-bound). With `-Key`/`-SecureKey` it uses **AES** with a 128/192/256-bit key.
- On non-Windows systems the contents of a `SecureString` **are not encrypted**. Never rely on `SecureString` or `Export-Clixml` credentials for protection on Linux/macOS.
- SecretManagement stores nothing itself; it delegates to extension vaults (Azure Key Vault, OS keychains, SecretStore). SecretStore is a cross-platform per-user local file vault encrypted with .NET cryptographic APIs (algorithm not stated). Both modules are feature-complete and archived: security and critical fixes only (SecretManagement 1.1.2, SecretStore 1.0.6).
- Transcripts (`Start-Transcript`) and PSReadLine history are plaintext and capture typed secrets.

## Transport encryption

- PowerShell 7 web cmdlets use .NET `HttpClient`/`SslStream`: SChannel on Windows, the system OpenSSL on Linux (.NET relies on system libssl/libcrypto).
- Windows PowerShell 5.1 (.NET Framework) uses SChannel only; legacy scripts that set `[Net.ServicePointManager]::SecurityProtocol` to `Tls12` block TLS 1.3.
- Remoting: WinRM over HTTPS or SSH-based remoting; see the WinRM security page.

## Post-quantum status

- PowerShell 7.6 runs on .NET 10 (7.7 on .NET 11), which adds `MLKem`, `MLDsa`, `SlhDsa` (and `CompositeMLDsa`); `MLDsa`/`SlhDsa` are `[Experimental]` (SYSLIB5006). Available where the system crypto library is OpenSSL 3.5+ or Windows CNG with PQC support; check `[System.Security.Cryptography.MLKem]::IsSupported`.
- TLS: hybrid ML-KEM on Linux needs system OpenSSL 3.5+. On Windows, SChannel ML-KEM groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are off by default.
- AWS Tools for Windows PowerShell: AWS has no plans to support PQ TLS.

## Actions

1. Move scripts to PowerShell 7.6 LTS or 7.7; 7.4 and 7.5 have been out of support since 2026-11-10; check `IsSupported` before using PQC classes.
2. Never store credentials as `Export-Clixml`/`SecureString` files on Linux/macOS; use a vault (Key Vault, OS keychain) via SecretManagement or a managed identity.
3. Remove hard-coded `SecurityProtocol = Tls12` in new code so TLS 1.3 (and hybrid groups) can negotiate.
4. Enable SChannel ML-KEM groups on Windows only after compatibility testing; see the `os:windows-server` / `os:windows-client` skills.
5. Keep transcripts and history out of shared locations; redact secrets.

## Verification gaps

- SecretStore algorithm and key derivation: not stated on the Learn overview as of 2026-12-05 [UNVERIFIED].
- .NET 10 docs do not state whether `SslStream` offers hybrid groups by default on Linux; inferred from OpenSSL 3.5 defaults.

## Sources

- https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/convertfrom-securestring (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/powershell/utility-modules/secretmanagement/overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/dotnet/core/whats-new/dotnet-10/libraries (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified in earlier rounds, not re-fetched)
- https://learn.microsoft.com/en-us/powershell/scripting/security/remoting/winrm-security?view=powershell-7.6 (cited elsewhere in repo, not fetched)
- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-05; AWS Tools for PowerShell and .NET statements)
