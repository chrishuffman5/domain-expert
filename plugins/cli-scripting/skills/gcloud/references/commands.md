# Core Service Commands

Read this before writing a service command. All syntax was checked with `gcloud help` in SDK 594.0.0. Which service to choose, sizing and architecture belong to the cloud-platforms gcp skill and the per-service skills.

Placeholders: `$PROJECT`, `$REGION`, `$ZONE`, `$SA_EMAIL`. Pass `--project="$PROJECT"` on every command, or export `CLOUDSDK_CORE_PROJECT`.

## Projects and services
> Source: https://docs.cloud.google.com/sdk/docs/cheatsheet ; `gcloud help projects`, `gcloud help services` (SDK 594.0.0)

```bash
gcloud projects create my-proj-123 --folder=FOLDER_ID --labels=env=dev
gcloud billing projects link my-proj-123 --billing-account=ACCOUNT_ID
gcloud projects describe "$PROJECT" --format='value(projectNumber)'
gcloud projects list --filter='labels.env=dev' --format='value(projectId)'
gcloud projects delete "$PROJECT"            # list pending ones with lifecycleState:DELETE_REQUESTED
gcloud projects undelete "$PROJECT"

gcloud services enable run.googleapis.com secretmanager.googleapis.com
gcloud services list --enabled --format='value(config.name)'
gcloud services list --available --filter='config.name:sql*'
```

- `services enable` takes several services in one call; prefer that over a loop.
- `services disable --force` also disables every enabled service that depends on the target. Never add it just to get past an error.
- `projects list` can be incomplete when the caller is a service account.

## IAM
> Source: https://docs.cloud.google.com/sdk/docs/cheatsheet ; `gcloud help projects add-iam-policy-binding`, `... set-iam-policy`, `gcloud help iam` (SDK 594.0.0)

```bash
gcloud projects add-iam-policy-binding "$PROJECT" \
  --member="serviceAccount:$SA_EMAIL" --role=roles/logging.logWriter --condition=None

# The expression contains commas or colons? Pick a delimiter that appears nowhere in it.
gcloud projects add-iam-policy-binding "$PROJECT" --member=user:dev@example.com \
  --role=roles/compute.viewer \
  --condition='^;^title=expires-2027;expression=request.time < timestamp("2027-01-01T00:00:00Z")'

gcloud projects remove-iam-policy-binding "$PROJECT" --member=user:dev@example.com \
  --role=roles/compute.viewer --all      # every binding of this role and member, any condition

gcloud iam service-accounts create deployer --display-name="CI deployer"
gcloud iam roles create appDeployer --project="$PROJECT" --title="App deployer" \
  --permissions=run.services.update,run.services.get --stage=GA
gcloud iam list-grantable-roles "//cloudresourcemanager.googleapis.com/projects/$PROJECT" \
  --format='value(name)'

gcloud policy-troubleshoot iam "//cloudresourcemanager.googleapis.com/projects/$PROJECT" \
  --principal-email="$SA_EMAIL" --permission=run.services.update
gcloud asset search-all-iam-policies --scope="projects/$PROJECT" --query="policy:$SA_EMAIL"
```

- `set-iam-policy` **replaces the whole policy**. Use `add-` and `remove-iam-policy-binding`. If a full rewrite is unavoidable, start from a fresh `get-iam-policy --format=json`, never from a stored copy.
- Pass `--condition=None` explicitly in scripts to add a binding without a condition.
- Basic roles (`roles/owner`, `roles/editor`, `roles/viewer`) cannot have conditions.
- Member prefixes are mandatory: `user:`, `group:`, `serviceAccount:`, `domain:`. Never use `allUsers` or `allAuthenticatedUsers` unless the resource must be public.
- Custom role IDs in `--role` need the full path: `projects/PROJECT/roles/appDeployer`.
- `iam service-accounts` commands answer `PERMISSION_DENIED` for an account that does not exist. Check the email spelling before changing IAM.

## Compute Engine
> Source: https://docs.cloud.google.com/sdk/docs/cheatsheet ; `gcloud help compute ...` (SDK 594.0.0)

VM sizing, images and host operations belong to the virtualization cloud-vms skill (its `references/gce-cli.md` holds GCE commands).

