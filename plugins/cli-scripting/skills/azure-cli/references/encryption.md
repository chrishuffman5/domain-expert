# Azure CLI Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against `az --version`.

## Storage encryption

- Azure CLI 2.30.0+ uses MSAL. The MSAL token cache and service principal entries are saved as **encrypted files on Windows** and **plaintext files on Linux and macOS** (Learn, MSAL-based Azure CLI).
- The legacy ADAL `~/.azure/accessTokens.json` is no longer generated; delete stale copies from old installs.
- The 2.94.1 source shows the mechanism: Windows uses the Data Protection API (DPAPI). `az config set core.encrypt_token_cache=true` turns on encryption elsewhere, through libsecret on Linux and Keychain on macOS. The source marks the setting experimental, and headless Linux often has no libsecret keyring, so test it before relying on it.
- Service principal secrets passed to `az login --service-principal` end up in that cache: on Linux build agents, treat `~/.azure/` as a secret store (restrictive permissions, ephemeral agents, `az logout` at job end).
- Prefer managed identity (`az login --identity`) or workload identity federation so no client secret is cached.

## Transport encryption

- `az` is a Python application; every call to Azure Resource Manager and data-plane endpoints is HTTPS through the bundled Python's `ssl` module and its OpenSSL.
- The bundled Python and OpenSSL versions per platform (Windows MSI, macOS, Linux packages) are not published on the pages read; check them in the installed CLI (see Actions).
- Minimum TLS is set by the endpoint (for example, the Azure Storage minimum TLS setting), not by `az`.

## Post-quantum status

- No Microsoft statement on PQ TLS for Azure CLI was found as of 2026-12-05.
- Hybrid `X25519MLKEM768` is only possible when the bundled OpenSSL is 3.5+ **and** the Azure endpoint offers ML-KEM; neither is documented for `az`.
- See the `python` skill for how the Python `ssl` module inherits OpenSSL groups.

## Actions

1. Replace client-secret logins with managed identity or federated credentials; nothing long-lived then sits in the plaintext Linux/macOS cache.
2. On shared Linux/macOS hosts, lock down `~/.azure/` (or set `AZURE_CONFIG_DIR` to a per-job temp dir) and run `az logout` after automation.
3. Never log `--debug` output or pass secrets as arguments; both leak into logs and shell history.
4. Keep `az` current (`az upgrade`) and record the bundled OpenSSL during audits (the Python interpreter inside the install reports `ssl.OPENSSL_VERSION`).

## Verification gaps

- Bundled Python/OpenSSL version of the Windows MSI and Linux packages: not found in Learn [UNVERIFIED].
- Azure CLI PQ TLS roadmap: none found.

## Sources

- https://github.com/Azure/azure-cli (2.94.1 source: token cache encryption, read 2026-12-25)
- https://learn.microsoft.com/en-us/cli/azure/msal-based-azure-cli?view=azure-cli-latest (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/cli/azure/install-azure-cli-windows?view=azure-cli-latest (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/storage/common/transport-layer-security-configure-minimum-version (located via search 2026-12-05, not fetched)
