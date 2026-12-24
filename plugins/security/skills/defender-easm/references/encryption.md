# Microsoft Defender EASM Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your resource. EASM matters for crypto twice: how it protects its own data, and what it can tell you about your external certificates.

## Storage encryption

- **Two kinds of data:** the underlying internet data is global data owned by Microsoft; labels and other customer-applied data are customer data, stored in the Azure region you select for the EASM resource.
- **Retention:** after resource deletion, customer data is kept 75 days (resource not restorable), then permanently deleted. When an organization stops being a customer, all its data, including offline backups, is deleted within 180 days.
- **Encryption at rest:** the EASM overview does not state an algorithm, key hierarchy or customer-managed key option as of 2026-12-05.
- **Data you export** (Log Analytics / Data Explorer connections, API pulls) inherits the destination's encryption: see `defender-cloud` for Log Analytics MMK/CMK.

## Transport encryption

- **Control plane:** ARM (`management.azure.com`) over HTTPS with Entra ID tokens.
- **Data plane API:** `https://<region>.easm.defender.microsoft.com` with token scope `https://easm.defender.microsoft.com/.default`.
- TLS versions and groups for these endpoints are not stated in EASM documentation read.
- No cross-tenant access (including Azure Lighthouse): authenticate directly in the resource's tenant.

## What EASM reports about your crypto

- **SSL certificate assets:** certificate key algorithm, certificate key size, signature algorithm OID, self-signed flag, expiry and validation level. Inventory filters: `Cert Key Algorithm` (e.g. `RSA`), `Cert Key Size`, `Cert Signature Algorithm` (e.g. `SHA256withRSA`), `Cert Signature Algorithm Oid`, `Self Signed`, `Cert Expiration`.
- The asset details page lists an "SSL version" field, described as the version the certificate was registered under. It is not the protocol version a server negotiates.
- **Not reported:** negotiated TLS protocol versions, cipher suites, or key-exchange groups. EASM cannot show whether a host offers hybrid ML-KEM.

## Post-quantum status

- No EASM insight, field or query for post-quantum key exchange or ML-DSA certificates as of 2026-12-05.
- Use certificate key-algorithm filters for the classical-signature inventory (RSA/ECDSA); probe key exchange yourself.

## Actions

1. Build saved inventory filters on `Cert Key Algorithm`, `Cert Key Size` and `Cert Signature Algorithm` to list every external RSA/ECDSA certificate, small key and SHA-1 signature.
2. Probe priority hosts directly: `openssl s_client -connect host:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+).
3. Pick the EASM resource region to match residency rules before discovery runs; it holds your labels and customer data.
4. Restrict EASM data-plane access with Entra RBAC in the owning tenant, and export only what downstream tools need.

## Verification gaps

- At-rest encryption algorithm and CMK for EASM customer data: not stated on the overview page as of 2026-12-05.
- TLS versions and groups for EASM API endpoints: not stated in pages read.

## Sources

- https://learn.microsoft.com/en-us/azure/external-attack-surface-management/overview (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/external-attack-surface-management/understanding-asset-details (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/external-attack-surface-management/ssl-certificate-asset-filters (fetched 2026-12-05)