```bash
gcloud compute instances create vm1 --zone="$ZONE" --machine-type="$MACHINE_TYPE" \
  --image-family="$IMAGE_FAMILY" --image-project="$IMAGE_PROJECT" \
  --network-interface=subnet=app-subnet,no-address \
  --service-account="$SA_EMAIL" --scopes=cloud-platform --shielded-secure-boot

gcloud compute ssh vm1 --zone="$ZONE" --tunnel-through-iap --command='sudo systemctl status app'
gcloud compute ssh vm1 --zone="$ZONE" --troubleshoot --tunnel-through-iap
gcloud compute scp ./app.tgz vm1:/tmp/ --zone="$ZONE" --tunnel-through-iap
gcloud compute start-iap-tunnel win1 3389 --local-host-port=localhost:3389 --zone="$ZONE"

gcloud compute firewall-rules create allow-iap-ssh --network=app-vpc \
  --direction=INGRESS --allow=tcp:22 --source-ranges=35.235.240.0/20 --target-service-accounts="$SA_EMAIL"

gcloud compute disks snapshot vm1 --zone="$ZONE" --snapshot-names="vm1-$(date +%Y%m%d)"
gcloud compute instances delete vm1 --zone="$ZONE" --keep-disks=data
```

- Find current image families with `gcloud compute images list`; never hardcode an image version.
- Without `--service-account`, the VM runs as the project's default service account. Effective access is the intersection of access scopes and IAM roles, so set `--scopes=cloud-platform` and control access with IAM.
- `--network-interface` cannot be combined with `--subnet`, `--network` or `--address`.
- `35.235.240.0/20` is the source range IAP TCP forwarding uses. IAP SSH fails without a rule allowing it.
- `firewall-rules create` without `--source-ranges` or `--source-tags` allows `0.0.0.0/0`.
- `compute ssh` pushes the public key to **project** metadata, not just to one VM. Bound it with `--ssh-key-expire-after=1h`. With `--quiet`, a newly generated key has an empty passphrase.
- Host key checking is `no` on the first connection and `yes` afterwards. Pass `--strict-host-key-checking=yes` when the host key is already known.
- Pass raw ssh options after `--`: `gcloud compute ssh vm1 -- -L 8080:localhost:8080`.

## Cloud Run
> Source: https://docs.cloud.google.com/sdk/gcloud/reference/run/deploy ; `gcloud help run ...` (SDK 594.0.0)

```bash
gcloud run deploy api --region="$REGION" --image="$IMAGE" \
  --service-account="$SA_EMAIL" --no-allow-unauthenticated \
  --ingress=internal-and-cloud-load-balancing \
  --update-env-vars=LOG_LEVEL=info --update-secrets=DB_PASSWORD=db-password:3

gcloud run deploy api --region="$REGION" --image="$IMAGE" --no-traffic --tag=canary
gcloud run services update-traffic api --region="$REGION" --to-tags=canary=10
gcloud run services update-traffic api --region="$REGION" --to-latest
gcloud run revisions list --service=api --region="$REGION"
gcloud run services update-traffic api --region="$REGION" --to-revisions=api-00042-abc=100   # rollback

gcloud run services add-iam-policy-binding api --region="$REGION" \
  --member="serviceAccount:$CALLER_SA" --role=roles/run.invoker
gcloud run services logs read api --region="$REGION" --limit=50
gcloud run services proxy api --region="$REGION" --port=8080      # localhost with credentials attached

gcloud run jobs deploy migrate --region="$REGION" --image="$IMAGE" --tasks=1 --max-retries=0
gcloud run jobs execute migrate --region="$REGION" --wait
```

- `--set-env-vars` and `--set-secrets` remove everything already set; `--update-*` merges. The same pattern applies to Functions.
- After any `--no-traffic` deploy, later deploys also get no traffic until `update-traffic --to-latest`.
- Pass `--allow-unauthenticated` or `--no-allow-unauthenticated` explicitly on first deploy, so the result never depends on a prompt.
- `--source=.` builds in the cloud and uploads the directory, subject to `.gcloudignore`. `--image` and `--source` are alternatives.
- Pin secret versions (`db-password:3`) when a rollback must restore the matching secret.

## Cloud Functions
> Source: `gcloud help functions ...` (SDK 594.0.0)

