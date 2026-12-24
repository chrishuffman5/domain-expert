# Claude Code Plugins and Marketplaces: Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running Claude Code version.

## Storage encryption

- **Plugin cache:** installs are copied into `~/.claude/plugins/cache` (one directory per version, orphans auto-removed after 14 days); marketplace state lives in `~/.claude/plugins/known_marketplaces.json`. No encryption of the cache or marketplace checkouts is stated: treat them as plaintext files protected only by OS file permissions and disk encryption.
- **Plugin secrets (`userConfig`):** values marked `"sensitive": true` go to the macOS Keychain, or to `~/.claude/.credentials.json` where no keychain exists (shared with OAuth tokens, about 2 KB total). Non-sensitive values go in plaintext to `pluginConfigs[<plugin-id>].options` in user `settings.json`.
- **MCP server env and hooks:** `${user_config.KEY}` substitutes into MCP/LSP configs and hook commands, and every value is exported to hook processes as `CLAUDE_PLUGIN_OPTION_<KEY>`. Never hardcode tokens in a plugin's `.mcp.json` or `hooks.json`: those files are copied verbatim into the cache.
- **Removal:** removing a marketplace uninstalls its plugins and deletes their data, options and secrets.
- **No marketplace credential field:** `marketplace.json` has no field for a git token; access follows the user's git setup. `archive` downloads can carry `headers`/`headersHelper`; a helper set in a `marketplace.json` entry or project settings runs with credential-looking environment variables removed.

## Transport encryption

- **Git sources (`github`, `url`, `git-subdir`, `git` marketplaces):** Claude Code runs the user's `git` non-interactively, so the git client's TLS or SSH stack sets the encryption. GitHub `owner/repo` probes `ssh -T git@github.com` and clones over SSH when that works, otherwise HTTPS; `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` forces HTTPS. `git@host:` URLs use SSH and `https://` URLs use HTTPS. SSH needs the host already in `known_hosts`; prompts are suppressed.
- **Plain `http://` and `file://`** git URLs are accepted for `url` sources. Never use `http://` for a marketplace or plugin source.
- **`archive` sources:** HTTPS only; loopback, link-local and cloud-metadata hosts are refused; at most 5 redirects, all `https://`; headers are dropped on a cross-origin redirect.
- **`url` marketplace sources (`marketplace.json` by URL):** `http://` or `https://` accepted; a cross-origin redirect must be `https://`; a `headersHelper` runs only for `https://` URLs.
- **`npm` sources:** fetched with the user's npm client; `http` registries and `http` tarball links are refused unless they are the user's own default registry; install scripts never run.
- **Claude API traffic** from Claude Code is TLS 1.2+ (see the `claude-api` skill).

## Integrity and signing

- **No plugin or marketplace signing** is documented in the marketplace reference or hosting guide as of 2026-12-05. Integrity comes from the source host plus pins:
  - `sha` (full 40-character commit SHA) on `github`/`url`/`git-subdir` plugin sources; `ref` set to a full SHA pins a `github`/`git` marketplace (v2.1.324+).
  - `sha256` on `archive` sources: Claude Code refuses a download that doesn't match. `claude plugin validate` warns when an archive using `headersHelper` has no `sha256`.
  - `command` sources in copy mode version by a hash of the copied files; link mode hashes nothing.
- A commit SHA pins content but is not a signature: it proves which commit, not who published it.

## Post-quantum status

- Plugins add no crypto. PQ protection of installs depends on the git transport: GitHub SSH has offered hybrid `sntrup761x25519-sha512` since 2025-09-17; OpenSSH 10 clients default to `mlkem768x25519-sha256`. Over HTTPS the git client's TLS library decides (OpenSSL 3.5+ offers `X25519MLKEM768` by default).
- With no signing mechanism, there is nothing to migrate to ML-DSA; SHA/`sha256` pins are hash-based and not exposed to Shor-type attacks.

## Actions

1. Pin every third-party plugin entry with `sha`, every `archive` entry with `sha256`, and enterprise marketplaces with a full-SHA `ref`.
2. Restrict sources with managed `strictKnownMarketplaces` (`hostPattern` or `owner/*`) so only reviewed hosts reach the fetch step.
3. Mark every token in `userConfig` as `sensitive` and reference it via `${user_config.KEY}`; never commit secrets into plugin `.mcp.json`, hooks or `bin/`.
4. Prefer SSH remotes on GitHub, or git clients built on OpenSSL 3.5+, for hybrid key exchange; verify with `ssh -vT git@github.com` (look for the `kex:` line).
5. Block `http://` marketplace and plugin URLs in review; set `disableCommandPluginSources` where command sources aren't needed.

## Verification gaps

- No statement on at-rest encryption of `~/.claude/plugins` or `.credentials.json` beyond file location; no TLS library or minimum TLS version stated for Claude Code's own `archive`/`url` downloads.
- Whether the Keychain fallback file is permission-restricted is not stated on the pages read.

## Sources

- https://code.claude.com/docs/en/plugins/marketplace-reference.md (fetched 2026-12-05)
- https://code.claude.com/docs/en/plugins/host-marketplace.md (fetched 2026-12-05)
- https://code.claude.com/docs/en/plugin-marketplaces (fetched 2026-12-05; now the "Create a marketplace" page)
- https://code.claude.com/docs/en/plugins-reference (`userConfig` storage, cache; fetched 2026-08-05, see `plugin-manifest.md`)
- https://code.claude.com/docs/en/data-usage (TLS 1.2+; cited by the `claude-api` skill, not re-fetched)
- https://blog.github.com/engineering/platform-security/post-quantum-security-for-ssh-access-on-github/ (GitHub's own SSH; verified 2026-12-05 by the batch orchestrator, not re-fetched)
