# Swift Migration Reference

Checked 2026-12-25. Latest: Swift 6.4 (Xcode 27.x). Open-source `RELEASE` tags reach 6.4.4 (github.com/swiftlang/swift). Xcode-to-Swift mapping: `xcode-versions.md`.

## Swift Release Series

### Swift 5.9 (Xcode 15, Sonoma)

**Major Features:**
- **Swift Macros** -- Compile-time code generation via `@attached` and `@freestanding` macros
- **SwiftData** -- Declarative persistent data framework (CoreData successor)
- **Observation framework** -- `@Observable` macro replaces `ObservableObject`/`@Published` pattern
- **Variadic generics** -- Parameter packs for generic functions with variable argument counts

**Impact on Migration:**
- Macros are additive; no breaking changes from Swift 5.8
- SwiftData is opt-in; CoreData code continues to work
- `@Observable` is opt-in; `ObservableObject` is not deprecated
- Variadic generics enable new API patterns but do not break existing code

---

### Swift 6.0 (Xcode 16, Sequoia)

**Major Features:**
- **Swift 6 language mode** -- Data races are compile errors. It is opt-in per target; installing a Swift 6 compiler does not turn it on
- **Complete concurrency checking** -- Actor isolation and `Sendable` checks across module boundaries
- **Typed throws** -- `throws(ErrorType)` declarations for precise error types

**Migration Path:**

In the Swift 6 language mode the compiler flags unsafe shared mutable state as errors. Migrate module by module while still in Swift 5 mode, where the same checks are warnings.

#### Step 1: Enable Warnings First

```
// Xcode build settings or xcconfig, Swift 5 mode ("Strict Concurrency Checking")
SWIFT_STRICT_CONCURRENCY = targeted

// Package.swift, tools 6.0+, pre-Swift 6 mode (complete checking as warnings)
.enableUpcomingFeature("StrictConcurrency")
```

Three levels:
| Level | Behavior |
|---|---|
| `minimal` | Default before Swift 6 mode |
| `targeted` | Intermediate level |
| `complete` | All checks, as warnings in Swift 5 mode; Swift 6 mode makes them errors |

#### Step 2: Fix Sendable Conformances

Common patterns:

```swift
// Before: Shared mutable state
class AppState {
    var counter = 0  // ERROR: not Sendable
}

// After: Actor isolation
actor AppState {
    var counter = 0  // Safe: actor-isolated
}

// Or: Sendable value type
struct AppState: Sendable {
    let counter: Int  // Immutable value type is Sendable
}
```

#### Step 3: Address @MainActor Requirements

UI-related code must be explicitly `@MainActor`:

```swift
@MainActor
class ViewModel: ObservableObject {
    @Published var items: [Item] = []

    func loadItems() async {
        let data = await fetchFromNetwork()
        items = data  // Safe: @MainActor isolated
    }
}
```

#### Step 4: Handle Closures and Callbacks

Closures crossing isolation boundaries must capture only `Sendable` values:

```swift
// Before: captures non-Sendable reference
Task.detached {
    viewModel.update(data)  // ERROR: viewModel not Sendable
}

// After: explicit MainActor context
Task { @MainActor in
    viewModel.update(data)  // Safe: runs on MainActor
}
```

#### Step 5: Enable Complete Enforcement

```
SWIFT_STRICT_CONCURRENCY = complete
```

Once all warnings are resolved at `targeted` level, move to `complete`, fix the rest, then set `SWIFT_VERSION = 6` (command line: `-swift-version 6`).

#### Common Sendable Patterns

| Situation | Solution |
|---|---|
| Shared mutable class | Convert to `actor` |
| Immutable shared data | Make `struct` or mark `Sendable` |
| Callback-based API | Wrap with `withCheckedContinuation` |
| Protocol without Sendable | Add `: Sendable` constraint |
| Global variable | Mark `@MainActor` or use actor |
| NSObject subclass | Mark `@unchecked Sendable` (audit for thread safety) |

#### Typed Throws

Swift 6.0 adds typed throws for precise error handling:

```swift
// Before
func load() throws -> Data { ... }

// After: callers know the exact error type
func load() throws(NetworkError) -> Data { ... }

do throws(NetworkError) {
    let data = try load()
} catch {
    // error is NetworkError, not any Error
    switch error {
    case .timeout: ...
    case .notFound: ...
    }
}
```

---

### Swift 6.2 (Xcode 26.0 to 26.3)

