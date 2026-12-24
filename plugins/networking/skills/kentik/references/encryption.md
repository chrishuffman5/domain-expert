# Kentik Encryption and Post-Quantum Status

> Baseline from Kentik documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify the live endpoints.

## Storage encryption

- SaaS, run from colocation facilities in Ashburn, VA (Equinix, Databank, Deft), with a Frankfurt (Equinix) hosting option.
- Kentik states all customer data it stores (public, private and on-premises) is encrypted at rest with AES-256. Key management is not described; no customer-managed key (BYOK) option is documented.
- **Credentials Vault** (synthetics/NMS credentials): double-encrypted at rest with AES-256, one unique per-customer key plus one global key. Requires synthetics agent 0.6.10+ for credentials support.
- Agents keep local config and credentials on customer hosts; protect those hosts.

## Transport encryption

- All data under Kentik's control crossing public networks uses TLS 1.2 or later; portal access is TLS 1.2+. TLS 1.3 and cipher suites are not stated.
- **Flow export (NetFlow/IPFIX/sFlow):** UDP, unencrypted by design. Kentik recommends its agents (kproxy / Universal Agent) to collect locally and encrypt on the way to Kentik.
- **SNMP:** encrypted and unencrypted modes; Kentik recommends encrypted (SNMPv3 authPriv) for direct polling.
- **Private network interconnects (PNIs)** are available for strict transport requirements.
- Cloud metadata reaches Kentik over encrypted channels.
- Identity: SAML 2.0 SSO, MFA (TOTP or hardware tokens), IP allow-listing.

## Post-quantum status

- No PQC mention on Kentik's security overview or Credentials Vault pages (fetched 2026-12-05).
- Portal/API key exchange is set by Kentik's TLS front end; agents use their own TLS stacks. Flow and SNMPv3 data are not public-key protected on the device leg.
- No PQ group reporting in synthetic tests is documented [UNVERIFIED].

## Actions

1. Send flow export through a local kproxy or Universal Agent (or a PNI), so only an encrypted agent-to-Kentik link crosses the internet.
2. Poll with SNMPv3 authPriv only.
3. Enforce SSO with MFA and IP allow-listing; rotate API tokens.
4. Test `api.kentik.com` with an OpenSSL 3.5+ client (`-groups X25519MLKEM768`) and record the result.
5. Keep agents updated so they pick up newer TLS libraries.

## Verification gaps

- TLS 1.3, cipher suites, key exchange groups and agent TLS library versions not stated.
- At-rest key management and KMS/HSM use not described.

## Sources

- https://kb.kentik.com/docs/security-overview (fetched 2026-12-05)
- https://kb.kentik.com/v1/docs/credentials-vault (fetched 2026-12-05)
- https://kb.kentik.com/v1/docs/kentik-proxy-agent (located via search 2026-12-05, not fetched)
- https://kb.kentik.com/v1/docs/universal-agents (located via search 2026-12-05, not fetched)
- https://trust.kentik.com/faq (located via search 2026-12-05, not fetched)
