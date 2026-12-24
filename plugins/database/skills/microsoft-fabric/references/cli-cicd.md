# Fabric CLI, REST API, Git Integration and Deployment Pipelines

Latest CLI seen: 1.9.0 (2026-11-03).

## Install

> Source: https://github.com/microsoft/fabric-cli/blob/main/README.md

```bash
pip install --upgrade ms-fabric-cli   # Python 3.10 to 3.14
fab --version
```

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/release-notes.md

- Require 1.7.0 or later. It restricts permissions on auth, config, context and log files.
- 1.8.0 added Azure CLI authentication. 1.9.0 added `--json` and `job start --wait`.

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/modes.md

- `fab <command>` runs once; `fab` with no arguments opens the REPL. Invocation alone decides the mode, so scripts should always pass a command.
- Paths have the form `Workspace.Workspace/Item.ItemType`. Quote them when names contain spaces.

## Authentication

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/examples/auth_examples.md

```bash
fab auth login                              # interactive
fab auth login --azure-cli                  # reuse az login
fab auth login --identity                   # system-assigned managed identity
fab auth login --identity -u "$CLIENT_ID"   # user-assigned
fab auth login -u "$CLIENT_ID" --certificate cert.pem --tenant "$TENANT_ID"
fab auth status
fab auth logout
```

- Managed identity is tested by the vendor on Azure VMs only.
- The CLI also accepts secrets and tokens as arguments (`-p`, `--federated-token`). Avoid them in scripts: arguments show in process lists and shell history.

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/env_vars.md

| Method | Variables |
|---|---|
| Federated token | `FAB_TENANT_ID`, `FAB_SPN_CLIENT_ID`, `FAB_SPN_FEDERATED_TOKEN` |
| Certificate | `FAB_TENANT_ID`, `FAB_SPN_CLIENT_ID`, `FAB_SPN_CERT_PATH`, `FAB_SPN_CERT_PASSWORD` |
| Client secret | `FAB_TENANT_ID`, `FAB_SPN_CLIENT_ID`, `FAB_SPN_CLIENT_SECRET` |
| Managed identity | `FAB_MANAGED_IDENTITY=true` |
| Raw tokens | `FAB_TOKEN`, `FAB_TOKEN_ONELAKE`, `FAB_TOKEN_AZURE` |

- Raw tokens are not refreshed, so avoid them for long jobs.
- If the token's identity or tenant does not match the stored session, the CLI logs out and fails. Use a clean home directory per CI job.
- Service principals and managed identities also need the tenant setting that lets them call Fabric APIs.

## Local state and settings

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/file_storage.md

State is in `~/.config/fab/`: `cache.bin` (tokens, encrypted by default), `auth.json`, `config.json` and `context-<session>.json`. Treat the folder as a secret and delete it at the end of a CI job.

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/settings.md

| Setting | Default | Note |
|---|---|---|
| `encryption_fallback_enabled` | `false` | `true` permits plaintext tokens |
| `output_format` | | `text` or `json` |
| `job_cancel_ontimeout` | `true` | A client timeout **cancels the job** |
| `workspace_private_links_enabled` | `false` | Set for `fab api` through workspace private links |
| `cache_enabled` / `debug_enabled` | `true` / `false` | |

Manage them with `fab config ls`, `fab config get` and `fab config set`.

## Commands

> Source: https://github.com/microsoft/fabric-cli/blob/main/README.md

```bash
fab ls "Sales.Workspace" -l
fab export "Sales.Workspace/Load.Notebook" -o ./out
fab import "Sales.Workspace/Load.Notebook" -i ./out/Load.Notebook
fab table schema "Sales.Workspace/Curated.Lakehouse/Tables/orders"
fab table optimize "Sales.Workspace/Curated.Lakehouse/Tables/orders" --vorder --zorder customer_id,order_date
```

- `cp` also uploads to and downloads from OneLake. `rm` and `mv` change live items, so check the target with `exists` first.

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/commands/jobs/index.md

```bash
fab job run "Sales.Workspace/Load.Notebook" -P run_date:string=2026-12-24
fab job start "Sales.Workspace/Load.Notebook" --wait --timeout 1800
fab job run-status "Sales.Workspace/Load.Notebook" --id "$JOB_ID"
```

- `job run` waits for completion. `job start` returns at once unless you pass `--wait`. Pass Spark settings with `-C '{"spark.executor.memory":"4g"}'`.

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/commands/api/index.md

