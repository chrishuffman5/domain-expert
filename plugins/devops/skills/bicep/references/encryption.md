# Bicep Encryption and Post-Quantum Status

> Baseline from vendor documentation located 2026-12-05 (Microsoft Learn search results; not fetched in this pass). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Bicep itself stores nothing encrypted: `.bicep`, `.bicepparam` and compiled ARM JSON are plaintext files in your repo, template specs or a Bicep registry (Azure Container Registry).
- **Deployment history** in Azure Resource Manager keeps parameter values and outputs. Mark secrets `@secure()` so ARM does not log or return them; never put secrets in outputs.
- Pull secrets at deploy time with a Key Vault reference (`getSecret()` on an existing vault in a module call, or `az.getSecret()` in `.bicepparam`) instead of literal values. The linter rule `secure-secrets-in-parameters` flags secret-looking parameters without `@secure()`.
- Encryption of the resources you declare is a property of each resource (Storage encryption and CMK settings, SQL TDE, Key Vault key types, disk encryption sets). Declare CMK and infrastructure encryption explicitly where required; the defaults are Microsoft-managed keys.

## Transport encryption

- Bicep CLI, Azure CLI and Azure PowerShell call the ARM endpoint over HTTPS; TLS comes from the client OS/runtime (SChannel on Windows, see the `os` plugin's `windows-server` skill; OpenSSL on Linux/macOS builds).
- Module restore from a Bicep registry (ACR) and template specs also run over HTTPS with Entra ID auth.
- Resource transport settings are your template's job: set `minimumTlsVersion` (TLS 1.2 floor), `supportsHttpsTrafficOnly: true`, `httpsOnly: true`, `minTlsVersion` per resource type, and disable public network access where possible.

## Post-quantum status

- Bicep has no PQC setting. PQ key exchange depends on the resources you deploy and the deploying client's TLS stack.
- Azure Front Door documents a TLS key exchange policy with hybrid ML-KEM (located via search; default not verified). Key Vault PQC key types not found.
- Windows deploy clients: SChannel hybrid groups are off by default.

## Actions

1. Mark every secret parameter `@secure()`, keep secrets out of outputs, and enforce the `secure-secrets-in-parameters` linter rule as an error.
2. Source secrets from Key Vault references, not pipeline variables or parameter files.
3. Set TLS 1.2+ floors (TLS 1.3 where the resource allows) and HTTPS-only flags on every resource; enforce with Azure Policy.
4. Declare CMK/infrastructure encryption for regulated data stores.
5. For PQ key exchange to clients today, front public endpoints with Azure Front Door configured for hybrid key exchange.

## Verification gaps

- Pages in Sources were located via search only on 2026-12-05 (fetch budget); re-fetch before quoting exact behaviour.
- ARM endpoint TLS versions and hybrid-group support: not checked.
- Front Door key exchange policy default: not verified.

## Sources

- https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/scenarios-secrets (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/linter-rule-secure-secrets-in-parameters (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/key-vault-parameter (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/bicep-functions-parameters-file (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (located via search 2026-12-05, not fetched)
