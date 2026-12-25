---
name: update-plugin
description: "Refreshes the domain-expert marketplace catalog and updates installed Domain Expert plugins (domain-expert-core plus any per-domain plugin such as database, security, devops, os) to their latest versions. Also handles migrating off the old pre-marketplace monolithic \"domain-expert\" install and finding domain plugins the user doesn't have installed yet. Use when: \"update the plugin\", \"update domain-expert\", \"upgrade domain-expert-core\", \"is there a new version\", \"keep plugins up to date\", \"refresh the marketplace\", \"new plugin version\", \"plugin out of date\", \"what domain plugins do I have installed\", \"why did my domain-expert plugin disappear\". Do NOT use for a first-time marketplace setup with no prior install (`claude plugin marketplace add chrishuffman5/domain-expert`) — only for refreshing or updating what's already installed."
license: MIT
---

# Update the Domain Expert Marketplace and Plugins

`domain-expert` is a **marketplace**, not a single plugin. It ships one plugin per IT domain (`database`, `os`, `networking`, `security`, `ai`, and so on) plus `domain-expert-core`, which holds the cross-domain task agents (architecture-consultant, troubleshooting-agent, migration-expert, iac-consultant, data-expert, security-expert), this skill, and the `ultimate-tech-stack`, `skill-builder` and `plugin-builder` skills. A user typically has several of these plugins installed, not just one. Read the current list from the catalog (see "See what's installed"); never quote a plugin count from memory.

> An update changes the files on disk. A running session keeps the old version until the user runs `/reload-plugins` or starts a new session.

## How to Approach

1. **Detect install state**: a marketplace install, the legacy monolithic plugin, a manual git clone, or another host CLI.
2. **Refresh the marketplace catalog** so it knows about the newest versions.
3. **Update the plugin(s) the user asked about**, or list what is installed and update each if they mean "everything".
4. **Verify** the new version(s) and tell the user to run `/reload-plugins` or restart.

## Detect the Install Method

Start with `claude plugin list --json`. If the CLI is not available, read the install record:

```powershell
# PowerShell 7 (Windows, macOS, Linux)
Get-Content (Join-Path $HOME '.claude/plugins/installed_plugins.json')
```
```bash
cat ~/.claude/plugins/installed_plugins.json
```

The plugins folder moves if `CLAUDE_CONFIG_DIR` or `CLAUDE_CODE_PLUGIN_CACHE_DIR` is set.

| What you find | Install method | Use section |
|---|---|---|
| Entries like `"database@domain-expert"` with an `installPath` under `plugins/cache/domain-expert/<plugin>/<version>/` | **Marketplace install (current)** | A |
| `"domain-expert@domain-expert"` | **Legacy monolithic install (before the split)** | A2 |
| A `git clone` of the repository and no `@domain-expert` entry | **Manual git clone** | B |
| Installed through Copilot CLI, Codex CLI or Gemini CLI | **Other host** | C |

Read the exact plugin id (`<plugin>@domain-expert`) and `scope` (`user`, `project`, `local`, `managed`) from the output. Do not guess them.

## A: Marketplace Plugins (Claude Code)

Refreshing and updating are separate steps. `claude plugin marketplace update` refreshes the catalog and leaves installed plugins at their current versions; `claude plugin update` moves one plugin.

### Refresh
```bash
claude plugin marketplace update domain-expert
```

### See what's installed
```bash
claude plugin list                       # installed plugins, version, scope, status
claude plugin list --json --available    # also lists the plugins not installed yet
```
Look for ids that end in `@domain-expert`.

### Update
```bash
# One plugin
claude plugin update domain-expert-core@domain-expert

# Repeat for each installed plugin
claude plugin update database@domain-expert
claude plugin update security@domain-expert
```

- Omit `--scope` on Claude Code v2.1.281 or later: the command finds the most specific scope the plugin is installed at. Earlier versions assume `user`, so pass `--scope project` or `--scope local` there when the plugin is not at user scope.
- No single shell command updates every plugin. For "update everything", loop over the `@domain-expert` ids from `claude plugin list --json`:

```powershell
(claude plugin list --json | ConvertFrom-Json) |
    Where-Object id -like '*@domain-expert' |
    ForEach-Object { claude plugin update $_.id --scope $_.scope }
```

- In an interactive session, `/plugin` > **Marketplaces** > `domain-expert` > **Update marketplace** refreshes the catalog and updates every plugin installed from it. There is no `/plugin update` command; use **Update now** on the **Installed** tab for one plugin.

### Keep plugins updated automatically

Auto-update is off by default for third-party marketplaces, this one included. To turn it on, open `/plugin` > **Marketplaces** > `domain-expert` and enable auto-update. Claude Code then refreshes the marketplace and updates its plugins in the background of interactive sessions.

### Verify
```bash
claude plugin list
```
The new version has its own `plugins/cache/domain-expert/<plugin>/<version>/` folder. Then run `/reload-plugins` in the open session, or start a new one.

## A2: Migrating Off the Legacy Monolithic Plugin

Before the marketplace split, everything shipped as one plugin named `domain-expert`. The marketplace now declares the rename `domain-expert` → `domain-expert-core`.

1. `claude plugin marketplace update domain-expert`
2. `claude plugin list`, then run it once more. The first run applies the rename and can still show the old id as `disabled`; the second shows `domain-expert-core@domain-expert` as `enabled`.

