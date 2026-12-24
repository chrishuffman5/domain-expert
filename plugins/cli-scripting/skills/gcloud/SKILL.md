---
name: gcloud
description: "Google Cloud CLI (gcloud) command syntax and scripting: CLI login vs Application Default Credentials, service account impersonation, Workload Identity Federation, configurations, --format/--filter/--flatten, CI automation, core service commands, gsutil to gcloud storage migration. WHEN: \"gcloud\", \"gcloud auth\", \"application-default login\", \"gcloud config\", \"--impersonate-service-account\", \"gcloud run deploy\", \"gcloud compute ssh\", \"gke-gcloud-auth-plugin\", \"CLOUDSDK_\", \"gcloud components\". Do NOT use for choosing or architecting GCP services (cloud-platforms gcp), IAM design (security gcp-iam), VPC design (networking gcp-vpc), GKE operations (containers gke), VM sizing/images (virtualization cloud-vms), bucket design (storage gcs), BigQuery SQL or bq (database bigquery), Pub/Sub design (messaging gcp-pubsub), or the aws-cli, azure-cli and kubectl siblings."
license: MIT
---

# Google Cloud CLI (gcloud)

This skill owns CLI mechanics: which identity a command runs as, output that scripts can trust, waiting on operations, and per-service syntax. Commands were checked against `gcloud help` in SDK 594.0.0; the newest release seen is 596.0.1 (2026-12-17).

## Routing

| Request | Load |
|---|---|
| Login flows, ADC, impersonation, Workload Identity Federation, GitHub Actions, key files, credential precedence | `references/auth.md` |
| Named configurations, properties, `CLOUDSDK_*`, formats, projections, filters, `--flatten` | `references/config-and-output.md` |
| Per-service syntax: projects, services, IAM, compute, Run, Functions, GKE, SQL, secrets, storage, logging, builds, Artifact Registry, KMS | `references/commands.md` |
| Install, components, Docker images, proxy and custom CA, CI jobs, troubleshooting, gsutil migration | `references/operations.md` |
| "It broke after an update", removed commands and flags in 2026 | `references/versions/2026.md` |
| Credential storage, TLS, CMEK flags, post-quantum status | `references/encryption.md` |
| "Which account/project am I really using?" | run `scripts/gcloud_context_audit.py` |

Confirm any flag not shown here with `gcloud help GROUP COMMAND`. Help is generated from the installed executable, so it always matches the installed version.

## Check identity and project before any mutation

```bash
gcloud auth list                              # every stored account; the active one is marked
gcloud config list                            # account, project, and any impersonation property
gcloud config configurations list             # which named configuration is active
env | grep -E '^(CLOUDSDK_|GOOGLE_)' | cut -d= -f1   # overrides, names only
```

Always pass `--project` explicitly in scripts. An inherited `core/project` or a colleague's active configuration silently points a delete at the wrong project.

Credential selection inside gcloud, first match wins:

1. Access token sources: `--access-token-file`, `auth/access_token_file`, `CLOUDSDK_AUTH_ACCESS_TOKEN`
2. Credential file override: `CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE`
3. Active account: `--account`, else `core/account`

Impersonation is applied afterwards on top of whichever won: flag, then env var, then property. So a leftover `auth/impersonate_service_account` changes the caller of every command even when `gcloud auth list` looks right.

Property precedence is flag, then `CLOUDSDK_SECTION_PROPERTY`, then `gcloud config set`.

## Two credential stores: the most common auth mistake

| | gcloud CLI credentials | Application Default Credentials (ADC) |
|---|---|---|
| Written by | `gcloud auth login` | `gcloud auth application-default login` |
| Used by | `gcloud`, `gcloud storage`, `bq` | client libraries, Terraform-style tools |
| Selected by | the order above | `GOOGLE_APPLICATION_CREDENTIALS`, then the ADC file, then the attached service account |
| Token check | `gcloud auth print-access-token` | `gcloud auth application-default print-access-token` |
| Sign out | `gcloud auth revoke` | `gcloud auth application-default revoke` |

