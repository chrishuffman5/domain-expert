# PagerDuty Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: PagerDuty is SaaS; verify endpoints yourself.

## Storage encryption

- PagerDuty-operated. The enterprise-class platform page states "AES 256-bit encryption" without saying whether it covers data at rest, the mode, or key management.
- No customer-managed key (BYOK/HYOK) option is stated on the pages read.
- Your side: integration keys (Events API routing keys), REST API tokens and webhook signing secrets are credentials. Store them in a secret manager and rotate them; keep secrets and PII out of alert payloads, which are retained and forwarded.
- Platform page cites SOC 2 compliance, a FedRAMP-compliant platform, and ISO 27001 certified data centers.

## Transport encryption

- APIs (REST, Events API v2): HTTPS. TLS versions for the API endpoints are not stated on the pages read.
- **Webhook delivery: "supports only TLS v1.2"** with a listed cipher suite set. Your receiver must accept TLS 1.2.
- Webhook mutual TLS: PagerDuty can present a client certificate so receivers authenticate that calls come from PagerDuty. Webhook v3 payloads are also signed with HMAC-SHA256.

## Post-quantum status

- No PQC statement on the pages read (mutual TLS, enterprise-class platform; 2026-12-05).
- Webhooks are TLS 1.2 only, and the ML-KEM hybrid groups are TLS 1.3 only, so the webhook leg is classical regardless of the receiver.
- API legs: test with `openssl s_client -connect events.pagerduty.com:443 -tls1_3 -groups X25519MLKEM768`; your client runtime must also support the hybrid.

## Actions

1. Enable webhook mTLS and verify HMAC signatures on every webhook receiver.
2. Store routing keys, API tokens and signing secrets in a secret manager; rotate them.
3. Strip secrets and PII from alert payloads and custom details.
4. Run integrations on PQ-capable runtimes and test the API endpoints for hybrid support.
5. Record the webhook TLS 1.2-only limit as a classical leg in PQC inventories.

## Verification gaps

- At-rest scope, key management and BYOK: not stated (2026-12-05). API TLS versions not stated.

## Sources

- https://docs.pagerduty.com/developer/mutual-tls (fetched 2026-12-05)
- https://www.pagerduty.com/platform/enterprise-class (fetched 2026-12-05)
- https://www.pagerduty.com/security/in-scope-services/ (located via search 2026-12-05, not fetched)
- https://docs.pagerduty.com/developer/rest-api-overview (located via search 2026-12-05, not fetched)
