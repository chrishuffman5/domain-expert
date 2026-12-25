# ThousandEyes Encryption and Post-Quantum Status

> Baseline from ThousandEyes documentation located/fetched 2026-12-05. Documentation baseline, not a runtime audit. The vendor-side controls (SaaS at-rest encryption, platform TLS) were not confirmed in this pass; treat this file as a gap list to close with Cisco.

## Storage encryption

- ThousandEyes is SaaS (Cisco): test results, path data, alerts and account data live in the ThousandEyes platform. The vendor's at-rest encryption algorithm and any customer-managed key (BYOK/HYOK) option were not stated in the pages reached on 2026-12-05.
- Enterprise Agents (appliance, container, Linux package) hold an account token and local configuration on the host; protect the host disk and the token as a secret.
- Transaction-test scripts can carry credentials; keep secrets out of inline script text (the platform's secret-handling options were not checked in this pass).

## Transport encryption

- **Portal and API** (`https://api.thousandeyes.com/v7/`): HTTPS with bearer tokens (OAuth2 or API Keys, which expire after 180 days); Basic Authentication tokens are supported only until March 31, 2027. Tokens are protected only by TLS.
- **Agent to platform**: outbound TLS from Enterprise/Endpoint Agents to ThousandEyes collectors; agents can use a proxy. Minimum TLS version and groups are not stated in the pages reached.
- **Appliance local access**: ThousandEyes documents securing access to its virtual/physical appliances (Secure Access page located via search, not fetched).
- **Tests**: HTTP Server and transaction tests measure TLS handshake time and can open raw TLS (`net.connectTls()` in transaction scripts) but document no option to set or report key-exchange groups.

## Post-quantum status

- As of December 2026 the changelog announces hybrid post-quantum cipher suites rolling out from January 2027, with general availability across in-scope services targeted for June 1, 2027. Until then assume classical key exchange.
- ThousandEyes cannot prove hybrid ML-KEM negotiation on monitored endpoints; verify with `openssl s_client -groups X25519MLKEM768 -tls1_3` (OpenSSL 3.5+) and use ThousandEyes for availability and path impact.

## Actions

1. Treat API tokens and agent account tokens as secrets: least privilege, vault storage, regular rotation.
2. Keep Enterprise Agents patched and restrict agent egress to the documented ThousandEyes endpoints.
3. Ask Cisco for the at-rest encryption, key-management and platform TLS/PQC statement for your tenant region.
4. Pair ThousandEyes tests with an explicit OpenSSL 3.5+ probe when rolling out hybrid groups; watch for larger ClientHello fragmentation issues.

## Verification gaps

- At-rest encryption, BYOK, platform TLS versions, and which services and agents fall within the PQC rollout: not stated in the pages reached.
- HTTP Server test TLS options were not re-fetched.

## Sources

- https://docs.thousandeyes.com/whats-new/changelog (fetched 2026-12-25)
- https://docs.thousandeyes.com/product-documentation/browser-synthetics/transaction-tests/use-cases/api-monitoring/tls-module (fetched 2026-12-05)
- https://docs.thousandeyes.com/product-documentation/global-vantage-points/enterprise-agents/configuring/secure-access-to-thousandeyes-appliances (located via search 2026-12-05, not fetched)
- https://docs.thousandeyes.com/product-documentation/global-vantage-points/enterprise-agents/proxy/configuring-an-enterprise-agent-to-use-a-proxy-server (located via search 2026-12-05, not fetched)
