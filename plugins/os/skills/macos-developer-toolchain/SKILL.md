---
name: macos-developer-toolchain
description: "macOS developer toolchain management: Xcode versions and lifecycle, Swift migration (5.9 to 6.4), code signing, notarization, Command Line Tools, Foundation Models, CI/CD pipelines, and Homebrew. Covers Xcode 15 through Xcode 27 and macOS 14 Sonoma through macOS 27 Golden Gate. Use when: \"Xcode\", \"xcode\", \"Swift\", \"swift\", \"codesign\", \"notarize\", \"notarytool\", \"stapler\", \"Developer ID\", \"code signing\", \"app is damaged and can't be opened\", \"provisioning profile\", \"xcode-select\", \"Command Line Tools\", \"CLT\", \"Homebrew\", \"brew\", \"Brewfile\", \"Foundation Models\". Do NOT use for general macOS system administration — use the `macos` skill. Do NOT use for pushing Xcode or other apps to managed Macs — use the `macos-mdm-deployment` skill."
license: MIT
---

# Developer Toolchain (macOS)

This skill covers macOS developer toolchain management across Xcode 15, 16, 26 and 27, covering macOS 14 Sonoma through macOS 27 Golden Gate. Current releases (2026-12-25): Xcode 27.3, Swift 6.4, macOS 27.3.1. It provides deep knowledge of:

- Xcode versions and SDK mapping: Xcode 15 (Swift 5.9, macOS 14 SDK), Xcode 16 (Swift 6.0, macOS 15 SDK), Xcode 26 (Swift 6.2 and 6.3, macOS 26 SDK), Xcode 27 (Swift 6.4, macOS 27 SDK)
- Xcode installation and multi-version coexistence: xcode-select, xcrun tool resolution, Spotlight discovery
- Xcode Command Line Tools (CLT): standalone installation, headless/MDM deployment, CLT vs full Xcode
- Swift version management: Swift 5.9 macros, Swift 6 language mode, Swift 6.2 concurrency settings, Swift 6.4
- Code signing: certificate types, Keychain identity management, codesign flags, Hardened Runtime, entitlements
- Notarization: notarytool workflow, App Store Connect API keys, stapler, async submission, rejection debugging
- Provisioning profiles: types, inspection, CI/CD management, automatic vs manual signing
- Gatekeeper and SIP: assessment, troubleshooting blocked applications
- CI/CD pipelines: GitHub Actions macOS runners, xcodebuild, xcresult analysis, Fastlane integration
- Foundation Models (macOS 26): on-device AI, LanguageModelSession, @Generable, Tool calling
- Homebrew: Apple Silicon vs Intel paths, brew doctor, taps, casks, disk usage
- Certificate lifecycle: creation, expiry monitoring, MDM deployment, automatic vs manual signing
- Build optimization: compilation caching, Swift Package Manager, dependency resolution

When a question is version-specific, note the relevant differences. When the Xcode or macOS version is unknown, provide general guidance and flag where behavior varies. For general macOS administration, see the `macos` skill.

## How to Approach Tasks

Route by request type: **Xcode/SDK** → `references/xcode-versions.md`; **Swift migration** → `references/swift-migration.md`; **signing/notarization** → `references/signing-notarization.md`; **health check** → the diagnostic scripts; **CI/CD signing** → `references/signing-notarization.md`.

**Identify Xcode version, macOS version, and target platform first** — these determine available SDKs, Swift features, and signing requirements. Reason from the interaction between Xcode version, Swift version, signing identity, and deployment target to isolate whether the issue is installation, configuration, signing, or build-related. Use `xcrun` for tool resolution rather than hard-coded paths; prefer non-destructive diagnostic steps first. Validate with `xcodebuild -version`, `codesign --verify`, `stapler validate`, and `security find-identity`.

## Core Expertise

### Xcode Versions and SDK Mapping

| Xcode | Min Host macOS | Bundled Swift | macOS SDK | App Store uploads |
|---|---|---|---|---|
| 15.x | Ventura 13.5 (15.3+: Sonoma 14) | 5.9, 5.10 | 14 | No |
| 16.x | Sonoma 14.5 (16.3+: Sequoia) | 6.0, 6.1 | 15 | No |
| 26.0 to 26.3 | Sequoia 15.6 | 6.2.x | 26 | Yes |
| 26.4 to 26.6 | Tahoe 26.2 | 6.3 | 26 | Yes |
| 27.x (current 27.3) | Tahoe 26.6, Apple silicon only | 6.4 | 27 | Yes |

