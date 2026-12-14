# Headless mode (`agy -p`), output formats, exit codes, CI

Load this for scripting `agy`, parsing JSON or stream-json, structured output with `--json-schema`, exit-code handling, CI credentials, or the Terms of Service limits on automation.

## Basics
> Source: https://antigravity.google/docs/cli/headless

- `agy -p "<prompt>"` (aliases `--print`, `--prompt`) runs once and exits. stdout carries the response; stderr carries diagnostics, auth prompts, progress and permission notices.
- Headless uses cached credentials. A non-interactive run that is not authenticated exits with `authentication required` instead of hanging (the numeric exit code: docs do not state it).
- Since 1.5.0 headless waits for background tasks before exiting. The default timeout is unlimited (since 1.2.6; it was 5 minutes). Always pass `--print-timeout`.
- Continue a conversation with `-c` or `--conversation <id>`; since 1.5.20 an unknown ID exits non-zero instead of silently starting fresh.
- Unknown `--model` exits 1 (`invalid model selection (--model "x" --effort ""): model x is not recognized ...`); headless never falls back silently (the TUI falls back with a warning).
- Standalone slash commands work: `agy -p "/usage"`, `agy -p "/changelog"`, `agy -p "/effort"` (read-only).

## `--output-format json`
> Source: https://antigravity.google/docs/cli/headless

Envelope fields: `conversation_id`, `status`, `response`, `error` (on failure), `duration_seconds`, `num_turns`, `structured_output` and `json_schema` (only with `--json-schema`), `usage{input_tokens, output_tokens, thinking_tokens, cache_read_tokens, total_tokens}`.

`status`: `SUCCESS`, `ERROR`, `CANCELED`, `INTERRUPTED`, `INVALID`, `WAITING`, `RUNNING`.

## `--output-format stream-json`
> Source: https://antigravity.google/docs/cli/headless

- `init`: `cwd`, `tools`, `permission_mode` (`request-review`, or `always-proceed` under `--dangerously-skip-permissions`), plus `model`/`agent`/`json_schema` when set.
- `step_update`: `conversation_id`, `step_index`, `state` (`ACTIVE`/`DONE`), `step_type` (`user_input`, `agent_response`, `tool`, `checkpoint`), `tool_name`, `text_delta`, `duration_seconds`, `usage`, `tool_info{name, parameters, output, error{type, message}}`, `subagent_info.subagents[]{type_name, role, conversation_id, log_uri, workspace_uris}`.
- `result`: final envelope.
- Stream only the text: `jq -j 'select(.event=="step_update") | .step_update.text_delta // empty'`.

## Multi-turn over stdin (`--input-format stream-json`)
> Source: https://antigravity.google/docs/cli/headless

- Requires `--output-format stream-json`. Send one JSON line per turn: `{"event":"user","message":{"content":"..."}}`; `content` may also be `[{"type":"text","text":"..."}]`.
- Each turn emits its own `result`: `response` is per turn, `num_turns`/`usage`/`duration_seconds` are cumulative. Close stdin to end (exit 0).
- A `-p` prompt is dropped in this mode; json/text output formats lose turns.
- Errors: unknown event -> skipped with `warning: ignoring unsupported stream input message event "..."`; `control_request`/`control_response` or a CLI-handled slash command -> exit 2; missing `event`, invalid JSON or non-text block -> exit 1.

## Structured output (`--json-schema`)
> Source: https://antigravity.google/docs/cli/headless
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