- "gcloud works but my code gets 401/403" means ADC is missing or belongs to another identity. Never fix it by exporting a key file; run `gcloud auth application-default login`.
- `gcloud auth login --update-adc` writes both in one flow and overwrites the existing ADC file.
- `GOOGLE_APPLICATION_CREDENTIALS` does not change what the gcloud CLI uses, and it outranks the ADC login file for libraries. Unset it when testing ADC login.
- User ADC needs a quota project. Set it with `gcloud auth application-default set-quota-project PROJECT_ID`; the caller needs `serviceusage.services.use` there.

## Pick the least dangerous auth method

| Situation | Use |
|---|---|
| Human at a workstation | `gcloud auth login` |
| Human over SSH, no browser there | `gcloud auth login --no-launch-browser` (open the URL elsewhere, paste the code) or `--no-browser` (run the printed command on a trusted machine with a browser and gcloud 372.0.0 or later) |
| Workforce SSO | `gcloud auth login --login-config=PATH` |
| Code running on Google Cloud | attached user-managed service account, no login |
| CI or another cloud | Workload Identity Federation: `gcloud auth login --cred-file=CONFIG.json` |
| Acting as a service account | `--impersonate-service-account=SA_EMAIL` |
| Temporary elevation for people | Privileged Access Manager: `gcloud pam grants create` |
| None of the above is possible | service account key file, last resort |

Never default to `gcloud iam service-accounts keys create`. Keys do not expire by default, and organizations created on or after 2024-05-03 block key creation and upload by default.

```bash
# One command as a service account, no key
gcloud storage buckets list --project="$PROJECT" --impersonate-service-account="$SA_EMAIL"

# Local code as that service account
gcloud auth application-default login --impersonate-service-account="$SA_EMAIL"
```

Impersonation needs `roles/iam.serviceAccountTokenCreator` on the target service account and `iamcredentials.googleapis.com` enabled. Project Owner alone does not grant it.

```bash
gcloud services enable iamcredentials.googleapis.com --project="$PROJECT"
gcloud iam service-accounts add-iam-policy-binding "$SA_EMAIL" --project="$PROJECT" \
  --member="user:dev@example.com" --role="roles/iam.serviceAccountTokenCreator"
```

Never run `gcloud auth login` as a person on a shared or persistent automation host: anyone with file system access to the config directory can use those credentials.

## Output for scripts

Always set `--format`. Default output is a human layout and may change; `json`, `yaml` and `csv` are guaranteed parseable on success.

```bash
PROJECT_NUMBER=$(gcloud projects describe "$PROJECT" --format='value(projectNumber)')
URL=$(gcloud run services describe api --region=us-central1 --project="$PROJECT" --format='value(status.url)')

# Several fields per row. value() separates with TAB by default, and bash `read` merges
# adjacent tabs, so an empty field shifts the columns. Use a non-whitespace separator.
gcloud compute instances list --project="$PROJECT" \
  --format='value[separator="|"](name,zone.basename(),status)' |
while IFS='|' read -r name zone status; do
  printf '%s in %s is %s\n' "$name" "$zone" "$status"
done

# Who holds a role: IAM bindings are a nested list, so flatten first
gcloud projects get-iam-policy "$PROJECT" --flatten='bindings[].members' \
  --filter='bindings.role:roles/editor' --format='value(bindings.members)'
```

- Discover field names with `--format=yaml --limit=1`, then build the projection. Header labels in the default table are not field names.
- Processing order is `--flatten`, `--sort-by`, `--filter`, `--limit`.
- `--page-size` is a transport setting that may apply before or after `--filter` depending on the service. Never use it to cap results; use `--limit`.
- `value()` joins inner lists with `;`. Use `--flatten` when each element should be its own row.
- Unknown format attribute names are silently ignored, so a typo such as `csv[noheading]` still prints the heading.
- An empty `value()` result still exits 0. Test for emptiness explicitly.

## Filter traps

```bash
gcloud compute instances list --filter='zone ~ us AND -machineType:f1-micro'
gcloud compute instances list --filter='labels.env=prod AND (status=RUNNING OR status=STAGING)'
gcloud projects list --filter='createTime>-P2W'
gcloud projects list --filter='lifecycleState:DELETE_REQUESTED'
```

