# MinIO / AIStor Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. The docs read live under docs.min.io/community but describe AIStor behaviour; check the edition you run.

## Storage encryption

- **SSE is off until a key manager is configured** (exactly one): MinIO KMS (formerly AIStor Key Manager; recommended for AIStor), KES (legacy; brokers to Vault, AWS KMS, Azure Key Vault, GCP KMS, Entrust and others), or a static key (testing only).
- Modes: **SSE-KMS** (recommended; per-bucket default key, client may override per write), **SSE-S3** (one deployment-wide key), **SSE-C** (client supplies the key in request headers; requires TLS; no bucket default).
- Envelope encryption: the master key never leaves the key manager in plaintext; each object gets a unique data key derived from a master key, and only the encrypted data key is stored in object metadata. Bucket default encryption applies SSE-KMS/SSE-S3 automatically.
- **Backend encryption:** enabling SSE also encrypts IAM data, configuration and other internal state with the default master key. It cannot be disabled afterwards, and the server needs the key manager to start.
- Object cipher (AES-256-GCM or ChaCha20-Poly1305 in the DARE format, per the PQC file) is not named on the docs page read [UNVERIFIED in docs]. Data-key sealing is symmetric when the KMS key is symmetric; check that the external KMS key is not an RSA wrapping key (quantum-vulnerable).

## Transport encryption

- **TLS needs certificates:** without them MinIO serves plain HTTP [UNVERIFIED in docs]. PEM `public.crt` + `private.key` in `$HOME/.minio/certs` or `--certs-dir`; SNI subdirectories per hostname; hot reload, full rescan on SIGHUP. PFX unsupported; encrypted keys need `MINIO_CERT_PASSWD` (PKCS#1). TLS must be configured before SSE.
- Versions: TLS 1.2+, TLS 1.3 recommended. TLS 1.2 suites are ECDHE with ECDSA/RSA and AES-GCM or ChaCha20-Poly1305. `MINIO_API_SECURE_CIPHERS=off` re-enables CBC and static-RSA suites: never set it. FIPS mode allows AES-GCM suites only.
- Certificate keys: ECDSA P-256/P-384/P-521, Ed25519, RSA 2048-4096.
- Internode: every node needs a direct TLS connection to every other node; a reverse proxy between nodes can break it. Same Go `crypto/tls` stack for KES, replication targets and outbound notifications.
- Key exchange groups are not documented; source pins `CurvePreferences` (see Post-quantum status). Client certificates are used for KES mTLS and STS `AssumeRoleWithCertificate`.

## Post-quantum status

- Inherits Go `crypto/tls`, but MinIO pins `CurvePreferences`: from `RELEASE.2025-07-23T15-54-02Z` the list starts with `X25519MLKEM768`; earlier releases pin a classical list. go.mod `go 1.24.0`. KES does not pin curves and gets the Go 1.24 default. Community edition unmaintained since 2026-02, repository archived 2026-04-25; AIStor has no PQC documentation. Details: `pqc-security.md`.

## Actions

1. Configure TLS on every node before anything else; never run internode or replication traffic in plaintext.
2. Run `RELEASE.2025-07-23T15-54-02Z` or later (or AIStor) and verify with `openssl s_client -groups X25519MLKEM768`.
3. Use SSE-KMS through MinIO KMS or KES with a symmetric KMS master key; avoid SSE-C.
4. Never set `MINIO_API_SECURE_CIPHERS=off` or `GODEBUG=tlsmlkem=0`.
5. Back up key-manager access: backend encryption makes the server unbootable without it.

## Verification gaps

- Object cipher, default-on state of TLS, and the TLS group list are not stated in the docs read (2026-12-05); group list is from source.

## Sources

- MinIO docs, Data Encryption (SSE): https://docs.min.io/community/minio-object-store/operations/server-side-encryption.html (fetched 2026-12-05)
- MinIO docs, Enable Network Encryption (TLS): https://docs.min.io/community/minio-object-store/operations/network-encryption.html (fetched 2026-12-05)
- MinIO docs, Server Side Encryption with KES: https://docs.min.io/community/minio-object-store/operations/server-side-encryption/configure-minio-kes.html (located via search 2026-12-05, not fetched)
- MinIO source, `internal/crypto/crypto.go` (`TLSCurveIDs`): https://github.com/minio/minio/blob/master/internal/crypto/crypto.go (checked 2026-12-05 by the PQC pass)
- KES source, `internal/fips/api.go`: https://github.com/minio/kes/blob/master/internal/fips/api.go (checked 2026-12-05 by the PQC pass)
- Go 1.24 release notes: https://go.dev/doc/go1.24 (not fetched; sibling verification)
