# Perplexity Decider Encryption and Post-Quantum Status

> Baseline from Perplexity documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your account configuration.

## Storage encryption

- Decider is hosted-only; nothing is self-stored except your own logs.
- Retention "varies by API, model, and account configuration"; some upstream model providers require limited retention. Embeddings inputs/outputs are not stored or logged.
- Zero data retention is not the default: eligible customers get it as an account-level configuration; unsupported models return an error rather than silently retaining.
- Training: under the API Terms, Perplexity does not use Customer Content to train generative models (product-specific terms may differ).
- Attestations listed: SOC 2 Type II report, 2025 HIPAA gap assessment (not a certification), CAIQ-Lite.
- Encryption-at-rest algorithm and customer-managed keys: not stated on the page read.

## Transport encryption

- HTTPS API; no TLS-version or cipher statement on the privacy & security page [UNVERIFIED].
- Client SDKs inherit their runtime TLS.

## Post-quantum status

- No Perplexity PQC statement for the API [UNVERIFIED]; test it (Action 2).
- Clients need a PQ-capable runtime: Python linked to OpenSSL 3.5+, Node 22.20.0+ or 24.9.0+, Go 1.24+ with go.mod `go 1.24`+.

## Actions

1. Confirm ZDR is enabled at account level and that Decider supports it before sending regulated data.
2. Test the endpoint: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client). A classical group means harvest-now-decrypt-later exposure.
3. Redact inputs when a redacted input yields the same decision.
4. Request the SOC 2 Type II report for at-rest encryption and key-management detail.

## Verification gaps

- Decider-specific retention, at-rest algorithm, CMEK, TLS versions and PQ plans not stated as of 2026-12-05.

## Sources

- https://docs.perplexity.ai/docs/resources/privacy-security (fetched 2026-12-05)
- https://docs.perplexity.ai/docs/decisions/quickstart (cited in SKILL.md; not re-fetched)
- https://nodejs.org/en/blog/release/v22.20.0 (verified in an earlier round 2026-12-05)
- https://nodejs.org/en/blog/release/v24.9.0 (verified in an earlier round 2026-12-05)
- https://go.dev/doc/godebug (fetched 2026-12-04 by an earlier agent)