```bash
gcloud functions deploy ingest --gen2 --region="$REGION" --runtime="$RUNTIME" \
  --source=. --entry-point=handler --trigger-topic=events \
  --service-account="$SA_EMAIL" --update-env-vars=STAGE=prod
gcloud functions logs read ingest --region="$REGION" --limit=50
gcloud functions call ingest --region="$REGION" --data='{"message":"hi"}'
```

- Pass `--gen2` or `--no-gen2`. Otherwise the result depends on `functions/gen2` or on the generation of an existing function.
- `--security-level` defaults to `secure-always`. Never change it to `secure-optional`, which also serves plain HTTP.

## GKE
> Source: https://docs.cloud.google.com/kubernetes-engine/docs/how-to/cluster-access-for-kubectl ; `gcloud help container ...` (SDK 594.0.0)

```bash
gcloud container clusters create-auto demo --location="$REGION" --async
OP=$(gcloud container operations list --location="$REGION" \
  --filter='status=RUNNING AND targetLink ~ /clusters/demo$' --limit=1 --format='value(name)')
gcloud container operations wait "$OP" --location="$REGION"

KUBECONFIG=./kubeconfig gcloud container clusters get-credentials demo --location="$REGION" --dns-endpoint
```

- Prefer `--location` over `--zone` and `--region`; it accepts both kinds.
- `get-credentials` writes `$KUBECONFIG` (first path only) or `~/.kube/config`, and switches the current context.
- `--internal-ip` selects the private endpoint and `--dns-endpoint` the DNS-based one. Without a flag the external IP is preferred, then internal, then DNS.
- The kubeconfig uses the gcloud identity. Set `container/use_application_default_credentials` to true before `get-credentials` to use ADC.
- Cluster design and upgrades belong to the containers gke skill; kubectl usage to the kubectl skill.

## Cloud SQL
> Source: `gcloud help sql ...` (SDK 594.0.0) ; https://docs.cloud.google.com/sdk/docs/cheatsheet

```bash
gcloud sql instances create pg1 --database-version="$PG_VERSION" --region="$REGION" --tier="$TIER" \
  --edition=enterprise --no-assign-ip --network="projects/$PROJECT/global/networks/app-vpc" \
  --ssl-mode=ENCRYPTED_ONLY --deletion-protection --enable-point-in-time-recovery

gcloud sql databases create app --instance=pg1
gcloud sql users set-password postgres --instance=pg1 --prompt-for-password
gcloud sql connect pg1 --user=postgres --database=app --private-ip
gcloud sql export sql pg1 gs://my-bucket/pg1.sql.gz --database=app --offload
gcloud sql operations list --instance=pg1 --limit=5
gcloud sql operations wait OPERATION_ID --timeout=unlimited
```

- `--database-version` defaults to `MYSQL_8_0`; always set it.
- `--root-password` and `--password` leak through shell history and the process list. Use `--prompt-for-password` or IAM login (`gcloud sql connect pg1 --auto-iam-authn`).
- `sql connect` needs the `cloud-sql-proxy` v2 component or package; the v1 component was removed in 582.0.0. Never pass `--skip-ssl`.
- `sql operations wait` gives up after 300 s by default, which says nothing about the operation itself.

## Secret Manager
> Source: `gcloud help secrets ...` (SDK 594.0.0)

```bash
printf '%s' "$VALUE" | gcloud secrets create db-password --replication-policy=automatic --data-file=-
printf '%s' "$VALUE" | gcloud secrets versions add db-password --data-file=-
gcloud secrets versions access latest --secret=db-password
gcloud secrets versions access latest --secret=keystore --out-file=./keystore.p12
gcloud secrets add-iam-policy-binding db-password \
  --member="serviceAccount:$SA_EMAIL" --role=roles/secretmanager.secretAccessor
gcloud secrets versions disable 3 --secret=db-password     # reversible; destroy is not
```

- Use `printf '%s'`, not `echo`, or the stored secret ends with a newline.
- Regional secrets need `--location` on every command, and take `--regional-kms-key-name` rather than `--kms-key-name`.
- `user-managed` replication requires `--locations`.
- Grant access per secret, not on the project.

## Cloud Storage
> Source: https://docs.cloud.google.com/storage/docs/gsutil-transition-to-gcloud ; `gcloud help storage ...` (SDK 594.0.0)