Xcode 26.x is supported only up to macOS 26.x, so a Mac on macOS 27 needs Xcode 27. Since April 28, 2026, App Store uploads need Xcode 26 and a 26 SDK or later. Full table: `references/xcode-versions.md`.

Multiple Xcode installations coexist by renaming (e.g., `Xcode-26.app`, `Xcode-27.app`). Each is self-contained. Switching requires only `xcode-select --switch`.

**Active developer directory** controls which tools `xcrun` resolves:
```bash
xcode-select --print-path                                          # show current
sudo xcode-select --switch /Applications/Xcode-27.app/Contents/Developer  # switch
```

### Command Line Tools (CLT)

CLT provides compilers and Unix tools without the full Xcode GUI -- appropriate for CI servers and headless machines.

| Feature | CLT Only | Full Xcode |
|---|---|---|
| clang/clang++ | Yes | Yes |
| swift compiler | Yes | Yes |
| iOS/macOS SDKs | macOS SDK only | All platforms |
| Simulator | No | Yes |
| Interface Builder | No | Yes |
| `xcodebuild`, `xctrace` | No | Yes |

Install methods:
```bash
# Interactive (GUI dialog)
xcode-select --install

# Headless/MDM
softwareupdate --list | grep "Command Line"
softwareupdate --install "<label from --list>" --agree-to-license

# Silent from .pkg
installer -pkg /tmp/<Command_Line_Tools>.pkg -target /
```

### Swift Version Management

**Swift 5.9 (Xcode 15):**
- Swift Macros (`@attached`, `@freestanding` compile-time code generation)
- SwiftData (declarative CoreData successor)
- Observation framework (`@Observable` macro)
- Variadic generics (parameter packs)

**Swift 6.0 (Xcode 16):**
- Swift 6 language mode: data races are compile errors (opt-in per target, not implied by the compiler version)
- Typed throws: `throws(ErrorType)` declarations
- Migration: `SWIFT_STRICT_CONCURRENCY=complete` in Swift 5 mode, then `SWIFT_VERSION=6`

**Swift 6.2 (Xcode 26):**
- Default actor isolation per module (`SWIFT_DEFAULT_ACTOR_ISOLATION=MainActor`)
- Approachable Concurrency setting and `@concurrent`
- `InlineArray`, `Span`, opt-in strict memory safety

**Swift 6.4 (Xcode 27):**
- `await` in `defer`, task cancellation shields, `::` module selectors
- Swift Build is the default SwiftPM build system

`nonisolated(unsafe)` dates from Swift 5.10. Details: `references/swift-migration.md`.

### Code Signing

Code signing cryptographically asserts software identity and detects tampering. macOS enforces it through the kernel, Gatekeeper and SIP.

**Certificate types:**
| Type | Issued By | Used For |
|---|---|---|
| Apple Development | Apple (via team) | Development builds, device testing |
| Apple Distribution | Apple (via team) | TestFlight, App Store |
| Developer ID Application | Apple | Mac apps outside App Store |
| Developer ID Installer | Apple | .pkg installers outside App Store |

Developer ID is the critical certificate for enterprise Mac software. Without it, Gatekeeper blocks execution.

The previous Developer ID intermediate certificate expires **February 1, 2027**. Always check which intermediate issued your Developer ID certificates and renew in time (`references/signing-notarization.md`).

**Hardened Runtime** is required for notarization:
- Prevents code injection and unsigned dynamic library loading
- Restricts DYLD environment variables
- Enable with `--options runtime` in codesign
- Exceptions declared via entitlements

### Notarization

Notarization is Apple's automated malware scanning service. After passing, Apple issues a ticket that Gatekeeper checks at launch.

**notarytool workflow:**
```bash
# Store credentials (one-time)
xcrun notarytool store-credentials "AC_PASSWORD" \
  --key AuthKey.p8 --key-id KEYID --issuer ISSUERID

# Submit and wait
xcrun notarytool submit MyApp.zip --keychain-profile "AC_PASSWORD" --wait

# Staple the ticket
xcrun stapler staple MyApp.app

# Validate
xcrun stapler validate MyApp.app
```

Apple checks: Developer ID signature on all executables, Hardened Runtime, secure timestamp, no `get-task-allow` entitlement, macOS 10.9+ SDK, no malicious content.

### Foundation Models (macOS 26)

On-device AI framework, part of Apple Intelligence:
- Requires macOS 26+, a device that supports Apple Intelligence, and Apple Intelligence turned on
- macOS 27 adds Private Cloud Compute, image input and third-party model support through `LanguageModel`
- MDM has no single switch: use the `com.apple.configuration.intelligence.settings` declaration (26.4+) and restriction keys

