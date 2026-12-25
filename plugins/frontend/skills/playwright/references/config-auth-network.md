# Configuration, Projects, Auth State, Mocking, API Testing

## Config defaults worth knowing
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-configuration-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- Test files match `**/*.@(spec|test).?(c|m)[jt]s?(x)`. A setup file such as `auth.setup.ts` needs its own `testMatch`.
- Artifacts go to `test-results` (`outputDir`).
- `workers` takes a number or a percentage such as `'50%'`. Zero and negative values are rejected since 1.60.

## webServer
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-webserver-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

| Option | Default / behaviour |
|---|---|
| `url` | Ready on 2xx, 3xx, 400, 401, 402, 403 |
| `port` | Deprecated; use `url` |
| `timeout` | 60000 ms |
| `reuseExistingServer` | Set `!process.env.CI` so CI always starts fresh |
| `stdout` / `stderr` | `ignore` / `pipe`; set `stdout: 'pipe'` when startup fails silently |
| `env` | `PLAYWRIGHT_TEST=1` is added |
| `wait` | Regex on output that signals readiness |
| `gracefulShutdown` | Unset: SIGKILL to the process group; ignored on Windows |
| `ignoreHTTPSErrors` | `false` |

Per-project `webServer` (1.66+) starts only when that project or a dependent is selected, and is not available in globalSetup/globalTeardown.

## Projects and dependencies
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-projects-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- `dependencies: ['setup']` runs setup first, with fixtures, traces and reporting. If it fails, dependents do not run.
- `teardown` names a project that runs after all dependents.
- `--grep`, `--shard`, `file:line` and `test.only` filter primary tests only; dependencies still run. `--no-deps` skips dependencies and teardowns.
- `TestProject.default` (1.64+) can keep a project configured but out of default runs.

## One account per worker
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md

Use when tests change server-side state. `parallelIndex` stays in `0..workers-1` across worker restarts, so you need only as many accounts as workers.

```ts
import { test as base, expect } from '@playwright/test';
import fs from 'fs';
import path from 'path';

export const test = base.extend<{}, { workerStorageState: string }>({
  storageState: ({ workerStorageState }, use) => use(workerStorageState),
  workerStorageState: [async ({ browser }, use) => {
    const id = test.info().parallelIndex;
    const file = path.resolve(test.info().project.outputDir, `.auth/${id}.json`);
    if (!fs.existsSync(file)) {
      const page = await browser.newPage({
        storageState: undefined,                    // start logged out
        baseURL: test.info().project.use.baseURL,   // not inherited here
      });
      await page.goto('/login');
      await page.getByLabel('Email').fill(`e2e-user-${id}@example.com`);
      await page.getByLabel('Password').fill(process.env.E2E_PASSWORD!);
      await page.getByRole('button', { name: 'Sign in' }).click();
      await expect(page.getByRole('heading', { name: 'Dashboard' })).toBeVisible();
      await page.context().storageState({ path: file });
      await page.close();
    }
    await use(file);
  }, { scope: 'worker' }],
});
export { expect };
```

Files under `outputDir` are cleaned before each run, so stale logins do not survive.

## What storageState covers
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md

| State | Saved |
|---|---|
| Cookies, localStorage | Yes |
| Virtual WebAuthn credentials (passkeys) | Yes |
| IndexedDB | Only with `indexedDB: true` |
| sessionStorage | Never; `page.evaluate` to read, `addInitScript` to restore |

API login is often faster: `await requestContext.storageState({ path })`, then `browser.newContext({ storageState: path })`.

## Routing and HAR
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/mock.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/network.md

- Handlers end with `route.fulfill`, `abort`, `continue` or `fallback` (pass to the next handler). `route.fetch()` gets the real response to modify.
- `context.route` applies to the whole context; `page.route` to one page.
- Record with `page.routeFromHAR(path, { url, update: true })`; remove `update` to replay.
- Only requests that reach `routeFromHAR` are recorded. A handler that already fulfilled, aborted or continued a request keeps it out.
- Replay matches URL, method and POST body strictly. Bodies with timestamps or random ids will miss.
- A `.zip` HAR stores payloads separately. HARs hold headers, cookies and content: scrub before committing.
- WebSockets: `page.routeWebSocket(url, ws => ...)`.
- Service Workers can hide network events: `serviceWorkers: 'block'`.

## Proxy and HTTP credentials
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/network.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/params.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

```ts
use: {
  httpCredentials: {
    username: process.env.SITE_USER!,
    password: process.env.SITE_PASSWORD!,
    origin: 'https://staging.example.com',   // required for safety
  },
},
```

- An array of credentials covers several origins.
- `send: 'always'` affects only API request contexts; the default is `'unauthorized'`.
- `proxy: { server, username, password, bypass }` works globally or per context, for HTTP(S) and SOCKSv5. Since 1.65 proxy credentials are no longer sent to websites, so do not rely on them for site auth.

## API testing
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api-testing-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

```ts
test('creates an item', async ({ request }) => {
  const res = await request.post('/api/items', { data: { name: 'x' } });
  await expect(res).toBeOK();
});
```

- The `request` fixture honours `baseURL` and `extraHTTPHeaders`. Put the Authorization header there, with the token from an environment variable.
- `page.request` and `context.request` share the browser's cookies, and a `Set-Cookie` response updates them. `request.newContext()` is isolated; `dispose()` it.
- Use API calls for setup and for checking server state after UI steps.
- `APIResponse.securityDetails()` and `serverAddr()` exist since 1.61; `APIRequestContext.addCookies/cookies/clearCookies` since 1.64.

## Sources

- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-configuration-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-webserver-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-projects-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/mock.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/network.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/params.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api-testing-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

Fetched: 2026-12-24