- `AND`, `OR`, `NOT` must be uppercase, and mixing AND with OR requires parentheses.
- Juxtaposition is an implicit AND with lower precedence than OR: `a b OR c` means `a AND (b OR c)`. Write AND and parentheses explicitly; `a AND b OR c` is a parse error.
- `:` is changing meaning. The old behavior is a case-insensitive substring match; the new one matches whole words with an optional trailing `*`. gcloud warns when the two differ. Use `=` for equality and `~` for a Python regex.
- `=` still acts like `:` on a few APIs. For strict equality there use `key<=v AND key>=v`.
- Shell-quote the whole expression with one quote style and inner literals with the other. Quote values that look numeric, such as `"30e5504145"`.
- `gcloud logging read` takes the Logging query language as a positional argument. That is not `--filter` syntax.

## Scripting rules

```bash
#!/usr/bin/env bash
set -euo pipefail
export CLOUDSDK_CORE_DISABLE_PROMPTS=1          # same as --quiet on every command
export CLOUDSDK_CORE_PROJECT="${PROJECT:?set PROJECT}"
CLOUDSDK_CONFIG="$(mktemp -d)"; export CLOUDSDK_CONFIG   # job-private credentials and config
trap 'rm -rf "$CLOUDSDK_CONFIG"' EXIT

gcloud auth login --cred-file="${WIF_CONFIG:?path to WIF credential config}"
gcloud run deploy api --image="$IMAGE" --region=us-central1 --no-allow-unauthenticated
```

- Trust only the exit status. Zero is success, anything else is an error; Google documents no meaning for specific nonzero values. Never match on stderr text, because it changes between releases.
- `--quiet` takes the default answer to every prompt, so deletes proceed without asking, and it raises an error when input is required and there is no default. Make sure the target is right before adding it.
- For `--async`, exit 0 means only that the operation started, and stdout holds the operation resource. Capture its name and wait.
- Google states that parallel execution of multiple gcloud commands is not supported. Run commands sequentially, or let one command do the fan-out: `gcloud storage cp` is already parallel.
- Values containing commas break list and dict flags. Switch the delimiter with `^DELIM^`, or move flags to `--flags-file=flags.yaml`.
- Never put secrets in arguments. Use `--data-file=-`, `--prompt-for-password`, or a file.

```bash
gcloud compute instances create vm1 --zone=us-central1-a --no-address \
  --metadata='^:^roles=web,api:env=prod'        # ':' separates pairs, so commas survive
printf '%s' "$DB_PASSWORD" | gcloud secrets versions add db-password --data-file=-
```

In cmd.exe and PowerShell, `^` is special: write `^^^^` for each `^`, or use `--flags-file`.

### Waiting on operations

| Service | Wait with |
|---|---|
| Any command with no `--async` | It already blocks until completion |
| GKE | `gcloud container operations wait OP --location=LOC` |
| Cloud SQL | `gcloud sql operations wait OP --timeout=unlimited` (default 300 s) |
| Cloud Run jobs | `gcloud run jobs execute JOB --region=R --wait` |
| Compute Engine | no `wait` command: poll `gcloud compute operations describe OP --zone=Z --format='value(status)'` |

`gcloud run jobs execute` and `run jobs deploy --execute-now` exit 0 as soon as the execution **starts**. Without `--wait`, a failing job looks green in CI.

## Core commands agents get wrong

```bash
# IAM: additive, never set-iam-policy from a stale file
gcloud projects add-iam-policy-binding "$PROJECT" --member="serviceAccount:$SA_EMAIL" \
  --role=roles/run.invoker --condition=None

# Cloud Run: canary, then promote
gcloud run deploy api --image="$IMAGE" --region="$REGION" --no-traffic --tag=canary
gcloud run services update-traffic api --region="$REGION" --to-tags=canary=10
gcloud run services update-traffic api --region="$REGION" --to-latest

# GKE credentials: writes kubeconfig AND switches the current context
gcloud container clusters get-credentials prod --location=us-central1 --project="$PROJECT"

# SSH without a public IP
gcloud compute ssh vm1 --zone=us-central1-a --tunnel-through-iap --command='uptime'

# Secret bytes intact
gcloud secrets versions access latest --secret=tls-key --out-file=./tls.key

# Bucket with the safe settings, neither of which is on unless you ask
gcloud storage buckets create gs://my-bucket --location=us-central1 \
  --uniform-bucket-level-access --public-access-prevention

# Signed URL without a key file: 12 hours at most
gcloud storage sign-url gs://my-bucket/report.pdf --duration=1h \
  --impersonate-service-account="$SA_EMAIL"
```