Do not run `claude plugin update domain-expert@domain-expert`. The old id is no longer in the catalog, so the command fails with `Plugin "domain-expert" not found`.

**This is not a like-for-like swap.** `domain-expert-core` carries only the cross-domain agents and the skills listed at the top. Each domain's skills and its `<domain>-specialist` agent are now a separate plugin the user must install:

```bash
claude plugin install database@domain-expert
claude plugin install security@domain-expert
```
In a session, use `/plugin install <domain>@domain-expert`, or browse the marketplace in `/plugin`.

If the old id is still there after step 2, swap it by hand:
```bash
claude plugin uninstall domain-expert@domain-expert --scope user
claude plugin install domain-expert-core@domain-expert --scope user
```

## B: Manual Git Clone

Claude Code does not discover a repository that was cloned into a `.claude/plugins/` folder. Update the clone, then register it as a local marketplace so its plugins load:

```bash
git -C <clone-path> pull --ff-only origin main
claude plugin marketplace add <clone-path>
claude plugin install database@domain-expert
```

Plugins from a local-path marketplace load in place: after each `git pull`, run `/reload-plugins`, with no `claude plugin update` needed. For one session without installing, use `claude --plugin-dir <clone-path>/plugins/database`. Point it at one plugin folder, not at the repository root.

Unless the user edits the plugins, recommend the GitHub marketplace instead (`claude plugin marketplace add chrishuffman5/domain-expert`).

## C: Other Hosts

Copilot CLI and Codex CLI read this marketplace's catalog and install its plugins one by one, as Claude Code does. Checked with Copilot CLI 1.0.129, Codex CLI 0.180.0 and Gemini CLI 0.74.1.

| Host | First-time setup | Update |
|---|---|---|
| **GitHub Copilot CLI** | `copilot plugin marketplace add chrishuffman5/domain-expert`, then `copilot plugin install <plugin>@domain-expert` | `copilot plugin marketplace update domain-expert`, then `copilot plugin update <plugin>@domain-expert` (or `--all`) |
| **OpenAI Codex CLI** | `codex plugin marketplace add chrishuffman5/domain-expert`, then `codex plugin add <plugin>@domain-expert` | `codex plugin marketplace upgrade domain-expert`, then `codex plugin add <plugin>@domain-expert` again |
| **Gemini CLI** | One skill at a time: `gemini skills install https://github.com/chrishuffman5/domain-expert.git --path plugins/<plugin>/skills/<skill>` | Run the same install command again |

- Copilot CLI marks direct installs (`copilot plugin install chrishuffman5/domain-expert`) as deprecated. Move those users to the marketplace form.
- An old clone under `~/.codex/skills/domain-expert` is the pre-marketplace layout. Replace it with the marketplace form.
- `gemini extensions` does not work here: the repository has no `gemini-extension.json`.

## Verifying the Live Version

- **Installed:** `claude plugin list`, or `version` in `<installPath>/.claude-plugin/plugin.json`.
- **Latest published:** `version` in that plugin's manifest on `main`. Do not use the repository's GitHub releases or tags: they stop at v0.11.1, from before the split, and say nothing about the per-plugin versions.

```powershell
$plugin = 'database'
(Invoke-RestMethod "https://raw.githubusercontent.com/chrishuffman5/domain-expert/main/plugins/$plugin/.claude-plugin/plugin.json").version
```

If the two match for every plugin the user cares about, they are up to date.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `<plugin> is already at the latest version` but a newer one should exist | The catalog is stale. Run `claude plugin marketplace update domain-expert`, then retry. If it still says so, compare with the version on `main`: updates ship only when a plugin's `version` changes. |
| New skills or agents don't show up after updating | The session still runs the old version. Run `/reload-plugins` or start a new session. |
| The old version folder stays in `plugins/cache/` | Expected. Claude Code marks it as orphaned and removes it after at least 14 days, once no session uses it. |
| `Plugin "<name>" is not installed at scope user` | Claude Code before v2.1.281 assumed user scope. Pass the scope from `claude plugin list`, or update Claude Code. |
| `marketplace update` fails to reach GitHub | Network or proxy problem. If the marketplace was registered from a local path, re-add it with `claude plugin marketplace add chrishuffman5/domain-expert`. |
| `Plugin "domain-expert" not found` | The command used the pre-split id. Follow A2. |
| `Plugin "<name>" not cached at <path>` after the rename | Run `/reload-plugins`. |
| A domain agent or skill is missing | The user has `domain-expert-core` but not that domain's plugin. Run `claude plugin install <domain>@domain-expert`. |

## Sources

- https://code.claude.com/docs/en/plugins/install
- https://code.claude.com/docs/en/plugins/loading
- https://code.claude.com/docs/en/plugins/cli-reference
- https://code.claude.com/docs/en/plugins/host-marketplace
- Copilot, Codex and Gemini commands: run against this repository with the versions named in section C.

Fetched: 2026-12-25

## Official Vendor Sources
Cite and fetch only these domains for Claude Code plugins and skills; anything else needs owner vetting.
- Vendor: Anthropic
- Domains: `code.claude.com`, `docs.claude.com`, `platform.claude.com`, `github.com/anthropics`, plus `github.com/chrishuffman5` (this marketplace's own repo; owner-approved)
- Key pages: https://code.claude.com/docs/en/plugins/install, https://code.claude.com/docs/en/plugins/loading
