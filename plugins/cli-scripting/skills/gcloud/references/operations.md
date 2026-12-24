# Install, CI, Proxy, Troubleshooting and gsutil Migration

Read this for setup, failing environments, CI jobs, and replacing gsutil.

## Install
> Source: https://docs.cloud.google.com/sdk/docs/install-sdk

```bash
# Debian / Ubuntu
curl https://packages.cloud.google.com/apt/doc/apt-key.gpg | \
  sudo gpg --dearmor -o /usr/share/keyrings/cloud.google.gpg
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | \
  sudo tee -a /etc/apt/sources.list.d/google-cloud-sdk.list
sudo apt-get update && sudo apt-get install google-cloud-cli

# Linux x86_64 archive (macOS: google-cloud-cli-darwin-x86_64 or -darwin-arm, by `uname -m`)
curl -O https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-linux-x86_64.tar.gz
tar -xf google-cloud-cli-linux-x86_64.tar.gz && ./google-cloud-sdk/install.sh
```

- RHEL family: add `/etc/yum.repos.d/google-cloud-sdk.repo` with baseurl `cloud-sdk-el9-x86_64` (RHEL 7 to 9) or `cloud-sdk-el10-x86_64`, install `libxcrypt-compat.x86_64`, then `google-cloud-cli`.
- Windows: `GoogleCloudSDKInstaller.exe`.
- Current releases need Python 3.11 to 3.15; Linux archives and the macOS installer bundle it. Do not set `CLOUDSDK_PYTHON` without a reason: from February 2027 gcloud ignores the `CLOUDSDK_*_PYTHON` variables.
- Pin or roll back with packages: `sudo apt-get install google-cloud-cli=VERSION-0`, `sudo dnf downgrade google-cloud-cli-VERSION`.
- Behind a proxy, install from a versioned archive rather than the interactive installer.

## Components
> Source: `gcloud help components install`, `gcloud help components update`, and the component manager source shipped in SDK 594.0.0

```bash
gcloud version
gcloud components list --only-local-state
gcloud components install kubectl gke-gcloud-auth-plugin
gcloud components update --version=VERSION --quiet      # also downgrades
```

- `components install` installs at the version of the existing CLI. `components update` upgrades every component.
- On deb and rpm installs the component manager is disabled and prints the package command to run instead. Packages omit extras, so install them separately: `google-cloud-cli-gke-gcloud-auth-plugin`, `google-cloud-cli-app-engine-java`, `kubectl`.
- If a component does not exist as a package, gcloud says so; use a separate archive install for it.
- `beta` and `alpha` groups are components too. Avoid them in production scripts, because they change without notice.

## Docker images
> Source: https://github.com/GoogleCloudPlatform/cloud-sdk-docker/blob/master/README.md

- Image: `gcr.io/google.com/cloudsdktool/google-cloud-cli`. Prefer `:stable` (minimal, gcloud and bq) or `VERSION-stable`. Others: `:alpine`, `:slim`, `:latest`, `:emulators`, `:debian_component_based`.
- Images older than one year are deleted automatically. Mirror pinned versions into your own Artifact Registry.
- Do not rely on tools such as `make` being present.

> Source: https://docs.cloud.google.com/sdk/docs/release-notes

- Since 592.0.0 the Debian-based images have no system Python for gcloud. Setting `CLOUDSDK_PYTHON=python3` there makes every call fail; unset it.

## CI jobs
> Source: https://docs.cloud.google.com/sdk/docs/scripting-gcloud ; https://docs.cloud.google.com/sdk/gcloud/reference/topic/configurations

```bash
set -euo pipefail
CLOUDSDK_CONFIG="$(mktemp -d)"; export CLOUDSDK_CONFIG
KUBECONFIG="$CLOUDSDK_CONFIG/kubeconfig"; export KUBECONFIG
trap 'rm -rf "$CLOUDSDK_CONFIG"' EXIT
export CLOUDSDK_CORE_DISABLE_PROMPTS=1 CLOUDSDK_CORE_PROJECT="$PROJECT"

gcloud auth login --cred-file="$WIF_CONFIG"
```

- Google does not support running gcloud commands in parallel. A separate `CLOUDSDK_CONFIG` per job keeps jobs from sharing credentials and the active configuration, but that is isolation, not a documented guarantee of parallel safety.
- Log on failure with `--verbosity=info`; set `CLOUDSDK_CORE_SHOW_STRUCTURED_LOGS=always` when a log pipeline parses stderr as JSON.
- Check for existence by exit code and read the reason, because "not found" and "permission denied" both return nonzero:

```bash
if ! out=$(gcloud iam service-accounts describe "$SA_EMAIL" --format='value(email)' 2>&1); then
  echo "lookup failed: $out" >&2       # show it to a person; do not branch on the text
fi

# Branching without parsing errors: list with a filter, which succeeds and returns empty
found=$(gcloud iam service-accounts list --filter="email=$SA_EMAIL" --format='value(email)')
[ -n "$found" ] || gcloud iam service-accounts create deployer --display-name="CI deployer"
```

## Uploads and .gcloudignore
> Source: `gcloud help topic gcloudignore` (SDK 594.0.0)

- Honored by `builds submit`, `run deploy`, `run jobs deploy`, `functions deploy`, `app deploy` and `deploy releases create`. `--ignore-file` overrides the path on the commands that offer it.
- When none exists, a default is generated that excludes `.gcloudignore`, `.git` and `.gitignore`, plus the contents of `.gitignore` when git files are present.
- Files that are neither in git nor in `.gitignore` are uploaded. Write an explicit file:

```text
.gcloudignore
.git
.gitignore
#!include:.gitignore
.env*
*.pem
*-key.json
gha-creds-*.json
```

## Proxy and custom CA
> Source: https://docs.cloud.google.com/sdk/docs/proxy-settings

```bash
gcloud config set proxy/type http              # http | http_no_tunnel | socks4 | socks5
gcloud config set proxy/address proxy.example.com
gcloud config set proxy/port 3128
gcloud config set core/custom_ca_certs_file /etc/ssl/corp-root.pem
```

- `http_proxy`, `https_proxy` and `no_proxy` are honored, but gcloud `proxy/*` properties override all of them, including `no_proxy`.
- Pass proxy credentials through `CLOUDSDK_PROXY_USERNAME` and `CLOUDSDK_PROXY_PASSWORD`. Setting `proxy/password` writes it to the config file.
- For warnings about `https_proxy`, give the proxy URL an `http://` scheme.

## Diagnostics
> Source: `gcloud help info`, `gcloud help topic command-conventions` (SDK 594.0.0)

| Need | Command |
|---|---|
| Paths, account, versions | `gcloud info --anonymize` |
| Network and hidden properties | `gcloud info --run-diagnostics` |
| Certificate chain through a proxy | `gcloud info --run-diagnostics --check-certs=compute.googleapis.com` |
| Last command's log | `gcloud info --show-log` |
| Verbose run | add `--verbosity=debug` |
| Raw requests | add `--log-http`; contains request data, redact before sharing |
| Why access is denied | `gcloud policy-troubleshoot iam RESOURCE --principal-email=E --permission=P` |

| Symptom | Cause | Fix |
|---|---|---|
| "API has not been used in project ... or it is disabled" | API off in the project that is checked, which may be the quota project | `gcloud services enable API --project=P`, check `billing/quota_project` |
| Handshake or certificate verify error | TLS-inspecting proxy | `core/custom_ca_certs_file` |
| `CERTIFICATE_VERIFY_FAILED` after updating to 596.0.0 or later | HTTP library now uses the bundled certifi CA bundle | set `core/custom_ca_certs_file` explicitly |
| Resource name rejected before any request since 596.0.0 | IDs and URLs are now validated for unsafe path characters | pass a clean ID, not a path fragment |
| "component manager is disabled" | package-manager install | install the package it names |

## gsutil to gcloud storage
> Source: https://docs.cloud.google.com/storage/docs/gsutil-transition-to-gcloud

| gsutil | gcloud storage |
|---|---|
| `cat`, `cp`, `du`, `hash`, `ls`, `mv`, `rm`, `rsync` | same verb |
| `-m` | drop it; parallel by default |
| `rsync -d`, `rsync -n` | `rsync --delete-unmatched-destination-objects`, `rsync --dry-run` |
| `mb`, `rb` | `buckets create`, `buckets delete` |
| `compose` | `objects compose` |
| `setmeta`, `rewrite` | `objects update` |
| `stat` | `objects list --stat --fetch-encrypted-object-hashes` |
| `label`, `lifecycle`, `versioning`, `cors` | `buckets describe`, `buckets update` |
| `acl`, `iam` | `buckets update` ACL flags; `buckets add-iam-policy-binding` |
| `signurl` | `sign-url` |

- Do not run several `gcloud storage` transfers from different terminals on one machine; one command already parallelizes.
- No local-to-local copy, `***` is treated as `*`, and output differs, so any parser breaks.
- `gsutil rewrite -k` without a boto `encryption_key` equals `objects update --clear-encryption-key`: it **removes** the CSEK or CMEK and falls back to the bucket default or a Google-managed key.
- Since 576.0.0 `rsync` decompresses downloaded gzip objects, as `cp` does. Add `--do-not-decompress` to keep the stored bytes.

> Source: https://docs.cloud.google.com/storage/docs/gsutil

After March 2027 gsutil is not part of the gcloud package; only the standalone PyPI version remains. It is minimally maintained and lacks soft delete and managed folders. Do not adopt the gsutil-to-gcloud shim for new work; Google no longer recommends it.

> Source: https://github.com/GoogleCloudPlatform/gsutil/blob/master/gslib/utils/shim_util.py

If an existing setup uses the shim (`[GSUtil] use_gcloud_storage=True` in the boto file), it also needs `gcloud config set pass_credentials_to_gsutil True`. Otherwise it logs a message and silently runs plain gsutil.

## bq
> Source: https://docs.cloud.google.com/iam/docs/workload-identity-federation-with-other-providers

`bq` ships with gcloud and uses the same `gcloud auth login --cred-file` credentials. SQL, cost and table design belong to the database plugin's bigquery skill.

## Sources

- https://docs.cloud.google.com/sdk/docs/install-sdk
- https://docs.cloud.google.com/sdk/docs/scripting-gcloud
- https://docs.cloud.google.com/sdk/docs/proxy-settings
- https://docs.cloud.google.com/sdk/docs/release-notes
- https://docs.cloud.google.com/sdk/gcloud/reference/topic/configurations
- https://docs.cloud.google.com/storage/docs/gsutil
- https://docs.cloud.google.com/storage/docs/gsutil-transition-to-gcloud
- https://docs.cloud.google.com/iam/docs/workload-identity-federation-with-other-providers
- https://github.com/GoogleCloudPlatform/cloud-sdk-docker/blob/master/README.md
- https://github.com/GoogleCloudPlatform/gsutil/blob/master/gslib/utils/shim_util.py
- `gcloud help`, Google Cloud SDK 594.0.0

Fetched: 2026-12-24
