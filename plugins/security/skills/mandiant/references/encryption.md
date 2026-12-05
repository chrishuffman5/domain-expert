# Mandiant / Google Threat Intelligence Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: Mandiant Advantage is SaaS operated by Google; verify contract terms with Google.

## Storage encryption

- Mandiant Advantage / Google Threat Intelligence (GTI) is SaaS: intelligence, ASM inventories, DTM results and your uploaded indicators are stored by Google. No product-specific at-rest statement (algorithm, customer-managed keys) was found in the GTI docs read on 2026-12-05 [UNVERIFIED].
- Locally you hold API keys/secrets (Advantage API key and secret, GTI API key) and any exported intelligence: keep them in a secrets manager, not in SOAR playbook text or scripts.
- Google SecOps (Chronicle) storage is covered by the `chronicle` skill's encryption reference.

## Transport encryption

- Portal and APIs are HTTPS only. Former Mandiant (MATI) users migrate to GTI API v3 endpoints; legacy Mandiant endpoints still work with no published end date (GTI migration guide, 2026-12-05). The guide names no TLS versions.
- Integrations (SecOps SOAR marketplace, SIEM connectors, custom scripts) use the client runtime's TLS stack.
- Mandiant Security Validation actors and on-premises components: TLS details not stated in docs read [UNVERIFIED].

## Post-quantum status

- No Mandiant Advantage/GTI PQC feature found (2026-12-05) [UNVERIFIED]. Google API endpoints (googleapis.com) negotiate hybrid ML-KEM (verified repo-wide; see `chronicle`); which hosts GTI APIs use is not stated, so measure the negotiated group.
- Client-side PQ depends on your runtime: OpenSSL 3.5+, Go 1.24+ with go.mod `go` >= 1.24.

## Actions

1. Run integrations on runtimes that offer `X25519MLKEM768`, then check the negotiated group against the API host you actually call (`openssl s_client -groups X25519MLKEM768`).
2. Store API keys in a secrets manager and rotate them; scope them per integration.
3. Migrate legacy Mandiant API calls to GTI v3 endpoints before Google retires them.
4. Ask Google for GTI at-rest encryption and key custody details if exported intelligence or ASM data is regulated.

## Verification gaps

- At-rest algorithm, CMEK availability, API hostnames and TLS versions for GTI: not stated in the GTI migration guide (2026-12-05).

## Sources

- https://gtidocs.virustotal.com/docs/google-threat-intelligence-mati-migration (fetched 2026-12-05)
- https://docs.cloud.google.com/chronicle/docs/soar/marketplace-integrations/mandiant-asm (located via search 2026-12-05, not fetched)
