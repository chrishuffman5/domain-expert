# Scripting, CI and Agents

Read this when `cf` runs without a person watching: shell scripts, pipelines, scheduled jobs, coding agents.

## Non-interactive behavior

> Source: https://developers.cloudflare.com/cf/ci/#understand-non-interactive-behavior

`cf` treats a run as non-interactive when there is no terminal or it detects CI. Then:

- Prompts take their default answer, and fail when there is none.
- Destructive commands print `Aborted.`, change nothing and exit 1, unless you pass `--force`.
- `cf init` needs a directory argument.
- With access to several accounts and none set, the command fails.
- Detected coding agents are handled the same way for missing flags and delete confirmations, even in a terminal.

Some confirmations in `cf deploy` and `cf workers triggers deploy` appear only when stdout is a terminal, and go ahead without asking otherwise. Do not rely on a prompt to protect production from a script.

## Reading errors

> Source: https://github.com/cloudflare/cf/blob/main/packages/cli/README.md

Outside a terminal, the last non-empty line of stderr is a JSON record. Earlier lines can be plain text.

```sh
if ! out=$(cf zones list --name example.com 2>err.log); then
  grep -v '^[[:space:]]*$' err.log | tail -n 1 | jq -r '.error.message' >&2
  exit 1
fi
```

In PowerShell 7, native stderr does not raise an exception by default, so test `$LASTEXITCODE`:

```powershell
$json = cf zones list --name example.com 2> err.log
if ($LASTEXITCODE -ne 0) {
    $record = Get-Content err.log | Where-Object { $_.Trim() } | Select-Object -Last 1 | ConvertFrom-Json
    throw "cf failed: $($record.error.message)"
}
$zones = $json | ConvertFrom-Json
```

## Pagination

> Source: https://developers.cloudflare.com/cf/agents/#paginate-list-results

List commands return one page. The metadata is one stderr line starting with `result_info:`. Not every endpoint sends `total_pages`; some send only `total_count`, `count` or a `cursor`.

```sh
page=1; per_page=50
while :; do
  cf dns records list --zone "$ZONE_ID" --page "$page" --per-page "$per_page" >page.json 2>meta.err \
    || { cat meta.err >&2; exit 1; }
  jq -c '.[]' page.json
  count=$(jq 'length' page.json)
  info=$(sed -n 's/^result_info: //p' meta.err | tail -n 1)
  total=$(printf '%s' "${info:-null}" | jq -r '
    if . == null then empty
    elif .total_pages then .total_pages
    elif (.total_count != null and (.per_page // 0) > 0)
      then (((.total_count + .per_page - 1) / .per_page) | floor)
    else empty end')
  size=$(printf '%s' "${info:-null}" | jq -r '.per_page? // empty'); size=${size:-$per_page}
  if [ -n "$total" ]; then [ "$page" -ge "$total" ] && break
  elif [ "$count" -lt "$size" ]; then break; fi
  [ "$count" -eq 0 ] && break
  page=$((page + 1))
done
```

- Do not pass `--quiet`; it removes the `result_info:` line.
- When the metadata has a `cursor`, pass it as `--cursor` and stop when it is empty.
- Flag names differ between commands. Check `--help` for `--page`, `--per-page`, `--limit` or `--cursor`.

## Retries and rate limits

> Source: https://github.com/cloudflare/cf/blob/main/packages/cli/CHANGELOG.md

- From 1.2.0, `cf` retries rate-limited **reads** at most twice, within ten seconds in total. It never repeats a change.
- Set `CLOUDFLARE_API_RETRY=0` when your wrapper has its own retry logic.
- After a failed or timed-out create, list first and then decide. Repeating it blindly can create duplicates.

## Idempotent change

`cf` has no apply command for DNS and most other resources. Look first, then create or edit:

```sh
body='{"type":"A","name":"app.example.com","content":"192.0.2.10","proxied":true}'
found=$(cf dns records list --zone "$ZONE_ID" --type A --name app.example.com) || exit 1
id=$(printf '%s' "$found" | jq -r '.[0].id // empty')
if [ -n "$id" ]; then
  cf dns records edit "$id" --zone "$ZONE_ID" --body "$body"
else
  cf dns records create --zone "$ZONE_ID" --body "$body"
fi
```

Check the exit code of the lookup, as above. If it fails and the script carries on, it creates a duplicate record. Several records can also share a name and type; this pattern is only for names with one record.

When several people or systems own the state, use Terraform or Pulumi (devops plugin) instead of growing a script.

## GitHub Actions

> Source: https://developers.cloudflare.com/cf/ci/#deploy-from-github-actions

```yaml
name: Deploy
on:
  pull_request:
  push:
    branches: [main]
jobs:
  deploy:
    runs-on: ubuntu-latest
    env:
      CF_SEND_TELEMETRY: "false"
    steps:
      - uses: actions/checkout@v6
      - uses: actions/setup-node@v6
        with:
          node-version: 24
          cache: npm
      - run: npm ci
      - run: npx cf build
      - run: npx cf deploy --prebuilt --dry-run
      - if: github.event_name == 'push'
        run: npx cf deploy --prebuilt --no-provision
        env:
          CLOUDFLARE_API_TOKEN: ${{ secrets.CLOUDFLARE_API_TOKEN }}
          CLOUDFLARE_ACCOUNT_ID: ${{ secrets.CLOUDFLARE_ACCOUNT_ID }}
```

This is Cloudflare's published workflow with `--no-provision` added, so that a missing resource ID fails the job instead of creating a resource.

- Only the deploy step gets secrets. Build and dry run need none, so pull requests from forks still work.
- Commit `cloudflare.config.ts`. Without it, `cf` configures the project itself in CI, installs packages and edits files without asking.
- `CLOUDFLARE_ACCOUNT_ID` must match the `accountId` recorded in the build.
- Pin third-party actions to a commit in repositories with strict supply-chain rules (see `github-actions` in the devops plugin).
- For branch previews, run `npx cf previews deploy`. The name comes from the branch. On a detached checkout with no CI variables, pass `--preview-name`.

## Telemetry

> Source: https://github.com/cloudflare/cf/blob/main/packages/cli/telemetry.md

`cf` sends usage telemetry by default: command path, flag names, outcome, versions, and the text of `cf cli search` and `cf docs search` queries. Free-form flag values are redacted.

```sh
cf cli telemetry status
cf cli telemetry disable          # saved preference
export CF_SEND_TELEMETRY=false    # or DO_NOT_TRACK=1, for one job
```

## Setting up a coding agent

> Source: https://developers.cloudflare.com/cf/agents/

Cloudflare suggests this line for a user-level `AGENTS.md` or `CLAUDE.md`:

```md
When interacting with Cloudflare, use the `cf` CLI unless the project has a
Wrangler configuration file.
```

- Give the agent its own narrowly scoped token or named profile, not the owner's login.
- Start with read-only permissions. Add write permissions per product as they are needed.
- Agents cannot complete `cf auth login`. A person has to approve it.
- `cf feedback send` transmits text to Cloudflare. Show the exact report and get approval first.

## Sources

- https://developers.cloudflare.com/cf/ci/
- https://developers.cloudflare.com/cf/agents/
- https://developers.cloudflare.com/cf/agent-feedback/
- https://developers.cloudflare.com/cf/environment-variables/
- https://github.com/cloudflare/cf/blob/main/packages/cli/README.md
- https://github.com/cloudflare/cf/blob/main/packages/cli/CHANGELOG.md
- https://github.com/cloudflare/cf/blob/main/packages/cli/telemetry.md

Fetched: 2026-12-24
