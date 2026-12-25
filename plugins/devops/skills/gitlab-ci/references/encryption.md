# GitLab CI/CD Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: how CI/CD variables are stored, `gitlab-secrets.json` / `db_key_base`, backup encryption, runner-to-GitLab TLS, PQ status of the runner and instance.

## Storage encryption

- **CI/CD variables** and 2FA secrets are stored encrypted in the GitLab database. The keys live outside the database in `/etc/gitlab/gitlab-secrets.json` (Linux package), Kubernetes Secrets (Helm chart) or `config/secrets.yml` (self-compiled).
- Key material: `db_key_base` (legacy `attr_encrypted` columns; the dev docs' example uses `aes-256-cbc` with per-attribute IV) and `active_record_encryption_primary_key` / `_deterministic_key` / `_key_derivation_salt` (`ActiveRecord::Encryption` columns). The docs do not map CI variables to a specific key or algorithm.
- **Lose the secrets file and GitLab cannot decrypt any encrypted value in the database.** The backup task does not include it; back it up separately (and again after upgrades) and store it apart from the backup archive. In multi-node setups the secrets must match on every node.
- **Backups**: not encrypted by default (archive mode 0600). For S3 uploads choose SSE-S3 (`server_side_encryption: AES256`), SSE-KMS (`aws:kms` + key ARN) or SSE-C (`backup_encryption: AES256` + 32-byte `backup_encryption_key` / `GITLAB_BACKUP_ENCRYPTION_KEY`).
- **GitLab.com**: data encrypted at rest on Google Cloud with AES-256 (Security FAQ). Customer-managed keys are not covered there.
- Masked/protected variables limit log exposure and branch scope; they are not extra encryption.

## Transport encryption

- **Runner to GitLab** (job requests, logs, artifacts): HTTPS from GitLab Runner, a Go program. Runner 18.7.0 (2025-12-18) moved to Go 1.24.11, 18.9.0 to Go 1.25.7, and the `main` branch `go.mod` declares `go 1.26.11` (2026-12-05).
- **Self-managed web/API/Git HTTPS**: terminated by the bundled NGINX/OpenSSL; Git over SSH by OpenSSH or `gitlab-sshd` [UNVERIFIED: bundled OpenSSL/OpenSSH versions].
- **GitLab.com**: "TLS Strict, HTTPS" per the Security FAQ; TLS versions/groups not stated.
- **Job steps**: inherit the job image's OpenSSH/OpenSSL.

## Post-quantum status

- Linux package and Helm chart 18.2-19.6 set `GODEBUG=tlsmlkem=0` on GitLab Go components (Gitaly, Praefect, Workhorse, Pages, KAS, registry and others), disabling `X25519MLKEM768`. 19.7 no longer sets it; FIPS builds offer only what the FIPS module allows. A `GODEBUG` you set yourself is kept (GitLab 19 upgrade notes, read 2026-12-25).
- Runner builds on Go 1.24+ with a `go.mod` `go` line >= 1.24 offer hybrid `X25519MLKEM768` by default (Go rule), unless the runner overrides `CurvePreferences` [UNVERIFIED]; current releases meet the Go requirement. The instance or any proxy in between must also support it.
- Stored CI variables are symmetric-encrypted (not a quantum priority); harvested job traffic is the exposure.

## Actions

1. Back up `gitlab-secrets.json` separately from database backups, encrypt both, and restrict access; it is the key to every CI variable.
2. Prefer `id_tokens:` (OIDC) over stored CI/CD variables for cloud access.
3. On self-managed 18.2-19.6, set `GODEBUG=tlsmlkem=1` per Go component or upgrade to 19.7; check network devices handle the larger handshake.
4. Run current runner releases (Go 1.24+) and check the negotiated group: `openssl s_client -connect gitlab.example.com:443 -tls1_3 -groups X25519MLKEM768` and `ssh -v -T git@gitlab.example.com 2>&1 | grep 'kex: algorithm'`.
5. For self-managed instances not yet PQ, front them with an OpenSSL 3.5+ proxy or a cloud LB PQ policy; enable SSE-KMS or SSE-C on backup uploads.

## Verification gaps

- Which key and algorithm encrypt CI/CD variables specifically: not stated in the docs fetched 2026-12-05.
- Bundled NGINX/OpenSSL/OpenSSH versions per GitLab release and whether the runner sets `CurvePreferences`: not checked.

## Sources

- GitLab Docs, Application secrets: https://docs.gitlab.com/development/application_secrets/ (fetched 2026-12-05)
- GitLab Docs, Back up GitLab: https://docs.gitlab.com/administration/backup_restore/backup_gitlab/ (fetched 2026-12-05)
- GitLab 19 upgrade notes: https://docs.gitlab.com/update/versions/gitlab_19_changes/ (read from the docs source 2026-12-25)
- GitLab Security FAQ: https://about.gitlab.com/security/faq/ (fetched 2026-12-05)
- GitLab Runner CHANGELOG: https://gitlab.com/gitlab-org/gitlab-runner/-/raw/main/CHANGELOG.md (fetched 2026-12-05)
- GitLab Runner `go.mod` (main): https://gitlab.com/gitlab-org/gitlab-runner/-/raw/main/go.mod (fetched 2026-12-05)
- GitLab Docs, CI/CD variables: https://docs.gitlab.com/ci/variables/ (located via search 2026-12-05, not fetched)
- Go GODEBUG (`tlsmlkem`, `go.mod` rule): https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
