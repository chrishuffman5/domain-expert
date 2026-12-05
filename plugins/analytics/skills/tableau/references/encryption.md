# Tableau Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05 (Tableau Server current help). Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Server secrets** (passwords, tokens in configuration): "encrypts secrets using 256-bit AES in GCM mode". Secrets are encrypted with a configuration encryption key, which is encrypted by a **master key in a Java keystore** (default `\ProgramData\Tableau\Tableau Server\data\tabsvc\crypto\keystores\`). Rotate with `tsm security regenerate-internal-tokens`. Restrict that folder (Run As account, NetworkService, LocalSystem, local Administrators have access).
- **Extract encryption at rest** (per site, Tableau Server): key hierarchy is a root master key (RMK) protecting master extract keys (MEKs). The RMK lives in the local KMS by default, or is protected by **AWS KMS (2019.3+) or Azure Key Vault (2021.1+)**. External KMS requires Advanced Management (no longer sold standalone since 2024-09-16; included in Tableau Enterprise / Tableau Server+). Server secrets stay in the local keystore even with an external KMS.
- The pages read name no asymmetric key wrap for stored data (symmetric AES/KMS).
- **Repository and data files** (PostgreSQL repository, file store, backups): no native encryption described on the pages read; use volume encryption.
- **Tableau Cloud:** Salesforce-operated; at-rest statement and customer-managed key options not fetched this round.

## Transport encryption

- **External HTTPS** (Gateway): recommended "for all communications" with a certificate from a trusted CA; use a TLS reverse proxy for internet-facing access. Without SSL, password exchange uses **1024-bit public/private key encryption**, which Tableau itself calls insufficient: always configure SSL.
- **Repository:** "By default, SSL is disabled for communications between server components and the repository." Enable repository SSL.
- **Data sources:** transport encryption is configured in each native/ODBC driver, not in Tableau. Bridge and live connections are separate handshakes.
- **SMTP:** TLS supported since 2019.4.
- Supported TLS versions, `ssl.protocols` defaults and the Gateway TLS library are not stated on the network security page.

## Post-quantum status

- No Tableau PQC statement found. Browser-side PQ depends on the Gateway's bundled TLS library (not documented) or a PQ-capable LB in front; Tableau Cloud's TLS is Salesforce's decision.
- Quantum-vulnerable items: the 1024-bit non-SSL password exchange (also classically weak), RSA/ECDSA TLS certificates, and Connected Apps JWT signatures if asymmetric. AES-256-GCM secrets and KMS-wrapped extract keys are symmetric.

## Actions

1. Enable SSL on the Gateway (or a PQ-capable TLS proxy) and never run without it.
2. Enable repository SSL and encrypted data-source drivers.
3. Turn on extract encryption at rest per site; use AWS KMS / Azure Key Vault where licensed.
4. Rotate master key and internal tokens (`tsm security regenerate-internal-tokens`) on a schedule.
5. Test `openssl s_client -tls1_3 -groups X25519MLKEM768` against the public endpoint before claiming PQ coverage.

## Verification gaps

- Extract encryption algorithm and default (on/off) are on a separate page not fetched (2026-12-05).
- Gateway implementation/TLS library, TLS version defaults, Tableau Cloud at-rest and CMEK not fetched.

## Sources

- https://help.tableau.com/current/server/en-us/security_secret_storage.htm (fetched 2026-12-05)
- https://help.tableau.com/current/server/en-gb/security_kms_aws.htm (fetched 2026-12-05)
- https://help.tableau.com/current/server/en-us/security_net.htm (fetched 2026-12-05)
- https://help.tableau.com/current/server-linux/en-us/security_kms_azure.htm (located via search 2026-12-05, not fetched)
- https://help.tableau.com/current/api/rest_api/en-us/REST/rest_api_ref_extract_and_encryption.htm (located via search 2026-12-05, not fetched)