- Pass inline JSON or a file path. Always use an object-rooted schema (`{"type":"object", ...}`) and read `.structured_output`.
- DISPUTED: the headless page says primitive type names (`string`, `number`, `integer`, `boolean`) are accepted; changelog 1.2.14 says bare type names, plain text, missing files and any non-object root fail at startup with exit 1, and no later entry through 1.5.30 reverses it.
- Since 1.5.29 external `$ref`/`$schema` (`file://`, relative paths, remote URLs) are blocked; internal `#/$defs/...` references work.
- A soft-denied tool can still yield exit 0 and `status: SUCCESS` with no `structured_output` (community issue #794 is consistent with the documented soft-deny rule). Always check that `structured_output` is present.

## Exit codes
> Source: https://antigravity.google/docs/cli/headless
> Source: https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md

| Code | Meaning |
|---|---|
| 0 | Success, INCLUDING runs where an action was soft-denied |
| 1 | Invalid model/agent/schema/stream input; `agy login --status` when not signed in |
| 2 | Print-mode usage errors: `--print` with `-i` (1.3.4); `--remote-control`/`--remote-agent` with `GEMINI_API_KEY` (1.5.12); `-p "/usage"`, `/quota`, `/credits` with `GEMINI_API_KEY` (1.5.11); control/slash events on stream input |
| 3 | Model/API failure with an `AGY_ERROR: {...}` JSON line on stderr (1.2.6); `--print-timeout` expiry (1.5.0; before that, 1.1.28-1.4.x returned partial output with exit 0) |

- Unknown `--conversation` ID: non-zero (1.5.20). SIGINT: non-zero, `INTERRUPTED`.
- A `PreInvocation` hook `errorMessage` marks the turn errored with a non-zero exit in `-p` mode.
- Interactive-session exit code: docs do not state it.

## Permissions when nobody can answer prompts
> Source: https://antigravity.google/docs/learn/permissions-and-unattended-runs
> Source: https://antigravity.google/docs/cli/headless

- Anything needing approval is soft-denied: the run continues, exits 0, and prints a notice on stderr naming the tool and how to allow it. Always inspect `status`, `structured_output` and stderr; never trust exit 0 alone.
- Pin the mode (`--mode` or `agentMode`) in CI; since 1.5.7 the unset default is `auto` where available.
- Pre-grant exactly what the job needs with `permissions.allow`; keep the sandbox on; set a model and `--print-timeout`.
- Reserve `--dangerously-skip-permissions` for disposable isolated runners (it disables the sandbox).

## CI credentials
> Source: https://antigravity.google/docs/install
> Source: https://antigravity.google/docs/enterprise

- Gemini API key: write `{"modelProvider":"gemini"}` into `~/.gemini/antigravity-cli/settings.json` and export `GEMINI_API_KEY` from a secret. The env var alone does nothing. Whether `--settings` can carry `modelProvider` instead: not confirmed (needs verification).
- ADC: `AGY_ADC_AUTH=true` with credentials from the standard ADC search order, optional `GOOGLE_CLOUD_QUOTA_PROJECT`, `GOOGLE_CLOUD_LOCATION`.
- Interactive OAuth on a CI box: only for a single owner; never share a personal subscriber login across users (Terms of Service).
- Set `AGY_CLI_DISABLE_AUTO_UPDATE=true` on runners. Pinned-version installs: docs do not state a method.
- There is no first-party GitHub Action in the docs. Community actions exist (`rsamborski/run-agy-sdk`, `eagarsatya/pr-auto-review`); evaluate them yourself and never treat them as official.

## Documented CI pattern
> Source: https://antigravity.google/docs/cli/headless

```bash
set -euo pipefail
out=$(agy -p "Review the diff in this branch and list risky changes." \
        --output-format json --print-timeout 10m)
status=$(printf '%s' "$out" | jq -r '.status')
[ "$status" = "SUCCESS" ] || { echo "agy failed: $status" >&2; exit 1; }
printf '%s' "$out" | jq -r '.response' > review.md
```
A hardened version (mode pin, exit-code mapping, schema check, stderr capture) is in `assets/ci-headless.sh`.

## Terms of Service for automation
> Source: https://antigravity.google/docs/faq

- Permitted: headless `agy -p`, calling the unmodified CLI as a tool or subagent from another harness, ACP wrappers.
- Not permitted: extracting OAuth tokens for third-party software, using `agy` as a raw model proxy for another agent loop, pooling or reselling entitlements.

## Sources
- https://antigravity.google/docs/cli/headless
- https://antigravity.google/docs/learn/permissions-and-unattended-runs
- https://antigravity.google/docs/install
- https://antigravity.google/docs/enterprise
- https://antigravity.google/docs/faq
- https://antigravity.google/docs/hooks
- https://raw.githubusercontent.com/google-antigravity/antigravity-cli/main/CHANGELOG.md
- https://api.github.com/repos/google-antigravity/antigravity-cli/issues/794 (community report)
- https://raw.githubusercontent.com/rsamborski/run-agy-sdk/main/README.md (community)

Fetched: 2026-12-14
