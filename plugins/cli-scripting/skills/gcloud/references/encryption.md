# gcloud Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24. Documentation baseline, not a runtime audit: verify against `gcloud version`.

## Storage encryption
> Source: https://docs.cloud.google.com/sdk/docs/authenticate ; https://docs.cloud.google.com/sdk/docs/proxy-settings

**gcloud's own state on disk.** Everything sits in the config directory: `~/.config/gcloud`, `%APPDATA%\gcloud`, or `$CLOUDSDK_CONFIG`.

- It holds `credentials.db`, `access_tokens.db`, `legacy_credentials/` and `application_default_credentials.json`, plus configurations and logs (file names from the SDK 594.0.0 source).
- Google states that anyone with file system access can use the credentials, and documents no encryption of this store. Treat the directory as a plaintext secret.
- `proxy/password` set through `gcloud config set` is written to the config file. Use `CLOUDSDK_PROXY_PASSWORD`.
- Federation credential configurations contain no private key. Service account JSON keys do, and they do not expire by default.

> Source: https://docs.cloud.google.com/docs/security/encryption/default-encryption

**Data at rest in Google Cloud.** AES-256 by default (some Persistent Disks from before 2015 and legacy HDDs use AES-128). Each chunk has a data key, wrapped by a per-service key-encryption key in Google's Keystore, which is protected in turn by the Root Keystore. Google manages the keys unless you choose customer-managed keys (CMEK) in Cloud KMS.

> Source: `gcloud help` for each command (SDK 594.0.0)

CMEK flag names are not consistent across services:

| Command | Flag |
|---|---|
| `storage buckets create`, `buckets update` | `--default-encryption-key` |
| `storage cp`, `rsync` | `--encryption-key` (CMEK or CSEK), `--decryption-keys` |
| `secrets create` | `--kms-key-name`, or `--regional-kms-key-name` for regional secrets |
| `artifacts repositories create`, `functions deploy` | `--kms-key` |
| `run deploy` | `--key` |
| `compute instances create`, `compute disks create` | `--boot-disk-kms-key`, `--kms-key` |
| `sql instances create` | `--disk-encryption-key` |
| `container clusters create` | `--database-encryption-key` (secrets), `--boot-disk-kms-key` |
| `pubsub topics create` | `--topic-encryption-key` |

- `storage buckets create --encryption-enforcement-file=FILE` restricts which of GMEK, CMEK and CSEK new objects may use. Use it to enforce CMEK rather than relying on each uploader.
- `storage objects update --clear-encryption-key` removes a CSEK or CMEK and falls back to the bucket default or a Google-managed key.
- `compute --csek-key-file` is deprecated. Use CMEK.

## Transport encryption
> Source: https://docs.cloud.google.com/docs/security/encryption-in-transit

- Calls to Google APIs end at the Google Front End over TLS or QUIC with forward secrecy. It negotiates modern protocols and still falls back for old clients.
- Traffic to a VM's external IP is not encrypted automatically. Use `compute ssh --tunnel-through-iap` or your own TLS.

> Source: https://docs.cloud.google.com/sdk/docs/release-notes

- gcloud is a Python application, so its TLS comes from the OpenSSL in the bundled Python: 3.5.9 since 589.0.0 on Linux and Windows, and 3.5.10 in 595.0.0 on Linux.

> Source: https://docs.cloud.google.com/sdk/docs/proxy-settings

- Behind an inspecting proxy, set `core/custom_ca_certs_file`. The proxy ends the TLS session, so its settings decide the protection to that point.

> Source: `gcloud help` (SDK 594.0.0)

| Setting | Default | Set |
|---|---|---|
| `functions deploy --security-level` | `secure-always` | keep it |
| `sql instances create --ssl-mode` | not stated in help | `ENCRYPTED_ONLY`, or `TRUSTED_CLIENT_CERTIFICATE_REQUIRED` for mTLS |
| `sql connect --skip-ssl` | off | never use it |
| `compute ssl-policies create --min-tls-version` | `1.0`, profile `COMPATIBLE` | `1.2` or higher with `MODERN` or `RESTRICTED` |
| `compute ssh` host key checking | `no` on first connection | `--strict-host-key-checking=yes` when the key is known |

For device-bound mTLS (context-aware access), run `gcloud components install enterprise-certificate-proxy`, configure it, then `gcloud config set context_aware/use_client_certificate True` (`gcloud help topic client-certificate`).

## Post-quantum status
> Source: https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap

- Google reports that Google Cloud API endpoints now offer quantum-safe key exchange (hybrid ML-KEM, FIPS 203). Clients must support it to benefit.
- The same roadmap lists the Cloud SDK and gcloud CLI, the BigQuery CLI and OS Login under 2026/2027. gcloud's release notes contain no statement that it negotiates hybrid TLS. **Do not claim that it does.** OpenSSL 3.5.x in the bundle is not vendor confirmation.
- Full readiness target: 2029, with store-now-decrypt-later mitigation by the end of 2027.

> Source: https://docs.cloud.google.com/docs/security/encryption/default-encryption

- Google states that AES with 128-bit or longer keys remains quantum resistant, so default at-rest encryption needs no change.

> Source: `gcloud help compute ssl-policies update`, `gcloud help kms keys create` (SDK 594.0.0)

gcloud can configure PQC in other services:

```bash
# Load balancer front end: DEFAULT, DEFERRED or ENABLED
gcloud compute ssl-policies update my-policy --global --post-quantum-key-exchange=ENABLED

# Cloud KMS signing key (ML-DSA) and key-encapsulation key (ML-KEM)
gcloud kms keys create fw-signing --keyring=app --location="$REGION" \
  --purpose=asymmetric-signing --default-algorithm=pq-sign-ml-dsa-65
gcloud kms keys create kem --keyring=app --location="$REGION" \
  --purpose=key-encapsulation --default-algorithm=ml-kem-768
```

`DEFAULT` follows Google's load balancer rollout, so set `ENABLED` when you need a definite answer.

## Actions
> Source: https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys ; https://docs.cloud.google.com/sdk/docs/authenticate

1. Remove service account keys. Use federation, impersonation or attached accounts, and enforce it with `iam.disableServiceAccountKeyCreation` and `iam.disableServiceAccountKeyUpload`.
2. Protect the config directory: owner-only permissions, disk encryption, a throwaway `CLOUDSDK_CONFIG` in CI, and `gcloud auth revoke` when finished.
3. Never store personal credentials on shared automation hosts, and keep workforce login config files read-only.
4. Update regularly. The OpenSSL and Python in gcloud change only with a release.
5. Set explicit SSL policies on load balancers (minimum TLS and post-quantum key exchange).
6. Re-check the release notes for a gcloud PQC statement before making any quantum-safety claim.

## Verification gaps
> Source: pages listed below, as of 2026-12-24

- Whether local credential files are encrypted: not stated.
- Minimum TLS version enforced by gcloud: not stated.
- Whether gcloud negotiates ML-KEM today: not stated.
- OpenSSL version on macOS: not stated.

## Sources

- https://docs.cloud.google.com/sdk/docs/authenticate
- https://docs.cloud.google.com/sdk/docs/proxy-settings
- https://docs.cloud.google.com/sdk/docs/release-notes
- https://docs.cloud.google.com/docs/security/encryption/default-encryption
- https://docs.cloud.google.com/docs/security/encryption-in-transit
- https://docs.cloud.google.com/iam/docs/best-practices-for-managing-service-account-keys
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap
- `gcloud help`, Google Cloud SDK 594.0.0

Fetched: 2026-12-24
