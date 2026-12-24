# gcloud Authentication

Read this for any credential question: login flows, which credential wins, ADC, impersonation, federation, GitHub Actions, and key files. IAM role and pool design belongs to the security plugin's gcp-iam skill.

## Login flows
> Source: https://docs.cloud.google.com/sdk/docs/authenticate

```bash
gcloud init                                    # interactive first-time setup
gcloud auth login                              # browser on this machine
gcloud auth login --no-launch-browser          # prints a URL; paste the code back
gcloud auth login --no-browser                 # prints a --remote-bootstrap command for another machine
gcloud auth login --cred-file=wif.json         # federation config (preferred) or service account key
gcloud auth login --login-config=login.json    # workforce identity federation, browser flow
gcloud auth login --enable-gdrive-access       # only when Drive-backed data is needed
```

- `--no-browser` needs a second, trusted machine with a browser and gcloud 372.0.0 or later. Run the printed command there and paste the resulting URL back.
- User access tokens last 1 hour by default. Service account keys do not expire by default.
- Credentials live in the config directory (`~/.config/gcloud`, or `%APPDATA%\gcloud` on Windows). Google states that anyone with file system access can use them.
- Never use `gcloud auth login` as a person for automated workloads on persistent remote hosts.

> Source: `gcloud help auth login`, `gcloud help auth revoke` (SDK 594.0.0)

- If valid credentials exist, login only switches the active account. Add `--force` to rerun the web flow.
- `--update-adc` also writes the new credentials to the ADC file and overwrites what was there.
- `--no-activate` stores the account without making it active.
- `gcloud auth revoke` revokes a **user** token on the server and removes it locally. For a service account or an external account it only deletes the local copy, because those tokens cannot be revoked. Delete the key, or revoke the upstream credential, separately.

## Workforce login configuration
> Source: https://docs.cloud.google.com/sdk/docs/authenticate

```bash
gcloud iam workforce-pools create-login-config \
  locations/global/workforcePools/POOL_ID/providers/PROVIDER_ID \
  --output-file=login.json --activate
```

gcloud does not validate the login configuration file. Anyone who can write it can redirect the endpoints and capture credentials, so make it read-only and take it only from a trusted source.

## Which credential wins in the CLI
> Source: https://docs.cloud.google.com/sdk/docs/authenticate

| Order | Source | Flag / property / environment |
|---|---|---|
| 1 | Access token | `--access-token-file`; `auth/access_token_file` or `CLOUDSDK_AUTH_ACCESS_TOKEN_FILE`; raw token in `CLOUDSDK_AUTH_ACCESS_TOKEN` |
| 2 | Credential file override | `auth/credential_file_override`, `CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE` |
| 3 | Active account | `--account`, `core/account`, `CLOUDSDK_CORE_ACCOUNT` |
| then | Impersonation on top | `--impersonate-service-account`, then `CLOUDSDK_AUTH_IMPERSONATE_SERVICE_ACCOUNT`, then `auth/impersonate_service_account` |

Debug with `gcloud config list` and `gcloud auth list`. Variables beat properties, so also inspect the environment.

> Source: https://docs.cloud.google.com/sdk/docs/release-notes

Since 594.0.0, the positional account on `auth print-access-token`, `print-identity-token`, `login`, `application-default login` and `activate-service-account` beats a later `--account`. Before that, `--account` won.

## Application Default Credentials
> Source: https://docs.cloud.google.com/docs/authentication/application-default-credentials

Client libraries search in this order:

1. `GOOGLE_APPLICATION_CREDENTIALS`: path to a federation config, workforce config, or service account key.
2. The file written by `gcloud auth application-default login`: `$HOME/.config/gcloud/application_default_credentials.json`, or `%APPDATA%\gcloud\application_default_credentials.json`.
3. The attached service account, from the metadata server.

In production on Google Cloud, attach a user-managed service account with least privilege and set neither 1 nor 2.

> Source: `gcloud help auth application-default login`, `... set-quota-project` (SDK 594.0.0)

```bash
gcloud auth application-default login
gcloud auth application-default set-quota-project PROJECT_ID
gcloud auth application-default login --impersonate-service-account="$SA_EMAIL"
gcloud auth application-default revoke
```

- This has no effect on accounts from `gcloud auth login`, and it overwrites earlier ADC login credentials.
- The quota project written to ADC comes from `billing/quota_project`, then `core/project`. Use `--disable-quota-project` to skip it. With `--client-id-file`, no quota project is written.
- `set-quota-project` requires `serviceusage.services.use` on the project.
- Default scopes are `openid`, `userinfo.email`, `cloud-platform` and `sqlservice.login`; `--scopes` sets the list explicitly, so repeat the defaults you still need. Scopes outside Google Cloud, such as Drive, need your own OAuth client through `--client-id-file`.
- Impersonated ADC works in the C#, Go, Java, Node.js and Python libraries; not every auth library supports it.

