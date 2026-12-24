# Recorded Future Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Recorded Future is SaaS: you control your integrations and API keys, not the platform's crypto.

## Storage encryption

- **Customer data at rest:** AES 256-bit encryption; data is encrypted before insertion into the database, and databases sit on encrypted AWS EBS volumes. Customer data is primarily in AWS data centers.
- **Keys:** "The encryption method and Key Management Infrastructure are under the control of Recorded Future." No customer-managed key (BYOK/HYOK) option is stated.
- **Passwords:** encrypted and hashed.
- **Your side:** API tokens stored in SIEM/SOAR connectors, scripts and browser extensions are your responsibility; keep them in a secrets manager.
- Assurance: Recorded Future states SOC 2 Type 2 and ISO 27001 (plus ISO 27701, ISO 9001) for the relevant processes; FIPS 140-2 is cited as an AWS certification, not Recorded Future's.

## Transport encryption

- **Platform, portal and API:** "Recorded Future encrypts data in transit using Transport Layer Security (TLS) 1.2." TLS 1.3 is not mentioned.
- **Integrations** (Splunk, Sentinel, QRadar, Google SecOps, SOAR apps, browser extension) call the API over HTTPS from your runtime; their TLS stack is the integration host's (OpenSSL, Python, Java, Go).
- **Sandbox and Collective Insights** submissions travel over the same API; review what you submit.

## Post-quantum status

- No PQC product feature or platform PQC transport statement; the security FAQ names TLS 1.2 only and does not mention quantum (fetched 2026-12-05). Hybrid ML-KEM requires TLS 1.3, so the stated baseline is classical.
- Insikt Group publishes strategic quantum-risk research; treat it as vendor analysis, not a timeline fact.
- Integrations gain hybrid key exchange only when both the endpoint and your runtime (OpenSSL 3.5+, Go 1.24+) support it.

## Actions

1. Store Recorded Future API tokens in a secrets manager; rotate them and scope one token per integration.
2. Run integrations on runtimes with TLS 1.3 and hybrid ML-KEM support so they benefit when Recorded Future upgrades.
3. Test the API endpoint yourself: `openssl s_client -connect api.recordedfuture.com:443 -groups X25519MLKEM768 -brief`.
4. Request Recorded Future's current SOC 2 report and a written TLS 1.3/PQC roadmap for vendor-risk records.

## Verification gaps

- TLS 1.3 support, customer-managed keys and backup encryption: not stated in the security FAQ as of 2026-12-05.
- Information security white paper (2023) located but not fetched.

## Sources

- https://www.recordedfuture.com/legal/faq (fetched 2026-12-05)
- https://go.recordedfuture.com/hubfs/information-security-white-paper.pdf (located via search 2026-12-05, not fetched)
- https://assets.recordedfuture.com/security/Recorded_Future_Final_SOC_3.pdf (located via search 2026-12-05, not fetched)
- https://www.recordedfuture.com/research/quantum-risk-explained (located via search 2026-12-05, not fetched)
