# Microsoft Sentinel Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (shared with the `defender-cloud` skill, which fetched the Log Analytics and SChannel pages). Documentation baseline, not a runtime audit: verify against your workspace and cluster.

## Storage encryption

- **Sentinel data lives in Log Analytics workspaces:** all data and saved queries are encrypted at rest with Microsoft-managed keys, the same way as Azure Storage encryption.
- **Customer-managed keys:** only on Log Analytics **dedicated clusters** (commitment tier of at least 100 GB/day). The key sits in Azure Key Vault or Managed HSM, same region and tenant, with soft delete and purge protection.
- **Double encryption:** automatic for clusters created since October 2020 in supported regions; cannot be changed after cluster creation (check `isDoubleEncryptionEnabled`).
- Sentinel-specific CMK onboarding order (link the workspace to the CMK cluster before enabling Sentinel) is not confirmed this round [UNVERIFIED].
- **Automation:** Logic Apps playbooks store connection secrets in Azure; prefer managed identities.

## Transport encryption

- **Ingestion APIs and portal:** Azure endpoints over TLS; minimum version for Azure Monitor ingestion not re-read this round [UNVERIFIED].
- **Azure Monitor Agent:** TLS from the host stack (SChannel on Windows, OpenSSL on Linux).
- **Syslog/CEF:** devices send syslog to a Linux forwarder (rsyslog/syslog-ng + AMA). That hop is plain syslog unless you configure TLS syslog on the forwarder; the AMA-to-Azure leg is TLS.
- **Codeless/API connectors** pull from third-party APIs over each provider's TLS.

## Post-quantum status

- No Sentinel-specific PQC setting as of 2026-12-05; transport follows Azure endpoints and agent TLS stacks.
- Windows SChannel ML-KEM hybrid groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are TLS 1.3 only and disabled by default; Server 2025 needs build 29550+ (see `defender-cloud`).
- Sentinel's PQ role is detection: the TLS-telemetry readiness workbook in SKILL.md.

## Actions

1. For regulated data, put Sentinel workspaces on a dedicated cluster with a CMK in Key Vault Premium or Managed HSM, and confirm double encryption.
2. Configure TLS syslog between network devices and the forwarder where devices support it; isolate forwarders where they do not.
3. Use managed identities for connectors and playbooks instead of client secrets.
4. Pin the workspace region to your residency requirement before onboarding.
5. Enable SChannel ML-KEM groups on Windows hosts running AMA once builds support it, and test before rollout.

## Verification gaps

- Sentinel-specific CMK procedure and Azure Monitor ingestion TLS minimum: not fetched this round (fetch budget) as of 2026-12-05.

## Sources

- https://learn.microsoft.com/en-us/azure/azure-monitor/logs/customer-managed-keys (fetched 2026-12-05 by the `defender-cloud` batch)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05 by the `defender-cloud` batch)