- `fab api <endpoint>` options: `-A fabric|storage|azure|powerbi`, `-X <method>`, `-H`, `-P`, `-i <file or json>`, `-q <jmespath>`, `--show_headers`.
- 401: sign in again or check scope. 403: permissions. 404: check IDs. 400: payload.

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/exit_codes.md

- Exit codes: 0 success, 1 error, 2 usage error or cancelled, 4 authentication required.

## fab deploy

> Source: https://github.com/microsoft/fabric-cli/blob/main/docs/commands/fs/deploy.md

```yaml
core:
  workspace: Sales-Dev
  repository_directory: ./fabric
  item_types_in_scope: [Notebook, DataPipeline]
unpublish:
  skip: true        # remove only after you confirm that scope is complete
```

```bash
fab deploy --config config.yml --target_env dev
```

- Publish and unpublish both run by default. A target item missing from source is **deleted**. Use `unpublish.skip` or `unpublish.exclude_regex`.
- Do not combine `--force` with unpublish on a workspace that holds data items.
- Parameterize with a `parameter` file (`find_replace`), and with `$workspace.$id` and `$items.<Type>.<Name>.$id` for IDs that differ per environment.
- `--bulk_publish` is experimental.
- `fab export` omits logical IDs, so its output is not equivalent to a Git-synced repository.

## REST API

> Source: https://learn.microsoft.com/en-us/rest/api/fabric/articles/throttling

- Base URL: `https://api.fabric.microsoft.com/v1`.
- Limits per identity per 60-second window: Platform 500, Job Scheduler 200, long-running operations 500. Individual endpoints can differ.
- On 429, wait for `Retry-After`. There is no remaining-quota header.

| `errorCode` | Meaning | Action |
|---|---|---|
| `RequestBlocked` | API rate limit | Back off; use bulk APIs and continuation tokens |
| `CapacityLimitExceeded` | Capacity throttled | Stop and fix capacity |

> Source: https://learn.microsoft.com/en-us/rest/api/fabric/articles/long-running-operation

- 202 returns `Location`, `x-ms-operation-id` and `Retry-After`. Poll `GET /v1/operations/{id}`, then read `GET /v1/operations/{id}/result`.

## Git integration

> Source: https://learn.microsoft.com/en-us/fabric/cicd/git-integration/intro-to-git-integration

- Providers: Azure DevOps (cloud), GitHub and GitHub Enterprise Cloud.
- Unsupported items are ignored, not deleted. A repository is therefore not a full workspace backup.

> Source: https://learn.microsoft.com/en-us/fabric/cicd/git-integration/git-integration-process

- Only a workspace Admin can connect Git. The connection is per user.
- Update from Git always applies the whole branch and overwrites workspace content.
- A cross-region Azure repository needs the tenant's cross-geo export setting.
- From 2027-02-28, users without read-write on workspace items cannot use Git integration.
- Renaming a folder by letter case only is unsupported.

> Source: https://learn.microsoft.com/en-us/fabric/cicd/cicd-security

- With workspace inbound restrictions, Git operations work only from the approved network.

## Deployment pipelines

> Source: https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/intro-to-deployment-pipelines

- 2 to 10 stages, 3 by default. The number and names are fixed at creation.
- Paired items are overwritten. Unpaired items with the same name create duplicates, so check pairing before the first deployment.

> Source: https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/understand-the-deployment-process

- Only metadata is deployed. Refresh semantic models afterwards.
- Autobinding matches by stage position, and a missing dependency fails the deployment.
- Use deployment rules for data sources and parameters that differ by stage.

## Sources

- https://github.com/microsoft/fabric-cli/blob/main/README.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/release-notes.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/modes.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/examples/auth_examples.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/env_vars.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/file_storage.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/settings.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/commands/jobs/index.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/commands/api/index.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/essentials/exit_codes.md
- https://github.com/microsoft/fabric-cli/blob/main/docs/commands/fs/deploy.md
- https://learn.microsoft.com/en-us/rest/api/fabric/articles/throttling
- https://learn.microsoft.com/en-us/rest/api/fabric/articles/long-running-operation
- https://learn.microsoft.com/en-us/fabric/cicd/git-integration/intro-to-git-integration
- https://learn.microsoft.com/en-us/fabric/cicd/git-integration/git-integration-process
- https://learn.microsoft.com/en-us/fabric/cicd/cicd-security
- https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/intro-to-deployment-pipelines
- https://learn.microsoft.com/en-us/fabric/cicd/deployment-pipelines/understand-the-deployment-process

Fetched: 2026-12-24
