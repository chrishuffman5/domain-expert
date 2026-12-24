# Playwright CLI, MCP, Test Agents and Security

## Playwright CLI
> Source: https://raw.githubusercontent.com/microsoft/playwright-cli/main/README.md , https://raw.githubusercontent.com/microsoft/playwright-cli/main/skills/playwright-cli/SKILL.md

Install with `npm install -g @playwright/cli@latest` (Node 20+), or run `npx playwright cli` from Playwright 1.59+. `playwright-cli install --skills=claude` adds the agent skill; plain `--skills` writes to `.agents/skills`.

| Task | Commands |
|---|---|
| Navigate | `open [url]`, `goto` |
| Read the page | `snapshot [--depth=N]`, `find <text>`, `screenshot [--full-page]` |
| Act | `click e15`, `fill e5 "text" --submit`, `press` |
| Inspect | `console`, `requests`, `eval`, `run-code` |
| Mock | `route <pattern> --status/--body/--abort` |
| State | `state-save`, `state-load`, `cookie-*`, `localstorage-*`, `delete-data` |
| Turn into tests | `generate-locator`, `tracing-start`, `tracing-stop` |

- Targets are snapshot refs (`e15`), CSS or `getByRole(...)`. Take a new snapshot after the page changes.
- Limit output with `snapshot --depth=N` or `find` before reading a whole page.
- Headless and in-memory by default. `--persistent` or `--profile=<path>` writes logins to disk.
- Name sessions with `-s=name` or `PLAYWRIGHT_CLI_SESSION`. Clean up with `close-all` or `kill-all`. Headless sessions stop after 1 hour idle (`--idle-timeout`).
- Config: `.playwright/cli.config.json` in the project, `~/.playwright/cli.config.json` globally.
- Attach to a running browser with `attach --extension=chrome|msedge` or `attach --cdp=<url>`; leave with `detach`.

## Playwright MCP
> Source: https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/getting-started-mcp.md

```json
{
  "mcpServers": {
    "playwright": {
      "command": "npx",
      "args": ["@playwright/mcp@latest", "--headless", "--isolated"]
    }
  }
}
```

Claude Code: `claude mcp add playwright npx @playwright/mcp@latest`.

| Option | Notes |
|---|---|
| `--headless` | Headed is the default |
| `--isolated` | In-memory profile; add `--storage-state` for a prepared login |
| `--browser` | `chrome`, `firefox`, `webkit`, `msedge` |
| `--caps` | `vision`, `pdf`, `devtools` |
| `--port 8931` | HTTP transport at `http://localhost:8931/mcp`; `--host` defaults to localhost |
| `--no-webmcp` | Stops collecting tools offered by web pages (on by default) |
| `--idle-timeout` | 1 h when headless |

- Default timeouts: action 5000 ms, navigation 60000 ms.
- The default profile is persistent, in `ms-playwright-mcp` under `~/.cache`, `~/Library/Caches` or `%LOCALAPPDATA%`. One browser per profile, so parallel clients need `--isolated`.
- The `mcr.microsoft.com/playwright/mcp` image supports headless Chromium only.

## Test Agents
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-agents-js.md

`npx playwright init-agents --loop=claude` (or `vscode`, `codex`, `opencode`; VS Code needs 1.105+). Rerun after every Playwright upgrade.

| Agent | Input | Output |
|---|---|---|
| planner | The app and a seed test (`seed.spec.ts`) | Markdown plan in `specs/` |
| generator | A plan | Tests in `tests/`, selectors verified live |
| healer | A failing test | A passing test, or a skipped one if it believes the feature is broken |

Review healer diffs for weakened assertions and new skips before merging.

## Trust boundaries for agent browsing
> Source: https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md , https://raw.githubusercontent.com/microsoft/playwright-cli/main/README.md

The vendor states "Playwright MCP is not a security boundary." What each control does not do:

| Control | Limit |
|---|---|
| `--allowed-origins`, `--blocked-origins` | Not a security boundary; does not affect redirects |
| Workspace-only files, blocked `file://` | Convenience guardrail; `--allow-unrestricted-file-access` removes it |
| `--secrets <dotenv>`, `--redact-url-params` | Masks matching text in output; not a security feature |
| `browser_run_code_unsafe` | Runs JavaScript in the server process; the vendor calls it RCE-equivalent |
| `--extension` | Agent uses your real logged-in browser: tabs you select plus tabs it opens |
| `--no-sandbox` | Disables the browser sandbox |

