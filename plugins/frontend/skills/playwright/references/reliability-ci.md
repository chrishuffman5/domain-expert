# Reliability, Traces, CI, Docker, Snapshots, Component Tests

## Parallelism and locks
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-parallel-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- Default: files run in parallel, tests inside a file run in order in one worker. `fullyParallel: true` or `test.describe.configure({ mode: 'parallel' })` parallelises inside files.
- `TEST_PARALLEL_INDEX` is stable (`0..workers-1`). `TEST_WORKER_INDEX` is unique and changes after a restart. Key accounts and databases on the first.
- Locks (1.63+): `test('x', { lock: 'user-settings' }, async ...)`, string or array. `lock: '-exclusive-'` from 1.65. In default or serial mode the lock is held for the whole file.
- `--shuffle` (1.64+) exposes order dependence.
- Stop early with `-x` or `--max-failures N`.

## Sharding
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-sharding-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- With `fullyParallel`, shards balance by test; otherwise by file.
- Use the `blob` reporter per shard, upload `blob-report`, then `merge-reports`. Pass `--config` when merging reports from different operating systems.
- Set `tag` in config to tell environments apart in the merged report.
- Since 1.65 a sharded run fails with "No tests found" when nothing matches in any shard (`--pass-with-no-tests` allows it), and the blob reporter empties its output directory before writing.

## Retries
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-retries-js.md

- Default 0. Results are passed, flaky (passed on retry) or failed.
- A failure discards the worker and browser, and `beforeAll` runs again. Make `beforeAll` repeatable.
- Use `testInfo.retry` to clean up leftovers of the failed attempt.
- Conditional retries (1.66+) keep infrastructure retries apart from real failures:

```ts
retries: [
  { count: 1 },
  { count: 3, condition: /Target crashed|worker process exited unexpectedly/ },
],
```

| `retryStrategy` | Behaviour |
|---|---|
| `'immediate'` | Default |
| `'deferred'` (1.66+) | At the end of the queue, still parallel |
| `'isolated'` (1.62+) | After everything else, one at a time; best for load-related flakes |

## Timeouts
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-timeouts-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci.md

| Limit | Default | Notes |
|---|---|---|
| Test | 30000 ms | Includes fixture setup and `beforeEach`; teardown and `afterEach` share a separate equal budget |
| `expect` | 5000 ms | `expect: { timeout }` or per assertion |
| `globalTimeout` | none | Always set in CI, below the job timeout |

`test.slow()` triples the test limit; `test.setTimeout(ms)` sets it.

## Debugging and flake commands
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-cli-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/debug.md

| Command | Use |
|---|---|
| `--repeat-each N` | Reproduce a flake |
| `--last-failed` | Rerun only failures |
| `--only-changed [ref]` | Test files changed since a git ref |
| `--fail-on-flaky-tests` | Turn flakes into a failed run |
| `--debug` | Inspector; implies headed, one worker, no timeout |
| `--debug=cli` | Lets an agent attach with `playwright-cli attach`, then `pause-at`, `step-over`, `resume` |
| `--ui` | Interactive mode |

## Traces
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer-intro-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- Modes: `on`, `off`, `on-first-retry`, `on-all-retries`, `retain-on-failure`, `retain-on-first-failure`, `retain-on-failure-and-retries`. `on` slows every test.
- `on-first-retry` records nothing when `retries` is 0. Use `retain-on-failure` for suites without retries.
- `npx playwright show-trace <zip or URL>`.
- `trace.playwright.dev` opens traces entirely in the browser and, per the docs, sends no data out. Fetching `?trace=URL` is subject to CORS.
- Richer snapshots (1.63+): `trace: { mode: 'on', snapshots: { dom: true, aria: true, screen: true } }`.

## Browser installation
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/browsers.md