## Tokens for curl and private services
> Source: `gcloud help auth print-access-token`, `gcloud help auth print-identity-token` (SDK 594.0.0)

```bash
# Google API: access token, plus a quota project to avoid "API has not been used in project" errors
curl -H "Authorization: Bearer $(gcloud auth print-access-token)" \
     -H "X-Goog-User-Project: $PROJECT" \
     "https://cloudresourcemanager.googleapis.com/v1/projects/$PROJECT"

# IAM-protected Cloud Run or Functions URL: identity token with the service URL as audience
curl -H "Authorization: Bearer $(gcloud auth print-identity-token \
       --impersonate-service-account="$SA_EMAIL" --audiences="$SERVICE_URL")" "$SERVICE_URL"
```

- Use an **access** token for Google APIs and an **identity** token for services behind IAM invoker checks. They are not interchangeable.
- `--lifetime` on `print-access-token` works only with impersonation. Above 3600 s, up to 43200 s, it needs the org policy `constraints/iam.allowServiceAccountCredentialLifetimeExtension`.
- `--include-email` is only for impersonated service accounts.
- For manual testing of a private Cloud Run service, `gcloud run services proxy SERVICE --region=R` avoids handling tokens.

## Service account impersonation
> Source: https://docs.cloud.google.com/docs/authentication/use-service-account-impersonation

```bash
gcloud storage buckets list --impersonate-service-account="$SA_EMAIL"          # one command
gcloud config set auth/impersonate_service_account "$SA_EMAIL"                 # persistent
gcloud config unset auth/impersonate_service_account
```

- Requires `iam.serviceAccounts.getAccessToken` on the target, normally through `roles/iam.serviceAccountTokenCreator`, and the `iamcredentials.googleapis.com` API.
- Owning the project does not grant it. Grant the role on the service account, not on the whole project.
- A comma-separated list forms a delegation chain: each account needs Token Creator on the next, and the last one makes the call.

> Source: https://docs.cloud.google.com/sdk/docs/authenticate

For temporary privilege escalation by people, Google recommends Privileged Access Manager over impersonation:

```bash
gcloud pam entitlements search --project="$PROJECT" --location=global \
  --caller-access-type=grant-requester
gcloud pam grants create --entitlement=ENTITLEMENT_NAME \
  --requested-duration=3600s --justification="INC-1234"
```

## Workload Identity Federation
> Source: https://docs.cloud.google.com/iam/docs/workload-identity-federation-with-other-providers

```bash
gcloud iam workload-identity-pools create ci --project="$PROJECT" --location=global \
  --display-name="CI pool"

gcloud iam workload-identity-pools providers create-oidc my-idp --project="$PROJECT" \
  --location=global --workload-identity-pool=ci \
  --issuer-uri="https://idp.example.com" \
  --attribute-mapping="google.subject=assertion.sub" \
  --attribute-condition="assertion.team == 'platform'"

# Holds no private key; describes where to read the external token
gcloud iam workload-identity-pools create-cred-config \
  "projects/$PROJECT_NUMBER/locations/global/workloadIdentityPools/ci/providers/my-idp" \
  --service-account="$SA_EMAIL" \
  --credential-source-file=/var/run/oidc/token \
  --output-file=wif.json

gcloud auth login --cred-file=wif.json              # CLI
export GOOGLE_APPLICATION_CREDENTIALS="$PWD/wif.json"   # client libraries
```

- Principal identifiers use the project **number**, not the ID:
  - One subject: `principal://iam.googleapis.com/projects/NUM/locations/global/workloadIdentityPools/POOL/subject/SUB`
  - By attribute: `principalSet://iam.googleapis.com/projects/NUM/locations/global/workloadIdentityPools/POOL/attribute.NAME/VALUE`
- Map a stable claim to `google.subject`. Email addresses can be reassigned.
- Always set an attribute condition that restricts who may authenticate, for example to your own organization or team claim.
- Use one service account per workload, and never grant basic roles.
- ID tokens must have `exp` at most 24 hours after `iat`. Opaque tokens are not supported. Uploaded JWKs are limited to 8 keys, and SAML providers to 3 signing certificates.
- The external token file must be refreshed before expiry; gcloud only reads it.
- Alternative sources: `--credential-source-url`, `--executable-command`, `--aws`, `--azure`.

## GitHub Actions
> Source: https://github.com/google-github-actions/auth/blob/main/README.md

