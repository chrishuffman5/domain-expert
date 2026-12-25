# Xcode Versions Reference

Checked 2026-12-25 against https://developer.apple.com/support/xcode/. Re-check that table before pinning a version.

## Version-to-OS Mapping

Xcode 27.3 (2026-12-14) is the current release.

| Xcode | Supported host macOS | Swift compiler | Bundled macOS SDK |
|---|---|---|---|
| 27, 27.1 | Tahoe 26.6 or later | 6.4 | 27 |
| 27.2 / 27.3 | Tahoe 26.6 or later | 6.4 | 27.2 / 27.3 |
| 26.5, 26.6 | Tahoe 26.2 to 26.x | 6.3 | 26.5 |
| 26.4, 26.4.1 | Tahoe 26.2 to 26.x | 6.3 | 26.4 |
| 26.2, 26.3 | Sequoia 15.6 to Tahoe 26.x | 6.2.3 | 26.2 |
| 26.1, 26.1.1 | Sequoia 15.6 to Tahoe 26.x | 6.2.1 | 26.1 |
| 26, 26.0.1 | Sequoia 15.6 to Tahoe 26.x | 6.2 | 26 |
| 16.4 | Sequoia 15.3 to Tahoe 26.1.x | 6.1 | 15.5 |
| 16.3 | Sequoia 15.2 to 15.x | 6.1 | 15.4 |
| 16.0 to 16.2 | Sonoma 14.5 to Sequoia 15.x | 6.0 | 15 to 15.2 |
| 15.3, 15.4 | Sonoma 14.x | 5.10 | 14.4, 14.5 |
| 15.0 to 15.2 | Ventura 13.5 to Sonoma 14.x | 5.9 | 14, 14.2 |

- A Mac on macOS 27 needs Xcode 27: Xcode 26.x is supported only up to macOS 26.x.
- Xcode 27 installs and runs only on Apple silicon Macs.
- Xcode version numbers jumped from 16 to 26 to match the OS numbering.

## App Store Upload Requirements

Since April 28, 2026, uploads to App Store Connect must be built with Xcode 26 or later and an iOS, iPadOS, tvOS, visionOS or watchOS 26 (or later) SDK. Since September 9, 2026, iOS and iPadOS apps must target iOS 13 or later. Current list: https://developer.apple.com/news/upcoming-requirements/

---

## Installation and Coexistence

### Installation Paths

```
/Applications/Xcode.app                   # default App Store install
/Applications/Xcode-26.app                # renamed for multi-version coexistence
/Applications/Xcode-27.app
/Library/Developer/CommandLineTools/       # CLT standalone (no Xcode.app)
```

### Active Developer Directory

The active developer directory controls which `xcrun`-resolved tools are used -- clang, swift, simctl, codesign, notarytool, etc.

```bash
# Show current active directory
xcode-select --print-path

# Switch active Xcode
sudo xcode-select --switch /Applications/Xcode-27.app/Contents/Developer

# Reset to default
sudo xcode-select --reset
```

### Multiple Installations

Multiple Xcode.app bundles coexist by renaming. Each is self-contained -- SDKs, toolchains, and simulators are bundled inside. Switching requires only `xcode-select --switch`.

```bash
# List installed Xcodes (Spotlight metadata)
mdfind "kMDItemCFBundleIdentifier == 'com.apple.dt.Xcode'"

# Verify each installation
/Applications/Xcode-26.app/Contents/Developer/usr/bin/xcodebuild -version
/Applications/Xcode-27.app/Contents/Developer/usr/bin/xcodebuild -version
```

### xcrun Tool Resolution

`xcrun` resolves tool names through the active developer directory, avoiding hard-coded paths:

```bash
xcrun swift --version          # resolves to active Xcode's swift
xcrun xcodebuild -version      # resolves xcodebuild
xcrun simctl list              # simulator control
xcrun notarytool               # Apple notarization tool
```

---

## App Store vs Direct Download

| Method | Pros | Cons |
|---|---|---|
| App Store | Auto-updates, simple install | Can update automatically (breaking CI), no version pinning |
| Direct .xip download | Version control, multiple versions | Large download |

**Direct download locations:**
- https://developer.apple.com/download/all/ (requires Apple Developer account)
- Extract: `xip --expand Xcode_27.3.xip` then move to /Applications

**Recommended practice for CI:**
- Download specific Xcode .xip from developer.apple.com
- Verify checksum before install
- Rename to `Xcode-27.app` for coexistence
- Lock CI images to specific Xcode version

---

## Xcode Command Line Tools (CLT)

CLT provides compilers and Unix tools without the full Xcode GUI.

### CLT vs Full Xcode

| Feature | CLT Only | Full Xcode |
|---|---|---|
| clang/clang++ | Yes | Yes |
| swift compiler | Yes | Yes |
| iOS/macOS SDKs | macOS SDK only | All platform SDKs |
| Simulator | No | Yes |
| Interface Builder | No | Yes |
| `xcodebuild`, `xctrace` | No | Yes |
| Instruments | No | Yes |

