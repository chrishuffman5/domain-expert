# Azure Application Gateway Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running gateway and API version.

## Storage encryption

- Application Gateway holds configuration and secrets, not application data: listener certificates (uploaded PFX or referenced from Key Vault), trusted root/client CA certificates for end-to-end TLS and mTLS, and WAF policy.
- Always reference listener certificates from **Azure Key Vault** through a managed identity (secret Get, or the Key Vault Secrets User role). The gateway polls Key Vault every 4 hours and rotates on a new version, so the certificate lifecycle stays in Key Vault. Only software-protected certificates with exportable keys are supported; HSM-protected certificates are not.
- Uploaded PFX certificates are stored by the platform; the at-rest encryption scheme and any customer-managed key option for them are not stated in the pages read (see Verification gaps).
- Access and WAF logs go to Log Analytics, Storage or Event Hubs via diagnostic settings; their at-rest encryption follows the destination service, not App Gateway.

## Transport encryption

- **Client to listener**: SSL policy per gateway, listener or SSL profile. Predefined policies: `AppGwSslPolicy20170401S` (1.2), `AppGwSslPolicy20220101` and `AppGwSslPolicy20220101S` (1.2-1.3), plus CustomV2. `AppGwSslPolicy20150501` and `AppGwSslPolicy20170401` (TLS 1.0/1.1) can no longer be associated since August 2025.
- **Default depends on API version**: `AppGwSslPolicy20220101` (TLS 1.2 min, TLS 1.3) for API 2023-02-01 and later; the documented default for older API versions is the legacy `AppGwSslPolicy20150501`. The effective value is the read-only `defaultPredefinedSslPolicy`.
- **TLS 1.0/1.1 retired**: since 2025-08-31 all clients and backends must use TLS 1.2+.
- TLS 1.3 only on V2 SKUs with the 20220101 policies or CustomV2; no 0-RTT; no session ID/ticket resumption.
- **Backend (end-to-end TLS)**: prefers TLS 1.3, falls back to TLS 1.2; backend TLS version and ciphers cannot be customized. Upload the root CA for self-signed or private-CA backends.
- **mTLS**: SSL profile with trusted client CA certificates.
- Key exchange groups/curves are not configurable on any leg.

## Post-quantum status

- Application Gateway: no PQC, ML-KEM or group selection in its SSL policy documentation (updated 2026-08-18); key exchange is classical ECDHE on both legs.
- Azure Front Door Standard/Premium key exchange policy: Standard (default) offers `SecP256r1MLKEM768`, `X25519MLKEM768` plus classical curves; Custom adds `SecP384r1MLKEM1024`. Client leg only, not Front Door to origin.
- Details, exposure inventory and verification: `pqc-security.md`.

## Actions

1. Pin `AppGwSslPolicy20220101S` or CustomV2 (TLS 1.3 enabled) explicitly; never rely on the API-version default, which points to a retired legacy policy on old templates.
2. Put Azure Front Door in front for hybrid ML-KEM on internet traffic, and lock the gateway to Front Door (`X-Azure-FDID` WAF rule or Private Link origin).
3. Move every listener certificate to Key Vault (software-protected, exportable key) with versionless secret IDs for automatic rotation.
4. Keep backends private (VNet, private endpoints) because the backend leg is classical and not configurable.
5. Send diagnostic logs only to destinations with encryption at rest and CMK if required.

## Verification gaps

- At-rest encryption and CMK options for uploaded PFX certificates and gateway configuration: not stated in the SSL policy overview as of 2026-12-05.
- Whether the gateway will adopt hybrid groups automatically or via a new policy: not stated.
- GA vs preview status of the Front Door key exchange policy: not stated on the Learn page.
- Key Vault refresh interval (4 hours) is carried from this skill's SKILL.md, not re-fetched this pass.

## Sources

- https://learn.microsoft.com/azure/application-gateway/application-gateway-ssl-policy-overview (fetched 2026-12-05; updated 2026-08-18)
- https://learn.microsoft.com/en-us/azure/frontdoor/tls-key-exchange-policy (fetched 2026-12-05; updated 2026-11-04)
- https://learn.microsoft.com/azure/frontdoor/tls-policy (fetched 2026-12-05; updated 2026-11-04)
- https://azure.github.io/AppService/2026/11/09/post-quantum-tls-app-service-azure-functions.html (fetched 2026-12-04 by the earlier PQC pass)