Defaults worth stating explicitly:

| Command | Default | Consequence |
|---|---|---|
| `run deploy --ingress` | `all` | The service URL is reachable from the internet |
| `run deploy --set-env-vars`, `--set-secrets` | replaces everything | Use `--update-env-vars`, `--update-secrets` to merge |
| `storage buckets create --location` | `us` multi-region | The location cannot be changed after creation |
| `compute firewall-rules create` | source `0.0.0.0/0`, network `default` | Always pass `--source-ranges` and `--network` |
| `compute instances create` | default service account, external IP | Pass `--service-account` and `--no-address` |
| `compute ssl-policies create` | TLS 1.0, `COMPATIBLE` | Pass `--min-tls-version=1.2 --profile=MODERN` |
| `sql instances create` | MySQL 8.0 | Pass `--database-version` |
| `logging read` | last 1 day, unlimited rows | Set `--freshness` and `--limit` |
| `functions deploy` generation | flag, then `functions/gen2`, then the existing function | Pass `--gen2` or `--no-gen2` |
| `builds submit` region | `builds/region`, else `global` | Pass `--region` |

## gsutil is on its way out

Always write `gcloud storage`, never `gsutil`. After March 2027 gsutil is no longer shipped in the gcloud package, and it already lacks soft delete and managed folders.

- Drop `-m`: `gcloud storage` is parallel by default.
- Rewrite anything that parses gsutil output, because the format differs.
- `gsutil rsync -d` corresponds to `gcloud storage rsync --delete-unmatched-destination-objects`. Always run it with `--dry-run` first.
- The mapping table and gzip behavior change are in `references/operations.md`.

## Pitfalls

1. **Code gets 403 while gcloud succeeds** -> ADC is a separate store -> run `gcloud auth application-default login` and check `GOOGLE_APPLICATION_CREDENTIALS`.
2. **Commands run as an unexpected service account** -> an impersonation property or `CLOUDSDK_AUTH_*` variable is set -> `gcloud config unset auth/impersonate_service_account`, unset the variable.
3. **Raw curl says the API "has not been used in project ..." for a project you do not know** -> no quota project on the token -> send `X-Goog-User-Project: PROJECT_ID`.
4. **Impersonation fails with `iam.serviceAccounts.getAccessToken` denied** -> Owner does not include it -> grant Token Creator on the service account to the caller.
5. **`gcloud components install` says the component manager is disabled** -> a distro package manages the install -> install the matching package, for example `google-cloud-cli-gke-gcloud-auth-plugin`.
6. **kubectl auth fails after `get-credentials`** -> plugin missing -> install `gke-gcloud-auth-plugin`, verify with `gke-gcloud-auth-plugin --version`.
7. **kubectl suddenly targets another cluster** -> `get-credentials` switched the context -> set a job-specific `KUBECONFIG` before calling it.
8. **"One of [--zone, --region] must be supplied"** -> no default location -> pass `--location`.
9. **Binary secret is corrupt** -> `versions access` prints UTF-8 to stdout -> use `--out-file`.
10. **New Run revision gets no traffic** -> an earlier `--no-traffic` pinned traffic -> `gcloud run services update-traffic SERVICE --to-latest`.
11. **Conditional IAM binding rejected** -> basic roles (owner, editor, viewer) cannot carry conditions -> use a predefined or custom role.
12. **Deploy uploads credentials or huge directories** -> `.gcloudignore` missing or overridden -> add one; the default excludes only git files (and your `.gitignore` entries when present).
13. **TLS handshake errors behind a corporate proxy** -> interception -> `gcloud config set core/custom_ca_certs_file /path/ca.pem`, then `gcloud info --run-diagnostics --check-certs=compute.googleapis.com`. Never disable verification.
14. **`gcloud auth revoke` on a service account leaves access working** -> revocation is local only -> also run `gcloud iam service-accounts keys delete KEY_ID --iam-account=SA_EMAIL`.
15. **Debug output leaks data** -> `--log-http` logs requests and responses -> redact before sharing; use `gcloud info --anonymize` for environment details.