### CLT Install Methods

```bash
# Interactive (triggers GUI dialog)
xcode-select --install

# Find available CLT packages
softwareupdate --list | grep "Command Line"

# Install a package, using the exact label that --list printed
softwareupdate --install "<label>" --agree-to-license

# Silent from a .pkg downloaded from developer.apple.com (MDM deployment)
installer -pkg /tmp/<Command_Line_Tools>.pkg -target /
```

### CLT Version Check

```bash
pkgutil --pkg-info=com.apple.pkg.CLTools_Executables 2>/dev/null | grep version
xcode-select --version
```

Only one CLT version can be installed at a time. Check for a new one after a macOS upgrade. Remove with `sudo rm -rf /Library/Developer/CommandLineTools`.

---

## Xcode 27 Changes

- Swift 6.4 and the 27 SDKs.
- Apple silicon only. The macOS 27 SDK still back-deploys Universal apps to macOS 12, and Intel builds can be tested under Rosetta on macOS 27.
- With a macOS or DriverKit deployment target of 27.0 or later, `ARCHS_STANDARD` no longer includes `x86_64`. Add it to `ARCHS` if still needed.
- ld64 is removed and `-ld_classic` is no longer supported.
- Coding Intelligence: agents can boot simulators and verify UI, plug-ins (skills, MCP servers, Agent Client Protocol), filesystem access controls, Google Gemini added.
- Simulator: `simctl reboot`; runtimes ship a prebuilt dyld cache.
- `devicectl` JSON: `hardwareProperties`, `deviceProperties` and `connectionProperties` are deprecated in favor of `properties`.
- `PreviewProvider` and On Demand Resources are deprecated (use `#Preview` and Background Assets).

Source: https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes

## Xcode 26 Changes

- Swift 6.2 (6.2.x, then 6.3 from 26.4). Coding assistant with ChatGPT, Claude or other providers; `#Playground`; Icon Composer.
- Compilation caching (opt-in) for Swift and C-family languages: the "Enable Compilation Caching" setting, `COMPILATION_CACHE_ENABLE_CACHING = YES`. Useful for clean builds and branch switching.
- "Approachable Concurrency" and "Default Actor Isolation" build settings (see `swift-migration.md`).

Source: https://developer.apple.com/documentation/xcode-release-notes/xcode-26-release-notes

## Older Releases

Xcode 15 and 16 cannot build App Store uploads. Keep them only to maintain or migrate old projects.

- Xcode 15: Swift macros, SwiftData, Observation (`@Observable`), parameter packs, String Catalogs, `#Preview`.
- Xcode 16: Swift 6 language mode and typed throws, explicit modules, predictive code completion.

## Foundation Models (OS 26 and later)

- Requires macOS 26 or later on a device that supports Apple Intelligence, with Apple Intelligence turned on.
- OS 27 adds Private Cloud Compute (`PrivateCloudComputeLanguageModel`, needs an entitlement), image input, and a `LanguageModel` protocol for other models.
- MDM has no single on/off key. Use the per-feature keys of the `com.apple.configuration.intelligence.settings` declaration (macOS 26.4+, supervised) and the restrictions payload.

Source: https://developer.apple.com/documentation/foundationmodels

## Components and Simulator Runtimes

```bash
xcodebuild -runFirstLaunch                                  # required system components
xcodebuild -runFirstLaunch -checkForNewerComponents         # hardware support between releases
xcodebuild -downloadPlatform iOS                            # simulator runtime (arm64 variant on Apple silicon)
xcodebuild -downloadPlatform iOS -architectureVariant universal -exportPath ~/Downloads
xcodebuild -importPlatform <runtime.dmg>
xcodebuild -downloadComponent metalToolchain
```

---

## SDK and Platform Support Matrix

| Xcode | macOS SDK | iOS SDK | watchOS SDK | tvOS SDK | visionOS SDK |
|---|---|---|---|---|---|
| 15.x | 14.x | 17.x | 10.x | 17.x | 1.x |
| 16.x | 15.x | 18.x | 11.x | 18.x | 2.x |
| 26.x | 26.x | 26.x | 26.x | 26.x | 26.x |
| 27.x | 27.x | 27.x | 27.x | 27.x | 27.x |

Xcode 27 deployment targets: macOS 12 to 27, iOS/iPadOS/tvOS 15 to 27, watchOS 9 to 27, visionOS 1 to 27.

### SDK Path Resolution

```bash
# Show active macOS SDK path
xcrun --show-sdk-path --sdk macosx

# Show SDK version
xcrun --show-sdk-version --sdk macosx

# List all available SDKs
xcodebuild -showsdks
```

---

## License Acceptance

Xcode requires license acceptance before use. On CI servers, accept non-interactively:

```bash
sudo xcodebuild -license accept
```

Verify:
```bash
xcodebuild -license check  # exits 0 if accepted
```
