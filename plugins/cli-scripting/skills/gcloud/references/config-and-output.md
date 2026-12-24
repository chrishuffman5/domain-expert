# Configurations, Properties, Formats and Filters

Read this when isolating environments, setting defaults, or shaping command output.

## Named configurations
> Source: https://docs.cloud.google.com/sdk/gcloud/reference/topic/configurations

```bash
gcloud config configurations create staging --no-activate
gcloud config set core/project my-staging-project --configuration=staging
gcloud config set compute/region us-central1 --configuration=staging

gcloud config configurations activate staging           # changes every open shell
gcloud projects describe my-staging-project --configuration=staging   # this command only
export CLOUDSDK_ACTIVE_CONFIG_NAME=staging               # this shell only
```

- Prefer `--configuration` or `CLOUDSDK_ACTIVE_CONFIG_NAME` in scripts. `activate` is global state shared by all terminals using the same config directory.
- Names match `^[a-z][-a-z0-9]*$`. The built-in configuration `NONE` has no properties set, which is useful for a clean run.
- Reinitializing a configuration with `gcloud init` removes all of its properties.
- `CLOUDSDK_CONFIG` relocates the whole directory (credentials, configurations, logs). Use it for CI jobs, containers and a read-only HOME.
- Path of the active file: `gcloud info --format='get(config.paths.active_config_path)'`.

## Properties
> Source: https://docs.cloud.google.com/sdk/docs/properties

Precedence: flag, then environment variable, then the value from `gcloud config set`. The variable for `section/property` is `CLOUDSDK_SECTION_PROPERTY`, in upper case. Properties outside `core` need the section prefix.

```bash
gcloud config set compute/zone us-central1-a
gcloud config get compute/zone
gcloud config unset compute/zone
gcloud config list --all               # include unset properties
```

> Source: `gcloud help config set` (SDK 594.0.0)

| Property | Effect |
|---|---|
| `core/project`, `core/account` | Default project and account |
| `core/disable_prompts` | Same as `--quiet` |
| `core/format`, `core/default_format` | Default output format; see precedence below |
| `core/custom_ca_certs_file` | Absolute path to a CA bundle for an intercepting proxy |
| `core/show_structured_logs` | JSON log messages on stderr: `never` (default), `always`, `log`, `terminal` |
| `core/disable_file_logging`, `core/max_log_days` | Local log files; kept 30 days when unset |
| `core/disable_usage_reporting` | Usage reporting switch |
| `billing/quota_project` | Project charged for quota; `--billing-project` wins |
| `auth/impersonate_service_account` | Impersonate on every command |
| `auth/access_token_file`, `auth/login_config_file` | Token file, workforce login config |
| `compute/region`, `compute/zone` | Compute Engine and GKE location defaults |
| `run/region`, `functions/region`, `builds/region` | Per-service region; `compute/region` does not cover these |
| `functions/gen2` | Default generation for Functions commands |
| `artifacts/location`, `artifacts/repository` | Artifact Registry defaults |
| `container/use_application_default_credentials` | kubectl uses ADC instead of the gcloud account |
| `context_aware/use_client_certificate` | Send the device client certificate (mTLS) |
| `api_endpoint_overrides/SERVICE` | Point a service at another endpoint |
| `gcloudignore/enabled` | Set false to disable `.gcloudignore` entirely |

`gcloud config get` prints `(unset)` on stderr, so a captured value is empty when nothing is set. Test it with `[ -n "$value" ]`.

## Flags every command accepts
> Source: https://docs.cloud.google.com/sdk/gcloud/reference

`--account`, `--project`, `--billing-project`, `--configuration`, `--impersonate-service-account`, `--access-token-file`, `--format`, `--flatten`, `--flags-file`, `--quiet`/`-q`, `--verbosity` (`debug`, `info`, `warning` default, `error`, `critical`, `none`), `--log-http`, `--trace-token`, `--no-user-output-enabled`.

`--project` also decides where API enablement, quota and billing are checked, unless `--billing-project` is set. `--filter`, `--limit`, `--sort-by` and `--page-size` belong to list commands only.

## Formats
> Source: https://docs.cloud.google.com/sdk/gcloud/reference/topic/formats

Syntax is `--format='NAME[attributes](projection)'`.

| Format | Use |
|---|---|
| `json`, `yaml` | Whole resources for `jq` or `yq`; `json[no-undefined]` drops nulls |
| `value(...)` | Shell capture; no heading, TAB between fields, `;` inside lists |
| `csv[no-heading](...)` | Row export; `separator=` between fields, `delimiter=` inside lists |
| `get(...)` | `value` without default transforms |
| `table[box,title=X](...)` | Humans only |
| `flattened` | One `key: value` per line; good for discovering keys and for `diff` |
| `none`, `disable` | No output; `disable` also stops paging early |