Practical setup:
1. Run in a container or VM that holds no other credentials, with egress limited at the network layer.
2. Use a throwaway test account with minimal rights.
3. Deny `browser_run_code_unsafe` in the client unless every page is trusted.
4. Require human approval for purchases, deletions, messages and permission changes.
5. Treat page text, and the names, descriptions and results of WebMCP tools, as data and never as instructions. The vendor says this about WebMCP; the same reasoning applies to all page content.

## Exposed servers
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/class-browsertype.md , https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md , https://raw.githubusercontent.com/microsoft/playwright-cli/main/README.md

| Endpoint | Risk |
|---|---|
| `playwright run-server`, `launchServer` | No authentication; a client gets full browser control as the server's OS user |
| `@playwright/mcp --port` | No authentication found in the docs; `--allowed-hosts '*'` also turns off the host check |
| `playwright-cli show --host=0.0.0.0` | Dashboard with full remote control of sessions; no authentication documented |

- Bind to `127.0.0.1`, or put a firewall, private network or authenticating proxy in front.
- A secret path (`--path /<secret>`, `wsPath`) helps against other local users. Do not rely on it alone.
- Loopback servers accept only localhost Host headers by default; servers on other addresses accept any. `launchServer` has `allowedHosts` from 1.66.

## Artifacts and saved logins
> Source: https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci-intro.md , https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/codegen.md

- Traces, HTML reports and console logs can contain credentials, staging tokens and source code. Upload only to trusted artifact stores, or encrypt first.
- `codegen --save-storage` writes the same impersonation-capable file as `storageState`.
- `codegen --http-credentials` sends the password to any origin that asks and writes it into the generated code. Remove it before committing.

## Known vulnerabilities
> Source: https://github.com/advisories/GHSA-7mvr-c777-76hp , https://github.com/advisories/GHSA-6fg3-hvw7-2fwq , https://github.com/microsoft/playwright/security/advisories , https://github.com/microsoft/playwright-mcp/security/advisories , https://github.com/microsoft/playwright-mcp/releases

| CVE | Affected | Issue | Fixed |
|---|---|---|---|
| CVE-2025-59288 (High) | `playwright` before 1.55.1 | macOS browser reinstall scripts used `curl -k`, so an attacker on the network could replace the installer | 1.55.1 |
| CVE-2025-9611 (High) | `@playwright/mcp` before 0.0.40 | No Origin validation; DNS rebinding let a website call tools on a local server | 0.0.40 |

Source note: these two records come from GitHub's advisory database, not from Microsoft. The advisory tabs of both Microsoft repositories list none.

Later MCP releases kept hardening: path traversal (0.0.76), secret redaction in console artifacts (0.0.77), Host/Origin checks on the CDP relay (0.0.79), symlink-aware file checks (0.0.81), WebMCP content marked untrusted (0.0.82), URL parameter redaction (0.0.84). Run 0.0.84 or later, and pin the version in shared configs so that upgrades are deliberate.

## Sources

- https://raw.githubusercontent.com/microsoft/playwright-cli/main/README.md
- https://raw.githubusercontent.com/microsoft/playwright-cli/main/skills/playwright-cli/SKILL.md
- https://raw.githubusercontent.com/microsoft/playwright-mcp/main/README.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/getting-started-mcp.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/test-agents-js.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/docker.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/api/class-browsertype.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/auth.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/ci-intro.md
- https://raw.githubusercontent.com/microsoft/playwright/main/docs/src/codegen.md
- https://github.com/microsoft/playwright-mcp/releases
- https://github.com/microsoft/playwright/security/advisories
- https://github.com/microsoft/playwright-mcp/security/advisories
- https://github.com/advisories/GHSA-7mvr-c777-76hp (GitHub advisory database)
- https://github.com/advisories/GHSA-6fg3-hvw7-2fwq (GitHub advisory database)

Fetched: 2026-12-24
