# Authentication and Targeting

Read this when a login fails, a command hits the wrong account or zone, or you are setting up credentials for people, machines or agents.

## Interactive login

> Source: https://developers.cloudflare.com/cf/get-started/

```sh
cf auth login                 # prints a link and one-time code, opens the browser
cf auth login --no-browser    # SSH, containers: approve the link on another device
cf auth login --force         # sign in again
cf auth whoami                # who and which accounts
cf auth scopes                # OAuth scopes granted to this login
cf auth logout
```

- Device authorization is the default. `--no-device` uses a localhost callback instead.
- `--scopes` requests a chosen set of OAuth scopes.
- Log in again after upgrading if a new feature reports missing scopes. Activating subscriptions, for example, needed a fresh login after 1.0.0-rc.5.
- `cf` never reuses a Wrangler login.

## Credential order

> Source: https://developers.cloudflare.com/cf/get-started/#credential-order

1. `CLOUDFLARE_API_TOKEN`, including a value loaded from a `.env` file
2. `--profile <NAME>`
3. `CLOUDFLARE_AUTH_PROFILE`
4. The profile bound to the current directory or its nearest parent
5. The default profile

The Global API Key is not supported.

## Named profiles

> Source: https://developers.cloudflare.com/cf/get-started/#use-named-profiles

Use one profile per customer or environment. Sign each one in with credentials that can reach only that account, so `cf` has nothing to choose between.

```sh
cf auth create work                 # creates the profile and signs in
cf auth activate work ~/src/work    # binds a directory tree
cf zones list --profile work        # one command only
cf auth list
cf auth deactivate ~/src/work
```

- `cf auth create`, `activate`, `deactivate` and `delete` do not run while `CLOUDFLARE_API_TOKEN` is set.
- **That token also overrides `--profile` on every other command.** `cf zones list --profile work` then uses the token, possibly on another account. Unset the variable before relying on a profile.
- `cf auth login` and `cf auth logout` manage only the default profile. To refresh a named one, run `cf auth create <NAME>` again.

## API tokens for automation

> Source: https://developers.cloudflare.com/cf/ci/
> Source: https://developers.cloudflare.com/fundamentals/api/get-started/create-token/

```sh
export CLOUDFLARE_API_TOKEN=<API_TOKEN>
export CLOUDFLARE_ACCOUNT_ID=<ACCOUNT_ID>
```

- One token per job, limited to the permissions, accounts and zones that job needs.
- Set an expiry and, where the runner has fixed addresses, an IP condition.
- Prefer account-owned tokens for services, so that a person leaving does not break them. The command groups are `cf accounts tokens` for account-owned and `cf user tokens` for personal tokens.

```sh
cf accounts tokens permission-groups list     # IDs needed in --policies
cf accounts tokens create --name ci-dns --expires-on 2027-06-30T00:00:00Z \
  --policies "$POLICIES_JSON" --dry-run
cf accounts tokens verify
cf accounts tokens roll <TOKEN_ID>
```

The create command prints the new token once on stdout. Send it straight to a secret store, never to a log. Creating or rolling a token needs the user's explicit approval.

## `.env` files

> Source: https://developers.cloudflare.com/cf/get-started/#load-credentials-from-a-env-file

API commands read `.env`, then `.env.local`, from the **current directory**. With `--mode` they also read `.env.<MODE>` and `.env.<MODE>.local`. Later files win, and real environment variables beat every file.

Only these names are loaded: `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `CLOUDFLARE_ZONE_ID`, `CLOUDFLARE_COMPLIANCE_REGION`, `CLOUDFLARE_ACCESS_CLIENT_ID`, `CLOUDFLARE_ACCESS_CLIENT_SECRET`, `CLOUDFLARE_DEPENDENCIES_INSTRUMENTATION`.

- Deploy commands read these files after the build, and also load the files for the mode recorded in the build.
- `--local` commands do not read them.
- The same `.env` files feed your Worker's local variables in `cf dev`. Keep deploy tokens out of them.
- Confirm `.gitignore` covers `.env*`. Projects from `cf init` do; older ones may not.

## Account selection

> Source: https://developers.cloudflare.com/cf/get-started/#select-an-account

1. `CLOUDFLARE_ACCOUNT_ID`
2. `accountId` in the nearest `cloudflare.config.ts`, searching upward
3. The only account the credentials can reach; with several, `cf` asks on every run

- Keep `accountId` the same for every mode. API commands evaluate the config with the mode undefined, while a Vite build uses `production`, so a mode-dependent value can point them at different accounts.
- Deploy commands use the account recorded in the build and fail if `CLOUDFLARE_ACCOUNT_ID` disagrees.

## Zone selection

> Source: https://developers.cloudflare.com/cf/get-started/#select-a-zone

`--zone` or `-z` takes an ID or a domain name and beats `CLOUDFLARE_ZONE_ID`. A name is looked up in the selected account, so a "zone not found" error often means the wrong account.

## FedRAMP

> Source: https://developers.cloudflare.com/cf/environment-variables/

Set `CLOUDFLARE_COMPLIANCE_REGION=fedramp_high`, or `complianceRegion: "fedramp-high"` in the config. The default is `public`. A deploy fails when the variable and the recorded build disagree.

## Sources

- https://developers.cloudflare.com/cf/get-started/
- https://developers.cloudflare.com/cf/ci/
- https://developers.cloudflare.com/cf/environment-variables/
- https://developers.cloudflare.com/fundamentals/api/get-started/create-token/
- https://github.com/cloudflare/cf/blob/main/packages/cli/README.md
- `cf` 1.4.0 `--help` output

Fetched: 2026-12-24
