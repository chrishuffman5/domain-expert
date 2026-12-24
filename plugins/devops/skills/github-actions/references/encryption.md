# GitHub Actions Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: how Actions secrets are protected, log redaction limits, runner-to-GitHub transport, OIDC vs stored secrets, PQ status of runner traffic.

## Storage encryption

- **Secrets** (repository, environment, organization): encrypted client-side with **libsodium sealed boxes** before they reach GitHub, whether set in the UI or via the REST API. API callers fetch the repository/org/environment public key (Base64) from the REST API and encrypt with `crypto_box_seal` / `SealedBox`. GitHub can decrypt them to inject into the job.
- Sealed boxes are public-key (X25519-based in libsodium) encryption; GitHub's docs do not name the curve. Treat a captured `encrypted_value` as classical ciphertext.
- A job reads only the secrets its workflow references; environment secrets wait for required reviewers.
- **Logs**: GitHub redacts secret values printed to logs, but "this redaction is not guaranteed" for transformed values (base64, JSON fragments), and the runner redacts only secrets used in the current job. Mask derived values with `::add-mask::`.
- **Artifacts and caches**: at-rest encryption for artifacts, caches and logs is not described in the pages checked; never upload secrets or credential files as artifacts.

## Transport encryption

- **Runner to GitHub** (job assignment, logs, artifacts, caches): HTTPS from the runner application to GitHub endpoints. No GitHub statement on TLS groups for these endpoints was found.
- **Steps**: `git`, `ssh`, `curl`, cloud CLIs and language runtimes use the runner image's OpenSSH/OpenSSL/runtime, so the image decides what the client offers.
- **Git over SSH to github.com**: hybrid `sntrup761x25519-sha512` KEX since 2025-09-17 for OpenSSH 9.0+ clients (see the `github` skill). `actions/checkout` defaults to HTTPS with the job token.

## Post-quantum status

- Actions has no PQC setting. Runner-to-GitHub HTTPS PQ status is undocumented [UNVERIFIED]; GitHub's 2025-09 PQ announcement covers SSH only.
- Cloud deploy steps inherit the target: AWS and Google Cloud API endpoints accept hybrid ML-KEM from current CLIs/SDKs.
- OIDC tokens, artifact attestations (Sigstore) and commit signatures are classical signatures.

## Actions

1. Prefer OIDC federation (`permissions: id-token: write`) over stored long-lived cloud secrets; harvested traffic then yields only short-lived tokens.
2. Run self-hosted runners on OpenSSH 10+ / OpenSSL 3.5+ hosts (RHEL 10.1+, Debian 13); check `ssh -V` and `openssl version` on hosted images before relying on them.
3. Never echo or transform secrets in logs; use `::add-mask::` for derived values and keep secrets out of artifacts and caches.
4. Keep signing (cosign, `actions/attest-build-provenance`) on KMS-backed or keyless flows; never pin `KexAlgorithms` or TLS groups to classical-only lists in deploy steps.

## Verification gaps

- At-rest encryption algorithm for stored secrets, logs, artifacts and caches on GitHub's side: not stated in the pages fetched 2026-12-05.
- TLS versions/groups offered by Actions service endpoints: not stated as of 2026-12-05.

## Sources

- GitHub Docs, Secrets (concepts): https://docs.github.com/en/actions/concepts/security/secrets (fetched 2026-12-05)
- GitHub Docs, Encrypting secrets for the REST API: https://docs.github.com/en/rest/guides/encrypting-secrets-for-the-rest-api (fetched 2026-12-05)
- GitHub Docs, REST API endpoints for Actions secrets: https://docs.github.com/en/rest/actions/secrets (located via search 2026-12-05, not fetched)
- GitHub Blog, "Post-quantum security for SSH access on GitHub": https://blog.github.com/engineering/platform-security/post-quantum-security-for-ssh-access-on-github/ (fetched 2026-12-05)
