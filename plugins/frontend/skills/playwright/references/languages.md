# Python, .NET and Java Bindings

## Choosing a runner
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/languages.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-python.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-java.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-csharp.md

| Language | Runner | Requires |
|---|---|---|
| JS/TS | `@playwright/test` | Current Node 22, 24 or 26 |
| Python | Pytest plugin (recommended) | Python 3.8+ |
| .NET | MSTest, NUnit, xUnit, xUnit v3 base classes | .NET Standard 2.0; .NET 8 recommended |
| Java | JUnit or TestNG | Java 8+ |

- `playwright.config.ts`, projects, sharding, fixtures and `retries` belong to the JS runner. In other languages use the host runner's equivalents.
- Packages still declare Node 20 or later, but Node 20 has not been tested since 1.65. Use 22 or later.
- Operating systems: Windows 11+, Server 2019+ or WSL; macOS 14+; Debian 12 or 13; Ubuntu 22.04, 24.04 or 26.04. The intro page lists macOS 14, but the 1.59 notes remove its WebKit build, so run WebKit on a newer macOS.
- From 1.65 the bundled Node 26 needs `libatomic.so.1` on Linux. Slim images such as `python:*-slim` need `apt-get install libatomic1`.

## Installing browsers
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci.md

```bash
playwright install --with-deps                                        # Python
pwsh bin/Debug/netX/playwright.ps1 install --with-deps                # .NET, after build
```

Java passes the same arguments through `mvn exec:java ... -D exec.args="install --with-deps"`.

## Python
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-runners-python.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer.md

```bash
pytest --browser chromium --browser webkit --tracing retain-on-failure
pip install pytest-xdist && pytest --numprocesses auto
```

- `--browser` repeats and defaults to chromium. Tracing is off by default. Output goes to `test-results`.
- Async tests: use `pytest-playwright-asyncio` with `pytest-asyncio>=0.26.0`, and set `asyncio_default_test_loop_scope = session`.
- From 1.66, regexes with Python-only syntax (`\A`, `(?P<n>)`, `(?i)`, `{,3}`) are rejected.

## .NET
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-runners-csharp.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-csharp.md

| Package | Parallelism |
|---|---|
| `Microsoft.Playwright.NUnit` | `ParallelScope.Self`; `-- NUnit.NumberOfTestWorkers=5` |
| `Microsoft.Playwright.MSTest` | Class level only; `-- MSTest.Parallelize.Workers=4` |
| `Microsoft.Playwright.Xunit`, `.Xunit.v3` | `-- xUnit.MaxParallelThreads=5` |

- Playwright adds no retries. Use the NUnit or MSTest attribute (MSTest `[Retry]` needs 3.8+) or `Microsoft.Testing.Extensions.Retry`. xUnit v2 cannot retry.
- From 1.66, event handlers run on a dedicated thread per connection. Never call `.Result` or `.Wait()` on Playwright calls inside them, and do not expect `AsyncLocal` or `TestContext` values there.

## Java
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-runners-java.md

- Playwright objects are not thread-safe. Create one `Playwright` instance per thread.
- JUnit runs sequentially by default. Parallel by class:

```properties
junit.jupiter.execution.parallel.enabled=true
junit.jupiter.execution.parallel.mode.default=same_thread
junit.jupiter.execution.parallel.mode.classes.default=concurrent
```

## Traces outside JS
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer.md

Java and .NET have no trace config: call `context.tracing().start(...)` and `stop(...)`. Open the file with `playwright show-trace`, `pwsh bin/Debug/netX/playwright.ps1 show-trace` or the Maven exec form.

## Sources

- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/languages.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-python.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-java.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/intro-csharp.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-runners-python.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-runners-csharp.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-runners-java.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-python.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-csharp.md

Fetched: 2026-12-24
