# macOS Developer Toolchain: Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the Xcode and macOS versions in use.

Read this for: protecting signing identities and notarization credentials, CI keychains, app transport security, and CryptoKit PQC availability.

## Storage encryption

- **Signing identities** (Developer ID / Apple Development certificates and private keys) live in Keychain (login, System or a custom CI keychain); the user volume is covered by APFS/FileVault (always encrypted on Apple silicon and T2; FileVault binds the key to the user password).
- **Notarization credentials:** `xcrun notarytool store-credentials` saves the App Store Connect API key (`.p8`) or app-specific password as a keychain profile. The `.p8` is downloadable once; keep it in a secrets manager, not in the repo.
- **CI:** create a temporary keychain per job, import the `.p12` with a password from the CI secret store, and delete the keychain when the job ends. A hard-coded keychain password (as in many samples) only protects against other processes, not against anyone with the CI config.
- Derived data, archives and `.xcarchive` dSYMs are not encrypted beyond the volume; treat them as source-equivalent.

## Transport encryption

- `notarytool`, Xcode downloads, App Store Connect and package fetches (Swift Package Manager, Homebrew) use HTTPS through Apple's TLS stack or the tool's own client.
- Apps: App Transport Security (ATS) governs URLSession connections; exceptions are declared under `NSAppTransportSecurity` in Info.plist. Exact ATS requirements were not retrievable on 2026-12-05 [UNVERIFIED: minimum TLS version and cipher rules].
- On OS 26, URLSession/Network.framework advertise hybrid `X25519MLKEM768` automatically; bundled OpenSSL/BoringSSL or Secure Transport do not inherit it.

## Post-quantum status

- Xcode 26 SDKs expose ML-KEM-768/1024 and ML-DSA-65/87 in CryptoKit (gate with `if #available(macOS 26, iOS 26, *)`); Apple advises using them only inside hybrid constructions such as HPKE.
- Code signing, Developer ID and notarization are classical (Apple-controlled); no PQC signing is documented.
- OS-level detail: the `macos` skill's `pqc-security.md`.

## Actions

1. Keep signing keys in a dedicated CI keychain created and destroyed per job; store `.p12` and `.p8` only in the CI secret store.
2. Use URLSession/Network.framework instead of bundled TLS libraries so apps inherit Apple's hybrid TLS.
3. Avoid `NSAllowsArbitraryLoads`; scope any ATS exception to named domains.
4. Use CryptoKit PQ APIs only via hybrid constructions; never hand-roll a KEM protocol.

## Verification gaps

- ATS rules: Apple's "Preventing insecure network connections" page rendered without body text on 2026-12-05.
- Keychain at-rest algorithm details for file-based keychains were not fetched this pass.

## Sources

- https://support.apple.com/guide/security/volume-encryption-with-filevault-sec4c6dc1b6e/web (fetched 2026-12-05)
- https://developer.apple.com/documentation/security/preventing-insecure-network-connections (fetched 2026-12-05; body not rendered)
- https://support.apple.com/guide/security/secc7c82e533/web (fetched 2026-12-04 for the `macos` skill)
- https://developer.apple.com/videos/play/wwdc2025/314/ (located 2026-12-04, not fetched)