```bash
gcloud storage buckets create gs://my-bucket --location="$REGION" \
  --uniform-bucket-level-access --public-access-prevention --soft-delete-duration=7d
gcloud storage buckets update gs://my-bucket --versioning --lifecycle-file=lifecycle.json
gcloud storage cp -r ./dist gs://my-bucket/site --cache-control='public,max-age=3600'
gcloud storage cp --no-clobber ./a.tgz gs://my-bucket/a.tgz      # never overwrite
gcloud storage rsync -r --delete-unmatched-destination-objects --dry-run ./dist gs://my-bucket/site
gcloud storage ls --soft-deleted --recursive gs://my-bucket
gcloud storage buckets add-iam-policy-binding gs://my-bucket \
  --member="serviceAccount:$SA_EMAIL" --role=roles/storage.objectViewer
```

- Uniform bucket-level access defaults to off here. Set it and public access prevention on every new bucket.
- `rsync --exclude` takes a Python regular expression on the relative path, not a glob.
- `--continue-on-error` keeps going past failed objects. Combine it with `--manifest-path=FILE` on `cp` and inspect the manifest.
- `sign-url` allows 12 hours at most with impersonation, and 7 days with a key file or an activated service account.

## Logging
> Source: `gcloud help logging ...` (SDK 594.0.0)

```bash
gcloud logging read 'resource.type="cloud_run_revision" AND severity>=ERROR' \
  --freshness=2h --limit=50 --format='value(timestamp,textPayload)'
gcloud logging read 'timestamp>="2026-12-01T00:00:00Z" AND timestamp<"2026-12-02T00:00:00Z"' \
  --order=asc --limit=100 --format=json
```

- `--freshness` (default `1d`) applies only with descending order and no timestamp in the filter. "No logs found" for older events is usually this default.
- `--limit` is unlimited by default. Always set it.
- Structured entries carry `jsonPayload`, not `textPayload`. Start with `--format=json --limit=1`.
- Live tailing is `gcloud beta logging tail`; there is no GA form, so the `beta` component must be installed.

## Cloud Build and Artifact Registry
> Source: `gcloud help builds ...`, `gcloud help artifacts ...` (SDK 594.0.0)

```bash
gcloud artifacts repositories create app --repository-format=docker --location="$REGION" \
  --immutable-tags --allow-vulnerability-scanning
gcloud builds submit . --region="$REGION" \
  --tag="$REGION-docker.pkg.dev/$PROJECT/app/api:$GIT_SHA"
gcloud builds submit . --region="$REGION" --config=cloudbuild.yaml --substitutions=_ENV=prod \
  --service-account="projects/$PROJECT/serviceAccounts/$SA_EMAIL"
gcloud builds log BUILD_ID --region="$REGION" --stream

gcloud artifacts docker images list "$REGION-docker.pkg.dev/$PROJECT/app" --include-tags
gcloud artifacts repositories set-cleanup-policies app --location="$REGION" --policy=cleanup.json --dry-run
```

- With `--region` unset, builds go to `builds/region`, else `global`. Pass the same region to `log`, `describe` and `list`, or the build is not found.
- Without `--service-account`, the build uses the default service account.
- `--immutable-tags` is Docker only; tags can then be neither moved nor deleted.

## Cloud KMS
> Source: `gcloud help kms ...` (SDK 594.0.0)

```bash
gcloud kms keyrings create app --location="$REGION"
gcloud kms keys create data --keyring=app --location="$REGION" --purpose=encryption \
  --rotation-period=90d --next-rotation-time="$NEXT_ROTATION" --protection-level=hsm
gcloud kms encrypt --key=data --keyring=app --location="$REGION" \
  --plaintext-file=in.txt --ciphertext-file=out.enc
gcloud kms decrypt --key=data --keyring=app --location="$REGION" \
  --ciphertext-file=out.enc --plaintext-file=in.txt
```

CMEK flag names differ by service; see the table in `encryption.md`.

## Sources

- https://docs.cloud.google.com/sdk/gcloud/reference
- https://docs.cloud.google.com/sdk/gcloud/reference/run/deploy
- https://docs.cloud.google.com/sdk/docs/cheatsheet
- https://docs.cloud.google.com/sdk/docs/release-notes
- https://docs.cloud.google.com/kubernetes-engine/docs/how-to/cluster-access-for-kubectl
- https://docs.cloud.google.com/storage/docs/gsutil-transition-to-gcloud
- `gcloud help`, Google Cloud SDK 594.0.0

Fetched: 2026-12-24