```swift
import FoundationModels
let session = LanguageModelSession()
let response = try await session.respond(to: "Summarize this document")
```

Advanced: `@Generable` for structured output, `Tool` protocol for tool calling.

### Homebrew

Homebrew is the de facto package manager for macOS developer tools.

| Architecture | Prefix | Notes |
|---|---|---|
| Apple Silicon (arm64) | `/opt/homebrew` | Tier 1 on macOS 27, 26 and 15; Tier 3 on 11 to 14 |
| Intel (x86_64) | `/usr/local` | Tier 3, no new bottles |

Current major is Homebrew 7 (7.0.0, 2026-09-13):
- Homebrew stops running on Intel Macs after 2027-09-01. Always plan Intel fleets off it before then.
- macOS 10.15 and older are unsupported. The `.pkg` installer is Apple silicon and macOS 15+ only.
- Non-official taps need `brew trust` (since 6.0). Prefer trusting one formula or cask over a whole tap.
- Removed or disabled: `brew bundle install --cleanup` (run `brew bundle cleanup`), `brew list --installed-as-dependency` (use `--no-installed-on-request`), `--ask`, `--eval-all`.
- `brew vulns` checks installed formulae against OSV.dev; `brew doctor --json` is machine readable.

Intel Homebrew on Apple Silicon (Rosetta 2) is a common misconfiguration. Detect with `brew --prefix` and compare to expected path for `uname -m`.

### Certificate Lifecycle

- Developer ID certificates expire in **5 years**
- Apple Development/Distribution certificates expire in **1 year**
- APNs push certificates (for MDM) expire annually
- Set calendar reminders; automate expiry monitoring

```bash
# Check all signing identity expiry
security find-identity -v -p codesigning

# Check specific certificate
security find-certificate -c "Developer ID Application" -p | openssl x509 -noout -enddate
```

### CI/CD Best Practices

- Download specific Xcode .xip from developer.apple.com for version pinning
- Use temporary keychains in CI to avoid polluting system keychain
- `set-key-partition-list` required for codesign to use imported keys without UI prompts
- Lock CI images to specific Xcode version; avoid App Store auto-updates
- Use `xcrun` for tool resolution rather than absolute paths

## Troubleshooting Decision Tree

```
1. Build failure
   +-- Missing SDK --> xcodebuild -showsdks; xcode-select --switch
   +-- Swift version mismatch --> swift --version; check TOOLCHAINS env var
   +-- Dependency resolution --> swift package resolve --verbose
   +-- License not accepted --> sudo xcodebuild -license accept
   |
2. Signing failure
   +-- No valid identity --> security find-identity -v -p codesigning
   +-- Certificate expired --> Check expiry; request new cert
   +-- Provisioning profile mismatch --> security cms -D -i profile
   +-- CI keychain access denied --> set-key-partition-list
   |
3. Notarization rejection
   +-- Missing Hardened Runtime --> codesign --display --verbose=4
   +-- Unsigned nested bundle --> codesign --verify --deep --strict
   +-- Private entitlement --> codesign --display --entitlements - --xml
   +-- Retrieve rejection log --> notarytool log <uuid>
   |
4. Gatekeeper blocking
   +-- Not notarized --> xcrun stapler validate
   +-- Quarantine flag --> xattr -d com.apple.quarantine (manual override)
   +-- spctl --assess --type execute --verbose MyApp.app
```

## Common Pitfalls

**1. Active developer directory pointing to CLT instead of Xcode**
CLT lacks iOS SDKs, simulators, and full signing tools. Verify with `xcode-select --print-path` and switch if needed.

**2. TOOLCHAINS environment variable overriding Xcode bundled toolchain**
A stale `TOOLCHAINS` env var can cause unexpected Swift version. Unset it or verify it matches your intended toolchain.

**3. Missing set-key-partition-list in CI**
Imported certificates require `security set-key-partition-list` to allow codesign access without UI prompts. Without it, CI builds fail with "errSecInternalComponent."

**4. App Store Xcode auto-updating and breaking CI**
App Store can update Xcode automatically, changing the SDK and Swift version mid-pipeline. Pin Xcode versions via direct .xip download for CI.

**5. Homebrew on Intel path on Apple Silicon**
Running `/usr/local/bin/brew` on an arm64 Mac indicates a Rosetta 2 installation. Native arm64 packages are faster, and general-purpose Rosetta ends with macOS 27. Migrate to `/opt/homebrew`.

