# Azure Application Gateway Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Application Gateway is a managed TLS terminator: the key exchange it offers is fixed by Microsoft's platform and the selected SSL policy. Customers cannot load a TLS library or set group lists. **No PQC support or roadmap was found in Application Gateway documentation as of 2026-12-04.** Azure Front Door (Standard/Premium) does offer hybrid ML-KEM, so it is the documented way to put PQ key exchange in front of an Application Gateway today.

## Quantum exposure inventory

| Use of public-key crypto | App Gateway feature | Quantum risk | Urgency |
|---|---|---|---|
| Client-facing TLS (HTTPS listeners, incl. WAF inspection) | SSL policy on listener / SSL profile | ECDHE key exchange: harvest-now-decrypt-later (HNDL) | **Urgent** |
| End-to-end TLS to backend pools | Backend settings (HTTPS) + trusted root certs | HNDL on the backend leg | **Urgent** if backends are outside the VNet / cross-region |
| Listener certificates from Key Vault | Key Vault integration, managed identity | RSA/ECDSA forgery later | Lower; follows CA roadmap |
| mTLS client authentication | SSL profile with trusted client CA | Client identity forgery later; private CA roots long-lived | Lower |
| Backend certificate validation | Trusted root certificates | Backend identity forgery later | Lower |
| Front Door / Traffic Manager in front | Front Door TLS key exchange policy | HNDL on client leg (PQ available) and Front Door-to-origin leg | Urgent |

## Vendor PQC status

- **Application Gateway**: the SSL policy overview (updated 2026-08-18) lists predefined policies `AppGwSslPolicy20150501`, `AppGwSslPolicy20170401`, `AppGwSslPolicy20170401S`, `AppGwSslPolicy20220101`, `AppGwSslPolicy20220101S` and CustomV2, with ECDHE cipher suites; it does not mention post-quantum, ML-KEM, or key exchange group selection. No PQC support or roadmap found in vendor documentation as of 2026-12-04.
- **Azure Front Door Standard/Premium** -- TLS key exchange policy (docs dated 2026-11-09/12; announced as generally available in Azure message AZ577668):
  - **Standard** (default for new and existing profiles, and always for default `*.azurefd.net` domains): `SecP256r1MLKEM768`, `X25519MLKEM768`, `prime256v1`, `secp384r1`, `secp521r1`.
  - **Enhanced**: `SecP256r1MLKEM768`, `prime256v1`, `secp384r1`, `secp521r1` (no X25519-based groups).
  - **Custom**: choose from `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`, `X25519MLKEM768`, `prime256v1`, `secp384r1`, `secp521r1`, `X25519`.
  - Applies to the client-to-Front Door connection only; Front Door-to-origin is a separate TLS connection not configured by this policy, and origin-side PQ support is not stated.
- **Azure App Service / Functions** (often an App Gateway backend): opportunistic, platform-managed `X25519MLKEM768` for inbound TLS rolling out from late 2026; no customer setting; front-end-to-worker end-to-end TLS out of scope initially. [Azure App Service blog, 2026-11-09]
- **PQC certificates**: Key Vault / App Gateway listener certificates are RSA/ECDSA; no ML-DSA support documented. [UNVERIFIED]
- Whether the App Gateway v2 platform will adopt hybrid groups automatically (as App Service does) or via a new predefined policy: [UNVERIFIED: no statement found].

## Configuration

### App Gateway today (classical, hardened)

```bash
# Strongest predefined policy: TLS 1.2+ with TLS 1.3, no CBC suites
az network application-gateway ssl-policy set -g RG --gateway-name AGW \
  --policy-type Predefined --name AppGwSslPolicy20220101S

# Or CustomV2 with TLS 1.3 minimum where all clients support it
az network application-gateway ssl-policy set -g RG --gateway-name AGW \
  --policy-type CustomV2 --min-protocol-version TLSv1_3
```

### Getting PQ key exchange on the client leg: Front Door in front

```
Client --[TLS 1.3, X25519MLKEM768]--> Front Door (Standard/Premium)
       --[TLS, classical today]--> Application Gateway (WAF) --> backends
```

- Use the Front Door **Standard** key exchange policy (default) for broad compatibility, or **Custom** including `SecP384r1MLKEM1024` for CNSA 2.0-oriented endpoints. Always keep at least one classical group so TLS 1.2 clients still connect.
- Lock App Gateway to Front Door only (`X-Azure-FDID` header check in WAF custom rule / Private Link origin) so clients cannot bypass the PQ edge.
- The Front Door-to-App Gateway leg stays classical: keep it on Private Link where possible (Premium) to reduce interception exposure.

### Backend leg

App Gateway-to-backend key exchange is also platform-decided; no group setting exists. Keep backends in the VNet / private endpoints so the classical leg does not cross untrusted networks.

## Verification

```bash
# Through Front Door (expects X25519MLKEM768)
openssl s_client -groups X25519MLKEM768 -tls1_3 -connect www.example.com:443 -servername www.example.com </dev/null 2>/dev/null | grep -i group

# Directly against App Gateway (expect a classical group today; useful regression check)
openssl s_client -tls1_3 -connect agw-public-ip:443 -servername www.example.com </dev/null 2>/dev/null | grep -i group
```

- App Gateway access logs record `sslProtocol` and `sslCipher` but no key exchange group field was found [UNVERIFIED]; use client-side tests or packet capture.

## Interim hardening

- Use `AppGwSslPolicy20220101S` or CustomV2 with TLS 1.3 minimum; prefer AES-256-GCM suites.
- Front with Azure Front Door for PQ key exchange on internet traffic.
- Keep end-to-end TLS backends private (VNet, Private Link, private endpoints).
- Use Key Vault versionless secret IDs for automatic certificate rotation, keeping certificates short-lived for crypto agility.
- Track Azure Updates for an App Gateway PQ policy; re-test with the commands above after each platform change.

## Gaps and roadmap

- App Gateway: no PQC support or roadmap documented.
- Front Door to origin: PQ key exchange not documented.
- No ML-DSA certificate support on Azure TLS terminators documented. [UNVERIFIED]

## Sources

- https://learn.microsoft.com/azure/application-gateway/application-gateway-ssl-policy-overview (fetched 2026-12-04)
- https://docs.azure.cn/en-us/frontdoor/tls-key-exchange-policy (fetched 2026-12-04; Azure Front Door TLS key exchange policy)
- https://mc.merill.net/message/AZ577668 (secondary mirror of Azure message center "Generally Available: Azure Front Door TLS key exchange policy with post-quantum support"; located 2026-12-04 via search)
- https://azure.github.io/AppService/2026/11/09/post-quantum-tls-app-service-azure-functions.html (fetched 2026-12-04)
- https://learn.microsoft.com/azure/application-gateway/application-gateway-configure-ssl-policy-powershell (located 2026-12-04 via search)
- https://www.rfc-editor.org/rfc/rfc10024 (located 2026-12-04 via search) - IETF RFC 10024