**Concurrency:**
- **Default actor isolation** (SE-0466): per module, `MainActor` or `nonisolated` (default). Xcode "Default Actor Isolation" (`SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`), SwiftPM `.defaultIsolation(MainActor.self)`, compiler `-default-isolation MainActor`.
- **`NonisolatedNonsendingByDefault`** (SE-0461): nonisolated async functions run on the caller's actor. Mark functions that must run concurrently `@concurrent`.
- **Approachable Concurrency** (`SWIFT_APPROACHABLE_CONCURRENCY`, Swift 4.x/5 mode): enables `DisableOutwardActorInference`, `GlobalActorIsolatedTypesUsability`, `InferIsolatedConformances`, `InferSendableFromCaptures` and `NonisolatedNonsendingByDefault`.
- **Migration tool:** `swift package migrate --to-feature NonisolatedNonsendingByDefault` (add `--targets <name>` to limit it).

**Also:** `InlineArray`, `Span`, opt-in strict memory safety, SwiftPM warning control (`treatWarning`, `treatAllWarnings`), prebuilt swift-syntax for faster macro builds, WebAssembly support.

`nonisolated(unsafe)` is older (Swift 5.10, SE-0412). It disables the check for one stored property or global; you must synchronize access yourself.

```swift
nonisolated(unsafe) var sharedConfig: Configuration = .default
```

### Swift 6.4 (Xcode 27)

- `await` in `defer` blocks; `withTaskCancellationShield` for cleanup that ignores cancellation.
- Module selectors (`::`), `@diagnose` for source-level warning control, `some`/`any` optionals without parentheses.
- Noncopyable types can be `Equatable`, `Comparable`, `Hashable`; `Ref`/`MutableRef`, `UniqueBox`, `UniqueArray`.
- Swift Build is the default SwiftPM build system; SBOM generation (SPDX or CycloneDX).
- `XCTAssert` works in Swift Testing tests and `#expect` in XCTest.

Source: https://www.swift.org/blog/swift-6.4-released/

---

## Foundation Models API (OS 26+, not a Swift language feature)

```swift
import FoundationModels

// Basic usage (3 lines)
let session = LanguageModelSession()
let response = try await session.respond(to: "Summarize: \(text)")
print(response.content)
```

**Guided Generation (structured output):**

```swift
@Generable
struct ExtractedData {
    var title: String
    var keywords: [String]
    var sentiment: String
}

let result = try await session.respond(
    to: "Extract from: \(text)",
    generating: ExtractedData.self
)
// result.content.title, .keywords, .sentiment are typed
```

**Tool Calling:**

```swift
struct SearchTool: Tool {
    let name = "search"
    let description = "Search documents"

    @Generable
    struct Arguments {
        @Guide(description: "Search text")
        let query: String
    }

    func call(arguments: Arguments) async throws -> String { ... }
}

let session = LanguageModelSession(tools: [SearchTool()])
```

**Requirements:** a device that supports Apple Intelligence, macOS 26+, Apple Intelligence turned on. MDM controls and OS 27 additions: `xcode-versions.md`.

---

## Swift Toolchain Management

### swift.org Toolchains

Toolchains independent of Xcode come from https://swift.org/download/. Manage them with `swiftly`, the Swift project's toolchain manager.

```bash
# macOS install
curl -L https://download.swift.org/swiftly/darwin/swiftly.pkg > swiftly.pkg
installer -pkg swiftly.pkg -target CurrentUserHomeDirectory
~/.swiftly/bin/swiftly init

swiftly install latest
swiftly use 6.4                    # writes .swift-version in a git repository
swiftly use --global-default 6.4
swiftly use xcode                  # macOS: back to the toolchain of the selected Xcode
swiftly list
```

Toolchains land in `~/Library/Developer/Toolchains/`.

---

## Migration Strategy Recommendations

### From Swift 5.9 to 6.0

1. **Upgrade Xcode** to 16.x
2. **Set `SWIFT_STRICT_CONCURRENCY=targeted`** -- Fix warnings module by module
3. **Convert critical shared state** to actors
4. **Add `@MainActor`** to UI-facing classes
5. **Address `Sendable` conformance** warnings
6. **Move to `SWIFT_STRICT_CONCURRENCY=complete`** when all targeted warnings resolved
7. **Enable Swift 6 language mode** when complete mode is clean
8. **Adopt typed throws** for new code (optional, additive)

### From Swift 6.0 to 6.2 and later

1. **Upgrade Xcode** to 27.x (26.x is enough for App Store uploads today)
2. **Language mode stays 6**; new behavior such as default actor isolation is opt-in
3. **Decide per module** on default actor isolation: `MainActor` suits app and UI targets
4. **Enable `NonisolatedNonsendingByDefault`** with `swift package migrate`, then review where `@concurrent` is needed
5. **Use `nonisolated(unsafe)`** only where you provide the synchronization yourself

### CI/CD Considerations

- Pin Swift version in CI via Xcode version or `.swift-version` file
- Test with `SWIFT_STRICT_CONCURRENCY=complete` in CI even if not yet enforced locally
- Swift Package Manager caches can conflict between Swift versions; clear `~/.swiftpm/cache` after upgrades
- Use `swift build --configuration release` for production-representative CI builds
