# smallstep (step-ca / step CLI) Encryption and Post-Quantum Status

> Baseline from Smallstep documentation fetched 2026-12-05, updated 2026-12-25 for 0.31. Documentation baseline, not a runtime audit: check `ca.json` and `step version` on the running CA. PQ detail lives in `pqc-security.md`.

## Storage encryption

- **CA private keys**: `ca.json` `key` points to the intermediate key on disk; `password` decrypts it at startup. Smallstep: "In production, do not store a plain text password in your `ca.json`" — use `step-ca --password-file` (and protect that file) or a KMS. `step ca init --password-file` encrypts the generated keys; the PEM encryption format is not named in the docs read.
- **KMS/HSM**: `kms.type` is one of `azurekms`, `awskms`, `cloudkms`, `pkcs11`, `yubikey` (configuration page). `step ca init` exposes `--kms azurekms` with `--kms-root` / `--kms-intermediate` URIs. Keep the root offline or in an HSM; keep the online intermediate in KMS/HSM where possible.
- **Database** (`db.type`: `badgerv2`/`badgerV1`, `bbolt`, `mysql`, `postgresql`): holds issued certificates, ACME accounts and one-time tokens. step-ca does not encrypt it; protection comes from the volume (Badger/bbolt) or the database server's own encryption (MySQL/PostgreSQL). Not stated as encrypted on the configuration page.
- **Provisioner keys**: JWK provisioner private keys are stored encrypted in `ca.json` (`--provisioner-password-file` at init).
- **Default key types**: `step ca init` (CLI 0.31.1) generates ECDSA P-384 root, intermediate and SSH keys (`--kty`/`--crv` override; earlier releases used P-256). `step certificate create` still defaults to `--kty EC` with `--crv P-256` (Ed25519 for OKP).

## Transport encryption

- step-ca serves its API, ACME, SCEP and SSH endpoints over HTTPS with Go `crypto/tls`. The `tls` block sets `cipherSuites`, `minVersion`, `maxVersion`, `renegotiation`; the documented example uses `minVersion: 1.2`, `maxVersion: 1.3`, `renegotiation: false` and ECDHE-ECDSA AES-GCM/ChaCha20 suites (defaults are not stated). Set `minVersion: 1.3` when every client supports it.
- `step` CLI clients trust the CA through the root fingerprint given at `step ca bootstrap`; verify the fingerprint out of band.
- Database links to MySQL/PostgreSQL: TLS depends on the `dataSource` DSN parameters; enable it.

## Post-quantum status

- Hybrid X25519MLKEM768 key exchange: on by default in current releases (Go 1.26+ builds). Releases built before Go 1.24 needed `GODEBUG=tlsmlkem=1`.
- ML-DSA-44/65/87 keys and certificates: supported from step-ca 0.31.0 (Go 1.27+ builds) and step CLI 0.31.1. No hybrid certificates or PQ SSH certificates. Details, verification probe and hardening: `pqc-security.md`.
- Chrome intends to distrust CAs with ECDSA P-256 keys from 2027-03-15 (Google, 2026-12-03). Relevant only if a step-ca hierarchy is (or will be) chained to browser trust; whether privately installed roots are in scope is [UNVERIFIED]. For any public-facing or browser-trusted use, create P-384 (or RSA) CA keys: `step certificate create "Root CA" root_ca.crt root_ca_key --profile root-ca --kty EC --crv P-384`.

## Actions

1. Move the intermediate key to KMS/HSM (or at least `--password-file` with tight permissions); keep the root offline.
2. Set `tls.minVersion` to 1.3 where clients allow, and verify X25519MLKEM768 negotiation on the CA port (`pqc-security.md` section 4).
3. Inspect root/intermediate key types (`step certificate inspect`), especially on CAs initialized before 0.31; replace P-256 CA keys for anything browser-facing with P-384 before 2027-03-15.
4. Encrypt the DB volume or enable TLS + at-rest encryption on the external MySQL/PostgreSQL.
5. Keep short leaf lifetimes (24h default) so classical-signature exposure stays small.

## Verification gaps

- Default `tls` values and PEM encryption format for CA keys are not stated on the pages read (2026-12-05). No FIPS statement on the configuration page.

## Sources

- https://github.com/smallstep/certificates/blob/master/CHANGELOG.md and https://github.com/smallstep/cli/blob/master/CHANGELOG.md (read 2026-12-25)
- https://smallstep.com/docs/step-ca/configuration/ (fetched 2026-12-05)
- https://smallstep.com/docs/step-cli/reference/certificate/create/ (fetched 2026-12-05)
- https://smallstep.com/docs/step-cli/reference/ca/init/ (fetched 2026-12-05)
- https://smallstep.com/blog/post-quantum-cryptography-at-smallstep/ (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google Chrome Security, 2026-12-03; fetched 2026-12-05 per `pqc-security.md`)
