# Azure DevOps Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Service data (Azure DevOps Services)**: Azure SQL data, backups and transaction logs use transparent data encryption; data in Azure Blob Storage uses service-side encryption. On by default, Microsoft-managed. The data protection page names no algorithm and no customer-managed key (BYOK) option.
- **PATs**: only an HMAC-SHA256 hash is stored, keyed with a 64-byte key held in Key Vault; the raw 32-byte token is never stored. SSH public keys are likewise stored as an HMAC-SHA256 hash. OAuth credentials are self-describing JWTs validated with a Key Vault certificate, not stored.
- **Secret variables, variable groups, secure files, service connection credentials**: masked and access-controlled, but their at-rest encryption scheme is not described on the pages read. Prefer Key Vault-linked variable groups so the secret of record stays in Key Vault.
- **Artifacts, caches, pipeline logs**: stored in the service (Blob Storage encryption above). Self-hosted agents keep work folders, caches and downloaded secure files on the agent disk; encrypt that disk yourself.
- Azure DevOps Server (on-premises): at rest depends on your SQL Server TDE and disk encryption; see the `database` plugin's `sql-server` skill.

## Transport encryption

- Client, browser, REST API and Git over HTTPS to `dev.azure.com`: HTTPS only. Specific TLS versions are not stated on the security pages read.
- Git over SSH: the client's OpenSSH (or the agent's) to the Azure Repos SSH endpoint.
- Agents (Microsoft-hosted and self-hosted) make outbound HTTPS connections to the service; their TLS comes from the agent OS: SChannel on Windows (see the `os` plugin's `windows-server` skill), OpenSSL on Linux.
- Service connections: prefer workload identity federation (app registration or managed identity) over client secrets; scope Azure Resource Manager connections to specific resource groups and avoid classic connections.
- Microsoft-hosted macOS agent data is transferred to a GitHub datacenter in the United States.

## Post-quantum status

- No Azure DevOps PQC statement found as of 2026-12-05.
- Key exchange is decided by the agent: Linux agents need OpenSSL 3.5+ for `X25519MLKEM768`; Windows SChannel hybrid groups are off by default; SSH steps follow the agent's OpenSSH (10.0+ defaults to `mlkem768x25519-sha256`). Whether the `dev.azure.com` endpoints accept hybrid groups is not stated.
- Azure Front Door has a TLS key exchange policy with hybrid ML-KEM for deployed apps (page located via search; default not verified).

## Actions

1. Replace secret-based service connections with workload identity federation; replace PATs with Microsoft Entra tokens.
2. Link variable groups to Key Vault instead of storing long-lived secret variables in the service.
3. Encrypt self-hosted agent disks and clean work folders; run agents on OpenSSL 3.5+ / OpenSSH 10+ images.
4. Scope ARM service connections to resource groups; restrict pipeline permissions on secure files and connections.
5. Rotate anything stored in the service (secrets, SSH service-connection keys) on a schedule; treat captured traffic as harvest-now-decrypt-later.

## Verification gaps

- TLS versions accepted by `dev.azure.com`, at-rest encryption algorithm, and CMK availability: not stated in the data protection page as of 2026-12-05.
- Encryption of secret variables, secure files and service connection credentials at rest: not stated on the pages read.

## Sources

- https://learn.microsoft.com/en-us/azure/devops/organizations/security/data-protection?view=azure-devops (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/devops/organizations/security/security-overview?view=azure-devops (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/devops/pipelines/security/secrets?view=azure-devops (located via link 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (located via search 2026-12-05, not fetched)
- https://techcommunity.microsoft.com/blog/post-quantum-crypto-tech-blog/azure-front-door-now-supports-post-quantum-resilient-hybrid-tls-1-3/4571081 (located via search 2026-12-05, not fetched)