- `npx playwright install --with-deps` installs browsers and OS packages. Rerun it after each Playwright upgrade.
- `--only-shell` installs just the headless shell, the default headless engine. `--no-shell` skips it; pair it with `channel: 'chromium'` for new headless.
- Branded channels (`chrome`, `msedge`, `-beta`, `-dev`, `-canary`) are not installed by default, and enterprise policies can interfere. Branded Firefox is unsupported.
- Behind a proxy set `HTTPS_PROXY`; for an intercepting CA set `NODE_EXTRA_CA_CERTS`. For slow links raise `PLAYWRIGHT_DOWNLOAD_CONNECTION_TIMEOUT` (idle limit, default 30 s).

## Docker
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/params.md

```bash
docker run -it --rm --init --ipc=host mcr.microsoft.com/playwright:v1.66.0-noble /bin/bash
# Untrusted sites: root disables the Chromium sandbox, so run as pwuser
docker run -it --rm --init --ipc=host --user pwuser \
  --security-opt seccomp=seccomp_profile.json mcr.microsoft.com/playwright:v1.66.0-noble /bin/bash
```

- Suffixes: `noble` (24.04, default), `jammy`, `resolute` (26.04). Language images: `playwright/python`, `/dotnet`, `/java`.
- The launch option `chromiumSandbox` defaults to `false`, so a non-root user alone does not turn the sandbox on. For untrusted sites also set `use: { launchOptions: { chromiumSandbox: true } }`.
- `seccomp_profile.json` is in the microsoft/playwright repository under `utils/docker`.
- `--cap-add=SYS_ADMIN` is only for debugging local launch errors.
- Remote browser: `npx -y playwright@1.66.0 run-server --port 3000 --host 0.0.0.0` inside the container, `PW_TEST_CONNECT_WS_ENDPOINT=ws://127.0.0.1:3000/` in the client. Versions must match. Publish as `-p 127.0.0.1:3000:3000`; the server has no authentication.

## Screenshots
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-snapshots-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- Rendering varies by OS, version, hardware and headless mode. Create baselines in the image CI uses; files are named `name-browser-platform.png`.
- Tune with `maxDiffPixels`, `maxDiffPixelRatio` or `threshold` (per-pixel colour tolerance, default 0.2; 0 strict, 1 lax).
- Hide volatile elements with a stylesheet passed as `stylePath`. Clear hover state with `page.mouse.move(-1, -1)`.
- Update with `--update-snapshots` and review the image diff like code.

## ARIA snapshots
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/aria-snapshots.md

```ts
await expect(page.getByRole('list')).toMatchAriaSnapshot(`
  - list:
    - listitem: /Invoice \\d+/
`);
```

- Partial match by default. Tighten with `/children: equal` or `deep-equal`.
- `{ name: 'main.aria.yml' }` stores the snapshot in a file. `--update-source-method=patch|3way|overwrite` controls inline updates.
- Accessible-name rules changed in 1.65 and 1.66: regenerate and review snapshots when upgrading.

## Accessibility scans
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/accessibility-testing-js.md

```ts
import AxeBuilder from '@axe-core/playwright';

const results = await new AxeBuilder({ page })
  .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa'])
  .analyze();
expect(results.violations).toEqual([]);
```

- The package is third-party (Deque) but documented by Playwright.
- `exclude` drops the element, its descendants and every rule for them; `disableRules` drops one rule everywhere. For known issues, snapshot the violations instead.

## Component testing
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-components-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- Since 1.62: stories in `*.story.tsx|ts|jsx|js|vue`, a gallery at `playwright/gallery/` served by your own dev server, and the built-in `mount('components/X/Story', props)`. The result has `update(props)` and `unmount()`.
- Examples with `ctViteConfig` or JSX inside `mount()` are for the old packages.
- `@playwright/experimental-ct-react`, `-react17` and `-vue` get no more updates. Stay on 1.62 until you have migrated.

## Sources

- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-parallel-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-sharding-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-retries-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-timeouts-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-cli-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/debug.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/trace-viewer-intro-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/browsers.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/params.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-snapshots-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/aria-snapshots.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/accessibility-testing-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-components-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

Fetched: 2026-12-24
