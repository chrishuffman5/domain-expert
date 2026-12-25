# AWS CLI Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the installed `aws --version`.

## Storage encryption

- The CLI stores no customer data except the credentials it needs, plus opt-in command history (AWS CLI data-protection page).
- `~/.aws/credentials` and `~/.aws/config` are plain INI files; the CLI does not encrypt them. AWS gives no `chmod` guidance (see `auth.md` "Secure storage"); protection is filesystem permissions plus not storing long-term keys at all.
- IAM Identity Center (SSO) and `aws login` sessions cache short-lived tokens under `~/.aws/`; the encryption of those caches is not stated on the pages read.
- `cli_history = enabled` writes full command parameters and API request/response data to `~/.aws/cli/history/history.db`. Keep it disabled on hosts that handle secrets.
- Prefer `credential_process`, IAM Identity Center, `aws login`, or instance/task roles over static keys so nothing long-lived sits on disk.

## Transport encryption

- All traffic to AWS endpoints is HTTPS/TLS by default; nothing to enable. AWS requires TLS 1.2 and recommends TLS 1.3.
- The only off-switch is `--no-verify-ssl` (disables certificate verification per command). Never use it in scripts; set `ca_bundle` / `AWS_CA_BUNDLE` for private CAs instead.
- TLS library: AWS CLI v2 installers bundle their own Python and OpenSSL. The Linux installer bundles OpenSSL 3.5.6 from v2.34.54; v2.38.5 moved "all installers" to 3.5.9 (AWS CLI changelog). On macOS, PQ needs the Homebrew-installed CLI with Homebrew OpenSSL 3.5+. A pip-installed or v1 CLI uses whatever OpenSSL its Python links (see the `python` skill).

## Post-quantum status

- AWS CLI v2.34.54+ on Linux: hybrid `X25519MLKEM768` is enabled and preferred by default.
- macOS: Homebrew CLI plus Homebrew `openssl@3` at 3.5+. Windows installer: not covered by the AWS PQ TLS guide, but the changelog says that every installer has OpenSSL 3.5.9 from v2.38.5.
- The endpoint must also offer ML-KEM (KMS, ACM, Secrets Manager do; S3 endpoints since 2025-11-19).
- AWS Tools for Windows PowerShell: AWS has no plans to support PQ TLS.

## Actions

1. Upgrade to AWS CLI v2.34.54+ on Linux hosts that call KMS, Secrets Manager, or STS; confirm with `aws --version`.
2. Remove static access keys from `~/.aws/credentials`; use IAM Identity Center, `aws login`, roles, or `credential_process`.
3. Keep `cli_history` disabled where commands carry secrets; never ship `--no-verify-ssl`.
4. On macOS, install via Homebrew and confirm `brew list | grep openssl` shows 3.5+.
5. Keep signing and envelope keys in KMS so algorithm migration happens server-side.

## Verification gaps

- Windows and macOS installers carry OpenSSL 3.5.9 from v2.38.5 (changelog), but a hybrid handshake from them was not tested [UNVERIFIED].
- Encryption of the SSO / `aws login` token cache: not stated on the pages read.

## Sources

- https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (fetched 2026-12-05)
- https://github.com/aws/aws-cli/blob/v2/CHANGELOG.rst (read 2026-12-25)
- https://docs.aws.amazon.com/cli/latest/userguide/data-protection.html (fetched 2026-12-05)
- https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-files.html (cited in `auth.md`, fetched 2026-08-08)
