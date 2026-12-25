# CircleCI Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Environment variables (project and context)**: "encrypted at rest and in transit" per CircleCI's security page; injected into the job environment at job start. Restricted contexts add access control (security groups, expressions) on top of encrypted storage.
- **Source code**: not encrypted at rest on CircleCI's side; CircleCI states it relies on layered architecture controls instead. Checked-out code on executors lives only for the job.
- **Caches, workspaces, artifacts, test results, logs**: encryption at rest not described on the security page. Treat them as readable by anyone with project access; never write secrets into them.
- Algorithm and key management (who holds keys, rotation, customer-managed keys) are not described on the pages read.
- **CircleCI server (self-hosted)**: storage encryption follows your Kubernetes cluster, object storage and databases; configure it there.
- **Self-hosted runners**: working directories and caches are on your host disk; encrypt it.

## Transport encryption

- "All data in transit is encrypted via TLS and SSH" (security page); TLS versions not stated.
- Checkout from GitHub/Bitbucket/GitLab uses SSH deploy/user keys or HTTPS tokens; `add_ssh_keys` places extra private keys on the executor.
- Self-hosted runner agents poll CircleCI over outbound HTTPS.
- OIDC tokens (`$CIRCLE_OIDC_TOKEN`, `$CIRCLE_OIDC_TOKEN_V2`, `$CIRCLE_OIDC_TOKEN_V3`) let jobs authenticate to AWS, GCP and Vault without stored secrets.
- Executor-to-endpoint traffic in your jobs uses whatever TLS/SSH stack the image ships.

## Post-quantum status

- No CircleCI PQC statement found as of 2026-12-05.
- Key exchange in jobs is decided by the executor image: OpenSSH 10+ for hybrid `mlkem768x25519-sha256`, OpenSSL 3.5+ for `X25519MLKEM768`. Whether CircleCI's own endpoints accept hybrid groups is not stated.
- Stored env vars, contexts and SSH keys are long-lived secrets exposed to harvest-now-decrypt-later capture of any classical channel they cross.

## Actions

1. Replace long-lived cloud keys in contexts with OIDC role assumption.
2. Move remaining secrets into restricted contexts; rotate on a schedule and after any CircleCI security advisory.
3. Never write secrets into caches, workspaces, artifacts or logs; mask and scope `add_ssh_keys` fingerprints per job.
4. Build custom images and runner hosts on OpenSSH 10+ / OpenSSL 3.5+; verify with `ssh -Q kex | grep mlkem` and `openssl version`.
5. Encrypt self-hosted runner and CircleCI server storage yourself.

## Verification gaps

- At-rest algorithm, key management, CMK options, and encryption of caches/workspaces/artifacts: not stated on circleci.com/security as of 2026-12-05.
- TLS versions on CircleCI endpoints and runner agent TLS stack (Go version): not stated.

## Sources

- https://circleci.com/security/ (fetched 2026-12-05)
- https://circleci.com/docs/guides/security/env-vars/ (located via search 2026-12-05, not fetched)
- https://circleci.com/docs/security-supply-chain (located via search 2026-12-05, not fetched)