## Official Vendor Sources

Cite and fetch only these domains for gcloud; anything else needs owner vetting.
- Vendor: Google
- Domains: `docs.cloud.google.com`, `cloud.google.com`, `github.com/GoogleCloudPlatform`, `github.com/google-github-actions`
- Key pages: https://docs.cloud.google.com/sdk/gcloud/reference, https://docs.cloud.google.com/sdk/docs/authenticate, https://docs.cloud.google.com/sdk/docs/release-notes, https://docs.cloud.google.com/sdk/docs/scripting-gcloud

## Post-Quantum Cryptography (PQC)

As of 2026-12, Google's roadmap says Google Cloud API endpoints offer quantum-safe key exchange, but it lists the gcloud CLI itself under 2026/2027 work. No vendor statement says gcloud negotiates post-quantum TLS today.

- Never report gcloud traffic as post-quantum protected, even though the bundled Python uses OpenSSL 3.5.x.
- gcloud can manage PQC elsewhere: `gcloud compute ssl-policies update POLICY --global --post-quantum-key-exchange=ENABLED` for load balancers, and Cloud KMS keys such as `--default-algorithm=pq-sign-ml-dsa-65` or `ml-kem-768`.
- Keep gcloud current, since its TLS stack changes with releases.

Read `references/encryption.md` for storage and transport encryption, PQ status, actions and sources.

## Reference Files

- `references/auth.md` -- login flows, precedence, ADC, impersonation, federation, GitHub Actions, key-file handling. Read for any credential question.
- `references/config-and-output.md` -- configurations, property names, format and projection syntax, filter operators. Read when shaping output or isolating environments.
- `references/commands.md` -- verified per-service syntax and defaults. Read before writing a service command.
- `references/operations.md` -- install, components, proxy, CI, diagnostics, gsutil migration. Read for setup, failures and migration.
- `references/versions/2026.md` -- breaking changes by release. Read when a working script stops working after an update.
- `references/encryption.md` -- credential storage, TLS, CMEK flags, post-quantum status.

## Scripts

- `scripts/gcloud_context_audit.py` -- read-only local report of the active account, project, impersonation, overriding variables, ADC type and quota project, stray key files and loose file permissions. Makes no API requests of its own and never prints credential values. Run it before a risky change or for "wrong account" problems: `python3 scripts/gcloud_context_audit.py` (`--json` for machines; exit 1 when it finds warnings).

## Sources

Service command syntax: `gcloud help`, Google Cloud SDK 594.0.0 (vendor documentation shipped with the CLI; web root is the reference URL below).

- https://docs.cloud.google.com/sdk/gcloud/reference
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/configurations
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/filters
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/formats
- https://docs.cloud.google.com/sdk/gcloud/reference/run/deploy
- https://docs.cloud.google.com/sdk/docs/authenticate
- https://docs.cloud.google.com/sdk/docs/properties
- https://docs.cloud.google.com/sdk/docs/proxy-settings
- https://docs.cloud.google.com/sdk/docs/release-notes
- https://docs.cloud.google.com/sdk/docs/scripting-gcloud
- https://docs.cloud.google.com/docs/authentication/application-default-credentials
- https://docs.cloud.google.com/docs/authentication/use-service-account-impersonation
- https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys
- https://docs.cloud.google.com/kubernetes-engine/docs/how-to/cluster-access-for-kubectl
- https://docs.cloud.google.com/storage/docs/gsutil
- https://docs.cloud.google.com/storage/docs/gsutil-transition-to-gcloud
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap

Fetched: 2026-12-24
