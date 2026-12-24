# Doppler Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your workplace and CLI version.

Read this for: how Doppler stores secrets, the TLS path from clients to Doppler, EKM, and the CLI's local fallback.

## Storage encryption

- **Default on.** Secrets are encrypted with AES-GCM (random IV) under the workplace's unique 256-bit key. All workplace keys are encrypted by an HSM-backed key in GCP KMS (KEK in KMS).
- A tokenization service gets the workplace key only for the life of a request; it is "never persisted outside of application memory". Web servers and databases hold only opaque tokens.
- **Enterprise Key Management (EKM):** the workplace key is additionally encrypted with your cloud provider's KMS key (AWS and GCP EKM pages). Revoking that key cuts off Doppler's ability to decrypt.
- Backups: GCP Automated Backups; their encryption is not stated separately. Audit log is immutable; its encryption is not stated.
- Hosting: private VPCs in GCP `us-central1`, with separate failover infrastructure.
- **CLI local state:** the CLI keeps "a local, encrypted backup" of fetched secrets for API outages (refreshed on each successful fetch); the auth token goes to the OS keychain (macOS, Windows, Linux), not disk. The fallback cipher is not named.

## Transport encryption

- Clients (dashboard, API, CLI, operator) reach Doppler through Cloudflare: minimum TLS 1.2, HSTS (1 year, preloaded), SSL mode "Full (strict)".
- Cloudflare to origin: proxied over TLS 1.2/1.3 to GCP.
- CLI: Go `crypto/tls` with `MinVersion` TLS 1.2 and Go's default groups. `--no-verify-tls` / `verify-tls=false` disables certificate checks: debugging only.
- Outbound: native sync integrations and EKM KMS calls run over TLS from Doppler's stack; versions not stated.

## Post-quantum status

- Doppler publishes no PQC statement (fact sheet re-checked 2026-12-05). At-rest AES-256-GCM is not quantum-exposed.
- Client leg: Cloudflare offers hybrid `X25519MLKEM768` on TLS 1.3; the Go-based CLI/operator offer it by default (Go 1.24+ with `go` line >= 1.24). Origin hop and outbound sync legs: PQ group not documented.
- Full inventory, inherited status and commands: `pqc-security.md`.

## Actions

1. Run current CLI/operator builds and PQ-capable runtimes (OpenSSL 3.5+, Go 1.24+) for direct API calls; never set `GODEBUG=tlsmlkem=0`.
2. Never use `--no-verify-tls` outside short debugging; a TLS-inspecting proxy in the path replaces Doppler's TLS with its own.
3. Enable EKM where you need a revocable customer-held KEK; keep the KMS key symmetric.
4. Prefer `doppler run` over `secrets download` to files; protect hosts holding the CLI's encrypted fallback.
5. Keep service tokens short-lived and scoped; rotate secret values.

## Verification gaps

- CLI fallback encryption algorithm and key source: not stated in the security fact sheet as of 2026-12-05.
- Backup and audit-log encryption, outbound sync TLS versions, origin PQ group: not stated as of 2026-12-05.

## Sources

- https://docs.doppler.com/docs/security-fact-sheet (fetched 2026-12-05)
- https://docs.doppler.com/docs/enterprise-key-management (located via search 2026-12-04, not fetched)
- https://github.com/DopplerHQ/cli/blob/master/pkg/http/http.go (fetched 2026-12-04)
- https://developers.cloudflare.com/ssl/post-quantum-cryptography/ (Cloudflare edge PQ; fetched 2026-12-04)
- https://go.dev/doc/godebug (Go `tlsmlkem`; fetched 2026-12-04)
