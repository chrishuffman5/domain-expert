# Locators, Actionability, Assertions, Fixtures

## Locator choice
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/locators.md

| Locator | Use for |
|---|---|
| `getByRole` | Default for interactive elements; closest to what users and assistive tech perceive |
| `getByLabel` | Form fields |
| `getByPlaceholder` | Fields without a label |
| `getByText` | Non-interactive elements (div, span, p) |
| `getByAltText`, `getByTitle` | Images, titled elements |
| `getByTestId` | Explicit contract; attribute defaults to `data-testid`, change with `use: { testIdAttribute: 'data-pw' }` |

- Avoid CSS and XPath: they follow DOM structure and break with it.
- Locators pierce open shadow roots. XPath does not, and closed roots are unsupported.

## Strictness and narrowing
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/locators.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

- An operation that needs one element throws a strict mode violation when several match. Multi-element operations such as `count()` do not.
- Narrow with `filter({ hasText, hasNotText, has, hasNot })`, chaining, `and()` or `or()`.
- `first()`, `last()` and `nth()` turn strictness off. Use them only when position is the thing under test.
- `locator.visible()` (1.63+) replaces the `:visible` pseudo-class.
- `page.frameLocator()` with no selector searches every frame (1.63+) and errors if matches span several frames.
- `locator.within(other)` is available from 1.64.
- `locateOnlyVisible` (1.66+, default `false`) makes locators, including `first`/`last`/`nth`, consider visible elements only.

## Actionability checks
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/actionability.md

| Action | Visible | Stable | Receives events | Enabled | Editable | Not inert |
|---|---|---|---|---|---|---|
| check, uncheck, setChecked, click, dblclick, tap | yes | yes | yes | yes | - | yes |
| hover, dragTo | yes | yes | yes | - | - | - |
| screenshot | yes | yes | - | - | - | - |
| fill, clear | yes | - | - | yes | yes | yes |
| selectOption | yes | - | - | yes | - | yes |
| selectText | yes | - | - | - | - | - |
| scrollIntoViewIfNeeded | - | yes | - | - | - | - |
| blur, dispatchEvent, focus, press, pressSequentially, setInputFiles | - | - | - | - | - | - |

- Visible means a non-empty bounding box and no `visibility: hidden`. `opacity: 0` is visible.
- When checks do not pass in time, the action throws `TimeoutError`.
- `force: true` disables non-essential checks; for `click`, the receives-events check.

## Assertions
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-assertions-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/actionability.md

Auto-retrying, always `await`:
- Locator state: `toBeAttached`, `toBeChecked`, `toBeDisabled`, `toBeEditable`, `toBeEmpty`, `toBeEnabled`, `toBeFocused`, `toBeHidden`, `toBeInViewport`, `toBeVisible`
- Locator content: `toContainText`, `toContainClass`, `toHaveText`, `toHaveValue`, `toHaveValues`, `toHaveCount`, `toHaveAttribute`, `toHaveClass`, `toHaveCSS`, `toHaveId`, `toHaveJSProperty`, `toHaveRole`, `toHaveAccessibleName`, `toHaveAccessibleDescription`
- Snapshots: `toHaveScreenshot`, `toMatchAriaSnapshot`
- Page: `toHaveTitle`, `toHaveURL`. API response: `toBeOK`

Non-retrying (`toBe`, `toEqual`, `toContain`, `toBeTruthy`): only for values that are already settled.

- `expect.poll`: timeout 5 s, intervals `[100, 250, 500, 1000]` ms.
- `toPass`: default timeout 0, and it ignores the `expect` timeout. Always pass `{ timeout }`.
- `expect.soft` marks the test failed and continues (test runner only). Guard later steps with `expect(test.info().errors).toHaveLength(0)`.
- Reuse settings with `expect.configure({ timeout, soft })`; add matchers with `expect.extend`; combine modules with `mergeExpects`.
- Add context to a failure: `expect(locator, 'should be logged in').toBeVisible()`.

## Fixtures
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-fixtures-js.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

```ts
import { test as base } from '@playwright/test';

class TodoPage { constructor(readonly page: import('@playwright/test').Page) {} }

export const test = base.extend<{ todoPage: TodoPage }>({
  todoPage: async ({ page }, use) => {
    await page.goto('/');           // setup
    await use(new TodoPage(page));  // test body runs here
    // teardown goes here
  },
});
```

| Option | Effect |
|---|---|
| `{ scope: 'worker' }` | Set up once per worker, torn down when the worker stops; own timeout equal to the test timeout |
| `{ auto: true }` | Runs without being requested; with worker scope it replaces `beforeAll`/`afterAll` |
| `{ option: true }` | Value can be set from project `use`; wrap array values in another array |
| `{ timeout: 60000 }` | Separate limit; otherwise setup counts against the test timeout |
| `{ box: true }` or `'self'` | Hides fixture steps in reports |

- Pass options as a tuple: `name: [async ({}, use) => { ... }, { scope: 'worker' }]`.
- Combine modules with `mergeTests(a, b)`.
- Since 1.60 the runner errors when config overrides a fixture that is not an option.

## Sources

- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/locators.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/actionability.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-assertions-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-fixtures-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/release-notes-js.md

Fetched: 2026-12-24
