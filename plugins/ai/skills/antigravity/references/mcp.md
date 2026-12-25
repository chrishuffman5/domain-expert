# MCP servers in Antigravity

Load this to add, debug or authenticate an MCP server for `agy` or the App. For the protocol itself or writing a server, use the `mcp` skill.

## Config files and precedence
> Source: https://antigravity.google/docs/mcp

| Scope | File |
|---|---|
| Global (App + CLI) | `~/.gemini/config/mcp_config.json` |
| Workspace | `.agents/mcp_config.json` |
| Plugin | `<plugin-root>/mcp_config.json`, servers namespaced `<plugin>_<server>` |

- When two files define the same server name, the server that is already running keeps the name.
- MCP is NOT configured in `~/.gemini/settings.json` (Gemini CLI style) or in `~/.gemini/antigravity-cli/settings.json`.
- Since 1.5.29 the CLI writes `mcp_config.json` with owner-only permissions.
- Shell management: `agy mcp add|remove|list|enable|disable` (see cli-reference.md); TUI: `/mcp`.

## Server properties
> Source: https://antigravity.google/docs/mcp

```json
{
  "mcpServers": {
    "local-tools": {
      "command": "/path/to/server-binary",
      "args": ["--stdio"],
      "env": { "API_TOKEN": "<token>" },
      "disabledTools": ["dangerous_tool"]
    },
    "docs": {
      "serverUrl": "https://mcp.example.com/mcp",
      "headers": { "Authorization": "Bearer <token>" },
      "timeoutSeconds": 120
    }
  }
}
```
- stdio: `command`, `args`, `env`, `cwd`.
- Streamable HTTP: `serverUrl` (`url` is also accepted), `headers`.
- `authProviderType: "google_credentials"` attaches Google credentials, only for googleapis.com/google.com hosts, localhost or unix sockets.
- `oauth: { clientId, clientSecret }` for manual OAuth client credentials.
- `disabled`, `enabledTools`, `disabledTools`, per-tool `tools.<name>: { eager, background: "off"|"always" }`.
- `timeoutSeconds`: defaults are 180 s per call and 300 s to connect; negative disables the timeout; 0 keeps defaults.
- NOT supported: legacy HTTP+SSE transport, `httpUrl`, `sseUrl`. For an SSE-only server use its Streamable HTTP URL or wrap it with `npx -y mcp-remote <url>`.
- `${VAR}` placeholders are documented for plugin `mcp_config.json` files that declare `variables` (the plugin installs disabled until values are filled in). Env-var expansion in a personal `mcp_config.json` is not confirmed in this skill's sources; verify before relying on it.

## Lazy loading and tool names
> Source: https://antigravity.google/docs/mcp
> Source: https://antigravity.google/docs/hooks

- By default tool schemas are cached under `~/.gemini/antigravity-cli/mcp/<server>/` and called through the generic `call_mcp_tool` tool, keeping the 20,000-token customization budget small.
- `"eager": true` exposes a tool directly as `mcp_<server>_<tool>`. Hook matchers that should catch both: `"call_mcp_tool|mcp_.*"`.
- `notifications/tools/list_changed` is honoured.
- Permission rules: `mcp(server/tool)`, `mcp(server/*)`, `mcp(*)`; MCP calls default to Ask.

## OAuth
> Source: https://antigravity.google/docs/mcp

- PKCE flow. Client registration order: manual `oauth` credentials, then CIMD, then DCR.
- Redirect URI `https://antigravity.google/oauth-callback`; Remote Agents use `https://antigravity.google.com/oauth/callback`.
- Tokens are stored in `~/.gemini/antigravity/mcp_oauth_tokens.json`.
- 1.6.4 rejects malformed server URLs and URLs with embedded credentials, and blocks `https://` to `http://` OAuth redirect downgrades.
- Since 1.5.30 outbound Streamable HTTP and OAuth requests send `User-Agent: antigravity-client/<version>` (was `Go-http-client`); a per-server custom User-Agent is still honoured same-origin. Update any server-side allowlists keyed on the old agent.

## `/mcp` panel
> Source: https://antigravity.google/docs/mcp

- Status glyphs: ✓ connected, `initializing...`, ✗ failed, `-` disabled. Badges `[Authed]` / `[Auth Needed]`.
- Actions: Restart, Disable/Enable, Authenticate, Sign Out.

## CLI vs App differences
> Source: https://antigravity.google/docs/mcp-apps

- MCP Apps (interactive UI from tools) are App-only. The CLI runs those tools as plain text and ignores `_meta.ui.visibility`.
- Remote Agents do not get local MCP servers.

## Sources
- https://antigravity.google/docs/mcp
- https://antigravity.google/docs/mcp-apps
- https://antigravity.google/docs/hooks
- https://antigravity.google/docs/permissions
- https://antigravity.google/docs/cli/gcli-migration
- https://antigravity.google/docs/migration/claude-code
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

Fetched: 2026-12-14. Re-verified 2026-12-25 against: MCP page and repo CHANGELOG (other pages not re-read).