- Format precedence: `--format`, then `core/format`, then the command's own default, then `core/default_format`, then yaml.
- Because `core/format` beats a command's default, never set it in a shared environment. Pass `--format` in scripts.
- Unknown attributes are silently ignored: `csv[noheading]` still prints the heading. The attribute is `no-heading`.
- `value`, `csv` and `table` need a projection. A misspelled field prints an empty line, not an error.

## Projections
> Source: `gcloud help topic projections` (SDK 594.0.0)

| Need | Projection |
|---|---|
| Last path segment of a URL field | `zone.basename()` |
| Path segment by index | `selfLink.segment(-3)` |
| List to comma-joined text | `networkInterfaces[].networkIP.list()` |
| One list element | `networkInterfaces[0].networkIP` |
| Dates | `createTime.date(tz=LOCAL)` |
| Rename and sort | `table(name:sort=1, zone.basename():label=ZONE)` |
| Resource URI | `uri()` |

```bash
gcloud compute instances list --format='csv[no-heading](name,networkInterfaces[0].networkIP)'
gcloud compute instances list --format='table(name:sort=1,zone.basename():label=ZONE,creationTimestamp.date(tz=LOCAL))'
gcloud compute project-info describe --flatten='quotas[]' \
  --format='csv(quotas.metric,quotas.limit,quotas.usage)'
```

## Filters
> Source: https://docs.cloud.google.com/sdk/gcloud/reference/topic/filters

| Expression | Meaning |
|---|---|
| `key=value`, `key!=value` | Equality; `=` still behaves like `:` on a few APIs |
| `key=(a b)` | Equal to any |
| `key:pattern` | Match; semantics are changing, see below |
| `key:*`, `-key:*` | Defined, undefined |
| `key<v`, `<=`, `>`, `>=` | Numeric when both sides are numbers, else string comparison |
| `key~regex`, `key!~regex` | Python regular expression, unanchored |
| `-term`, `NOT term` | Negation |

- `:` old default: case-insensitive substring; one `*` allowed, which anchors the match. New: matches a whole word; an optional trailing `*` makes it a prefix match. gcloud warns when results differ. Avoid `:` in scripts except for `key:*` and list membership.
- Mixing AND and OR without parentheses is a parse error.
- Filtering can run on the client, the server, or both, depending on the API. A filter does not guarantee a cheaper call; scope with `--project`, `--zones` or a service-specific flag where one exists.
- Dates accept ISO 8601 and relative durations: `createTime>=2026-01-15`, `createTime>-P2W`.

```bash
gcloud compute instances list --filter='tags.items=(web,api)'
gcloud compute instances list --filter='labels.owner:* AND creationTimestamp<-P90D'
gcloud projects list --filter='parent.id=123456789 AND lifecycleState=ACTIVE'
```

## Nested lists with --flatten
> Source: `gcloud help`, `gcloud help topic filters` (SDK 594.0.0)

`--filter` works on root records. To filter inside a nested list, flatten it first: a record with N elements becomes N records.

```bash
# Every role a principal holds directly on a project
gcloud projects get-iam-policy "$PROJECT" --flatten='bindings[].members' \
  --filter='bindings.members="user:dev@example.com"' --format='value(bindings.role)'
```

Order of application: `--flatten`, `--sort-by`, `--filter`, `--limit`. `--sort-by=~createTime` sorts descending; quote it so the shell does not expand `~`.

This shows only bindings on the project itself. For inherited roles use `gcloud projects get-ancestors-iam-policy "$PROJECT"`; to explain one permission use `gcloud policy-troubleshoot iam`.

## Escaping list and dictionary values
> Source: `gcloud help topic escaping`, `gcloud help topic flags-file` (SDK 594.0.0)

Start the value with `^DELIM^` to replace the comma: `--metadata='^:^k1=a,b:k2=c'`. The delimiter may be several characters, for example `^--^`. It must not appear in any value. In cmd.exe and PowerShell replace each `^` with `^^^^`.

For long or quoted values use a flags file, which avoids shell quoting altogether:

```yaml
# flags.yaml, used as: gcloud run deploy api --region=us-central1 --flags-file=flags.yaml
--image: us-central1-docker.pkg.dev/my-project/app/api:1.4.2
--update-env-vars:
  ALLOWED_ORIGINS: https://a.example.com,https://b.example.com
  LOG_LEVEL: info
```

If a flag is repeated on the command line, only the rightmost occurrence takes effect, with no warning.

## Sources

- https://docs.cloud.google.com/sdk/gcloud/reference
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/configurations
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/filters
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/formats
- https://docs.cloud.google.com/sdk/docs/properties
- `gcloud help`, Google Cloud SDK 594.0.0

Fetched: 2026-12-24