```bash
gcloud iam workload-identity-pools create "github" --project="${PROJECT_ID}" --location="global" \
  --display-name="GitHub Actions Pool"

gcloud iam workload-identity-pools providers create-oidc "my-repo" --project="${PROJECT_ID}" \
  --location="global" --workload-identity-pool="github" --display-name="My GitHub repo Provider" \
  --attribute-mapping="google.subject=assertion.sub,attribute.actor=assertion.actor,attribute.repository=assertion.repository,attribute.repository_owner=assertion.repository_owner" \
  --attribute-condition="assertion.repository_owner == '${GITHUB_ORG}'" \
  --issuer-uri="https://token.actions.githubusercontent.com"

# Direct access (preferred): grant the repository on the resource
gcloud secrets add-iam-policy-binding "my-secret" --project="${PROJECT_ID}" \
  --role="roles/secretmanager.secretAccessor" \
  --member="principalSet://iam.googleapis.com/${WORKLOAD_IDENTITY_POOL_ID}/attribute.repository/${REPO}"

# Through a service account, for services that do not accept principalSet
gcloud iam service-accounts add-iam-policy-binding "$SA_EMAIL" --project="${PROJECT_ID}" \
  --role="roles/iam.workloadIdentityUser" \
  --member="principalSet://iam.googleapis.com/${WORKLOAD_IDENTITY_POOL_ID}/attribute.repository/${REPO}"
```

- `WORKLOAD_IDENTITY_POOL_ID` is the full name: `projects/NUM/locations/global/workloadIdentityPools/github`.
- The job needs `permissions: id-token: write` , and `actions/checkout` must run **before** `google-github-actions/auth@v3`.
- Add `gha-creds-*.json` to `.gitignore` and `.dockerignore`.
- Direct federation tokens live at most 10 minutes. Generating access or ID tokens needs the service account route.
- `gsutil` does not use these credentials. Use `gcloud storage`.
- The action exports `CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE` and `GOOGLE_APPLICATION_CREDENTIALS`, and the override outranks the active account, so a later `gcloud auth login` or `core/account` change in the same job has no effect.

## Service account keys: last resort
> Source: https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys

- Offer federation, impersonation or an attached account first, and ask for the reason a key is needed.
- Never commit keys, embed them in binaries, pass them between users, or store them in Secret Manager or another cloud secret store. Prefer an HSM or TPM.
- One service account per application, one key per machine. Rotate, and disable before deleting.
- A key that reached a repository must be deleted in IAM immediately. Removing the commit is not enough.
- Key creation and upload are disabled by organization policy by default for organizations created on or after 2024-05-03. Key exposure response `DISABLE_KEY` disables keys Google detects as exposed, but detection is not guaranteed.
- Treat credential configurations from outside as untrusted input and check their `type`.

> Source: `gcloud help iam service-accounts keys ...`, `gcloud help policy-intelligence query-activity` (SDK 594.0.0)

```bash
# Inventory user-managed keys, then find when they were last used
gcloud iam service-accounts keys list --iam-account="$SA_EMAIL" --managed-by=user \
  --format='table(name.basename(),validAfterTime,validBeforeTime,disabled)'
gcloud policy-intelligence query-activity --project="$PROJECT" \
  --activity-type=serviceAccountKeyLastAuthentication

gcloud iam service-accounts keys disable KEY_ID --iam-account="$SA_EMAIL"   # reversible
gcloud iam service-accounts keys delete  KEY_ID --iam-account="$SA_EMAIL"   # permanent

# Block new keys on a project
gcloud resource-manager org-policies enable-enforce iam.disableServiceAccountKeyCreation --project="$PROJECT"
gcloud resource-manager org-policies enable-enforce iam.disableServiceAccountKeyUpload --project="$PROJECT"
```

`gcloud auth activate-service-account --key-file=KEY.json` still works and is required for legacy P12 keys (`--prompt-for-password` or `--password-file`). For JSON and federation files, prefer `gcloud auth login --cred-file`.

## Docker registries
> Source: https://docs.cloud.google.com/sdk/docs/authenticate

Run `gcloud auth configure-docker us-central1-docker.pkg.dev` for each Artifact Registry host you use.

> Source: `gcloud help auth configure-docker` (SDK 594.0.0)

It overwrites an existing `credHelpers` entry, needs `docker` and `gcloud` on the same PATH, and does not work with Docker installed through Snap.

## Sources

- https://docs.cloud.google.com/sdk/docs/authenticate
- https://docs.cloud.google.com/sdk/docs/release-notes
- https://docs.cloud.google.com/sdk/gcloud/reference
- https://docs.cloud.google.com/docs/authentication/application-default-credentials
- https://docs.cloud.google.com/docs/authentication/use-service-account-impersonation
- https://docs.cloud.google.com/iam/docs/workload-identity-federation-with-other-providers
- https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys
- https://github.com/google-github-actions/auth/blob/main/README.md
- `gcloud help`, Google Cloud SDK 594.0.0

Fetched: 2026-12-24
