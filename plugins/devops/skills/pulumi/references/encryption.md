# Pulumi Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

Read this for: secrets providers and what they encrypt, state storage in Pulumi Cloud vs DIY backends, CLI/provider TLS, Go- and runtime-inherited hybrid key exchange.

## Storage encryption

- **Secrets in state and config are encrypted per value**; non-secret values (resource IDs, most outputs) stay plaintext in state. Mark sensitive values with `--secret` / `pulumi.secret()` / `additionalSecretOutputs`.
- **Default provider (Pulumi Cloud backend)**: a per-stack encryption key managed by Pulumi Cloud plus a per-value nonce. The docs do not name the cipher.
- **`passphrase` provider**: key derived from a passphrase; the stack config stores an `encryptionSalt`. DIY backends need the current passphrase to decrypt.
- **Cloud KMS providers**: `awskms://<id|alias/name|/arn>?region=...` (optional `profile=`, `context_<key>=`), `azurekeyvault://<vault>.vault.azure.net/keys/<key>`, `gcpkms://projects/.../cryptoKeys/<key>` (purpose `ENCRYPT_DECRYPT`), `hashivault://<key>` (`VAULT_SERVER_URL`, `VAULT_SERVER_TOKEN`). Switch with `pulumi stack change-secrets-provider`.
- **State files**: Pulumi Cloud "transmits and stores entire state files securely" and secrets are encrypted at rest; the page does not say the whole state file is encrypted. DIY backends (S3, Azure Blob, GCS, local) inherit the storage service's encryption.
- Pulumi ESC supports customer-managed keys (see Sources); not covered further here.

## Transport encryption

- CLI-to-Pulumi Cloud uses "a secure protocol"; the docs do not name TLS versions. Engine and providers are Go binaries using `crypto/tls`.
- Your program's language host (Node.js, Python, .NET, Java, Go) makes its own TLS calls with its own runtime; see the cli-scripting/backend language skills for each runtime's TLS stack.
- No Pulumi TLS version/group setting; the endpoint decides.

## Post-quantum status

- The secrets docs do not mention PQC (checked 2026-12-05). Go binaries offer hybrid `X25519MLKEM768` only with Go 1.24+ **and** a `go.mod` `go` line >= 1.24; language runtimes decide for program-initiated calls (Java: pending JEP 527, Candidate, unscheduled).
- Secrets-provider encryption is symmetric/KMS-wrapped; state and secrets crossing the network are the harvest-now-decrypt-later exposure. See the PQC section of `SKILL.md`.

## Actions

1. Use a cloud KMS secrets provider or the Pulumi Cloud default for production stacks; avoid `passphrase` except for local/dev.
2. Mark every credential as a secret so it is encrypted in state; never generate long-lived private keys in program code.
3. Restrict access to DIY backend buckets and enable their at-rest encryption.
4. Keep the CLI, providers and language runtimes current; check Go binaries with `go version -m` (no `tlsmlkem=0` in `DefaultGODEBUG`).

## Verification gaps

- Cipher of the default and passphrase providers and TLS versions for Pulumi Cloud: not stated on the secrets page as of 2026-12-05.
- Go toolchain of current Pulumi CLI/provider releases not fetched [UNVERIFIED].

## Sources

- https://www.pulumi.com/docs/iac/concepts/secrets/ (fetched 2026-12-05)
- https://www.pulumi.com/docs/iac/cli/commands/pulumi_stack_change-secrets-provider/ (located via search 2026-12-05, not fetched)
- https://www.pulumi.com/docs/esc/administration/customer-managed-keys/ (located via search 2026-12-05, not fetched)