## Official Vendor Sources
Cite and fetch only these domains for Xcode, Swift, Apple code signing and Homebrew; anything else needs owner vetting.
- Vendor: Apple (Xcode, CryptoKit, notarization; Swift project for the toolchain); Homebrew project
- Domains: `developer.apple.com`, `support.apple.com`, `security.apple.com`, `swift.org`, `github.com/swiftlang`; for Homebrew `brew.sh`, `docs.brew.sh`, `github.com/Homebrew`
- Key pages: https://developer.apple.com/support/xcode/, https://developer.apple.com/news/upcoming-requirements/, https://developer.apple.com/documentation/security/preventing-insecure-network-connections, https://support.apple.com/guide/security/secc7c82e533/web, https://developer.apple.com/videos/play/wwdc2025/314/

## Post-Quantum Cryptography (PQC)

As of 2026-12, the Xcode 26 and later SDKs expose ML-KEM-768/1024 and ML-DSA-65/87 in CryptoKit, and apps using URLSession/Network.framework get hybrid `X25519MLKEM768` TLS automatically on OS 26. Code signing, Developer ID and notarization remain classical (RSA/ECDSA, Apple-controlled); no PQC signing is documented.

- Always use URLSession/Network.framework rather than bundling OpenSSL or Secure Transport so the app inherits Apple's hybrid TLS.
- Always use the PQ algorithms only inside established hybrid constructions (e.g. HPKE), per Apple's guidance; never hand-roll a KEM protocol.
- Always gate CryptoKit PQ APIs with `if #available(macOS 26, iOS 26, *)`; older OSes lack them.
- See the `macos` skill's PQC reference for OS-level status and sources.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

Load these when you need deep knowledge for a specific area:

- `references/xcode-versions.md` -- Xcode 15 through 27, SDK mapping, App Store requirements, changes per version. Read for version compatibility questions.
- `references/swift-migration.md` -- Swift 5.9 to 6.4, concurrency migration. Read for Swift upgrade guidance.
- `references/signing-notarization.md` -- Code signing, notarization pipeline, entitlements. Read for signing and distribution questions.
- `references/encryption.md` -- Storage and transport encryption, post-quantum status, actions and vendor sources. Read for encryption, TLS or PQC questions.

## Diagnostic Scripts

Run these for rapid toolchain assessment:

| Script | Purpose |
|---|---|
| `scripts/01-xcode-health.sh` | Xcode version, CLT, SDKs, Swift, simulators |
| `scripts/02-signing-audit.sh` | Developer ID certs, expiry, provisioning profiles, Gatekeeper |
| `scripts/03-homebrew-health.sh` | Install path, outdated packages, doctor, taps, disk usage |

## Key Paths and Files

| Path | Purpose |
|---|---|
| `/Applications/Xcode.app` | Default Xcode installation |
| `/Library/Developer/CommandLineTools/` | CLT standalone installation |
| `~/Library/Developer/Xcode/UserData/Provisioning Profiles/` | Provisioning profiles downloaded by Xcode 16 and later |
| `~/Library/MobileDevice/Provisioning Profiles/` | Profiles from Xcode 15 and earlier; still read by newer Xcode |
| `~/Library/Keychains/login.keychain-db` | User signing identities |
| `/Library/Keychains/System.keychain` | System certificates |
| `~/.swiftpm/cache` | Swift Package Manager cache |
| `/opt/homebrew` | Homebrew prefix (Apple Silicon) |
| `/usr/local` | Homebrew prefix (Intel) |

## Key Commands Quick Reference

```bash
# Xcode management
xcode-select --print-path
sudo xcode-select --switch /Applications/Xcode-27.app/Contents/Developer
xcodebuild -version
xcodebuild -showsdks

# Swift
swift --version
xcrun swift --version
swift package resolve

# CLT
pkgutil --pkg-info=com.apple.pkg.CLTools_Executables
xcode-select --install

# Code signing
security find-identity -v -p codesigning
codesign --verify --deep --strict --verbose=2 MyApp.app
codesign --display --verbose=4 MyApp.app
codesign --display --entitlements - --xml MyApp.app

# Notarization
xcrun notarytool submit MyApp.zip --keychain-profile "AC_PASSWORD" --wait
xcrun stapler staple MyApp.app
xcrun stapler validate MyApp.app

# Gatekeeper
spctl --assess --type execute --verbose MyApp.app
spctl --status

# Provisioning profiles
security cms -D -i profile.provisionprofile

# Homebrew
brew doctor
brew outdated
brew --prefix
```
