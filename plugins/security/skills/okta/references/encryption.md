# Okta Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Okta is SaaS: storage and endpoint TLS are Okta's controls; your levers are clients, agents, apps and federation partners. Auth0 is covered in the `auth0` skill.

## Storage encryption

- **On by default, not configurable.** Okta's Information Security addendum commits that "All Customer Data shall be encrypted, in-transit and at-rest", using NIST-approved algorithms (AES-256 given as the example) in FIPS modules.
- **Key hierarchy:** tenant data keys are protected by "a separate key protected by multiple roots of trust" in a KMS; KMS keys replicate active-active between the primary and disaster-recovery region (infrastructure whitepaper, 2024-11). HSM use and per-tenant keys are not stated.
- **Backups/DR:** all data replicates to a separate DR region; backup encryption is covered only by the blanket at-rest commitment.
- **Customer-managed keys (BYOK/HYOK):** not offered in the documents read; do not promise customers key custody.
- **Your side:** Okta agents (AD, LDAP, RADIUS, provisioning) hold API tokens and service credentials on your servers. Protect those hosts and their config files like directory credentials.

## Transport encryption

- **Okta endpoints:** "In 2018, we stopped support for TLS 1.0/1.1 and only supported TLS 1.2" (whitepaper, 2024-11). TLS 1.3 and cipher suites are not stated in the documents read; test with `openssl s_client`.
- **Agents:** outbound TLS from your servers: Windows agents use SChannel, Java-based agents use their bundled/system JRE (see `pqc-security.md`).
- **Outbound from Okta (event/inline hooks, SCIM, federation metadata):** TLS to your endpoints; Okta's client capabilities are not documented. Require TLS 1.2+ on everything you host.
- **Federation:** SAML signing (rsa-sha256) and optional assertion encryption with the SP's RSA key; OIDC tokens RS256 with JWKS rotation.

## Post-quantum status

- Okta blog (2026-08-06): two-phase roadmap, hybrid key exchange at the edge/federation, then tenant admin controls. No dates, no algorithm names, forward-looking disclaimer.
- Whether `*.okta.com` negotiates `X25519MLKEM768` today is unconfirmed; tokens remain classical (RS256). Java agents wait on JEP 527 (Candidate, no target release).
- Full inventory, verification commands and gaps: `pqc-security.md`.

## Actions

1. Test what your org URL and custom domain negotiate (`openssl s_client -tls1_3 -groups X25519MLKEM768`) from a network without TLS inspection.
2. Inventory every Okta agent host; patch the OS/JRE and lock down its config and credentials.
3. Validate tokens by JWKS `kid` and give SAML apps the metadata URL so Okta key/algorithm changes do not break integrations.
4. Require TLS 1.2+ (1.3 preferred) on hook and SCIM endpoints you host; front them with a PQC-capable terminator.
5. For contracts, cite Okta's Information Security addendum; do not assume CMK or per-tenant keys.

## Verification gaps

- TLS 1.3 support, cipher suites, HSTS, HSM use and per-tenant key isolation: not stated in the whitepaper or addendum as of 2026-12-05.
- No PQC statement in either document; roadmap blog only.

## Sources

- https://www.okta.com/content/dam/okta---digital/en_us/legal/addendum-to-info-sec-doc-may-06-2025.pdf (fetched 2026-12-05)
- https://www.okta.com/content/dam/tmp---migration/files_live/2024-11/How%20Okta%20Builds%20and%20Runs%20Scalable%20Infrastructure%20(1).pdf (fetched 2026-12-05)
- https://www.okta.com/blog/product-innovation/quantum-computing-identity-security-risks/ (fetched 2026-12-04)
- https://openjdk.org/jeps/527 (fetched 2026-12-04)
