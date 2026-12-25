# TypeScript Agent SDK 0.3.x package-version changes

Read this when TypeScript SDK code references an API that no longer exists, or when pinning a minimum `@anthropic-ai/claude-agent-sdk` version for a feature.

Only the changes documented on the Agent SDK doc pages fetched 2026-08-05 appear here. For the full history consult the changelogs listed under Sources.

## Removed: experimental V2 session API

> Source: https://code.claude.com/docs/en/agent-sdk/sessions

- **0.3.142** — the experimental V2 session API (`createSession()` with send/stream) was **removed**. Migrate to `query()` plus the session options (`continue`, `resume`, `forkSession`, `sessionId`, `persistSession`).

Code written against `createSession()` will fail to resolve the export on 0.3.142 and later. There is no compatibility shim documented.

## Added: `Workflow` tool

> Source: https://code.claude.com/docs/en/agent-sdk/subagents

- **0.3.149+** — the `Workflow` tool is available for coordinating dozens-to-hundreds of agents. It moves orchestration into a script executed outside the conversation context instead of turn-by-turn delegation. Include `"Workflow"` in `allowedTools` to use it.

## Changes after 2026-08-05 (latest npm release 0.3.358 as of 2026-12-25, parity with Claude Code 2.1.358)

> Source: https://raw.githubusercontent.com/anthropics/claude-agent-sdk-typescript/main/CHANGELOG.md

- **0.3.354** — `stoppedByMessage` on Grep/Glob output; `persistSession: false` removes a background task's `output_file` at normal exit; `SubagentStop` hooks can no longer block structured output (use a `PreToolUse` hook on `StructuredOutput`).
- **0.3.353** — `SubagentStop` hooks can block a subagent that reports through `SubagentHandback`.
- **0.3.352** — `renameSession()`/`tagSession()`/`deleteSession()` errors carry `code: 'SESSION_NOT_FOUND'`.
- **0.3.349** — options are copied at `query()`/`startup()`/`prewarm()`, so later mutation is not sent; an already-aborted `abortController` starts no process.
- **0.3.347 (breaking)** — read-only and `acceptEdits` Bash commands containing `$`, brackets, comments, assignments, newlines or non-ASCII letters now go to `canUseTool` (`dontAsk` or no callback denies them).
- **0.3.333 (breaking)** — `mcpServersDelivery` defaults to `'initialize'`: apps that start their own Claude Code older than 2.1.326 with stdio/HTTP/SSE `mcpServers` must update it or set `'argv'`.
- **0.3.345** — `settingsDelivery: 'initialize'` added (needs Claude Code 2.1.327+); leaving it unset is deprecated (future default `'initialize'`). Prompt streams/`streamInput()` passing `assistant` or `compact_boundary` messages are deprecated (use `resume`); control messages are refused with a `TypeError` as of 0.3.346.
- **0.3.340** — `acceptEdits` no longer covers `mv`. The `@modelcontextprotocol/sdk` (v1) peer dependency is deprecated; a later 0.3.x replaces it with `@modelcontextprotocol/server` `^2.3.0` and `createSdkMcpServer().instance` changes type (`createSdkMcpServer({name, tools})` and `tool()` keep their arguments).
- **0.3.339** — `askWhenAutoModeCannotCheck` option. **0.3.337** — a run with an action auto mode could not check ends `is_error: true` and throws (`CLAUDE_CODE_DISABLE_UNCHECKED_ACTIONS_ERROR=1` opts out).
- **0.3.332** — `Query.setPermissionMode()` resolves `{ mode }` or `undefined` (was `void`).
- **0.3.327** — `query()`/`startup()`/`prewarm()` refuse unserializable options; hook options must be arrays (breaking); `createSdkMcpServer()` servers inside an agent's `mcpServers` are ignored with a warning.

## Version-pinning implication for the bundled CLI

> Source: https://code.claude.com/docs/en/agent-sdk/hosting

The native Claude Code binary bundled with the SDK is **pinned to the SDK package version** — updating the CLI means updating the SDK package. Follow semver: take patches continuously and review the changelog before taking minors. Consequently, any Claude Code v2.1.x gate documented in `claude-code-2.1.md` is reached by upgrading the SDK package, not by upgrading Claude Code separately.

## Sources

- https://code.claude.com/docs/en/agent-sdk/sessions
- https://code.claude.com/docs/en/agent-sdk/subagents
- https://code.claude.com/docs/en/agent-sdk/hosting
- https://code.claude.com/docs/en/agent-sdk/overview
- https://github.com/anthropics/claude-agent-sdk-typescript/blob/main/CHANGELOG.md
- https://github.com/anthropics/claude-agent-sdk-python/blob/main/CHANGELOG.md

Fetched: 2026-08-05
Re-verified 2026-12-25: https://github.com/anthropics/claude-agent-sdk-typescript/blob/main/CHANGELOG.md, npm registry
Re-verified 2026-12-14: https://raw.githubusercontent.com/anthropics/claude-agent-sdk-typescript/main/CHANGELOG.md, https://code.claude.com/docs/en/agent-sdk/subagents, https://code.claude.com/docs/en/agent-sdk/typescript
