# StackHawk Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- StackHawk platform (SaaS, runs on AWS): "Sensitive customer data is encrypted at rest with AES-256" (StackHawk Security Practices). Key hierarchy, KMS use and customer-managed keys are not stated.
- HawkScan (local Docker/CLI scanner) keeps `stackhawk.yml`, scan state and logs on the runner; no scanner-side encryption is documented. Secrets referenced in `stackhawk.yml` (API key, auth credentials via env vars) live in your CI secret store.
- Annual SOC 2 Type II audit; report available on request.

## Transport encryption

- Platform: data in transit encrypted with TLS 1.2 or higher (Security Practices page). TLS 1.3 not stated.
- HawkScan to platform: scan results upload over HTTPS authenticated by the StackHawk API key; what evidence (request/response bodies) is uploaded is not described on the security page.
- HawkScan to target: whatever the target app offers. Scanning `http://` targets is normal in CI; HawkScan flags plain-HTTP sites as a finding ("HTTP Only Site", plugin 10106). It does not report TLS key-exchange groups.

## Post-quantum status

- No StackHawk PQC statement found (security page and docs searched 2026-12-05). HawkScan tests application-layer issues and does not grade TLS groups.
- Verify PQ at the TLS edge separately (`openssl s_client -groups X25519MLKEM768`, OpenSSL 3.5+); see SKILL.md PQC section and the `dast` skill.

## Actions

1. Store the StackHawk API key and scan-auth credentials only in the CI secret store; scope and rotate them.
2. Treat scan evidence as sensitive (it can contain tokens/PII from test traffic): scan non-production data and review what is uploaded.
3. Add a TLS-edge check (protocol, groups) next to HawkScan; never read a clean scan as transport assurance.
4. Request StackHawk's SOC 2 report for at-rest key management detail and any customer-key option.

## Verification gaps

- TLS 1.3 support, KMS/BYOK, and uploaded-evidence scope: not stated on the security page as of 2026-12-05.

## Sources

- StackHawk Security Practices: https://www.stackhawk.com/security/ (fetched 2026-12-05)
- StackHawk, HTTP Only Site (10106): https://docs.stackhawk.com/vulnerabilities/10106/ (located via search 2026-12-05, not fetched)
- HawkScan 6.0.0 release notes: https://docs.stackhawk.com/hawkscan/6-0-0/ (located via search 2026-12-05, not fetched)
