# Akamai App & API Protector Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the active property and certificate (Control Center, PAPI, `openssl s_client`).

The WAF (App & API Protector, Kona Site Defender) inspects traffic that Akamai's edge has already decrypted. Encryption is decided by the property (Property Manager) and the certificate's deployment settings (CPS), not by the security configuration.

## Storage encryption

- Akamai holds your security configurations, policies, rate/bot settings, security events (Security Center, SIEM integration), edge-cached content, and the private keys of certificates it deploys for you. Akamai's at-rest encryption for these is not stated in the docs read (see gaps); rely on contract/compliance documents (PCI DSS attestation on akamai.com).
- Your side: Akamai API client credentials (`.edgerc`), Terraform state, and exported SIEM data hold secrets or request data. Keep `.edgerc` out of repos and encrypt state backends.

## Transport encryption

- **Client to edge (CPS deployment settings)**: TLS Protocol Versions can be "Enable deprecated TLS versions" (1.0 to 1.3), "Enable all TLS versions", or "Disable specific TLS versions"; at least one must stay enabled. Cipher profiles are set as Required and Preferred ciphers. OCSP stapling is on by default. FIPS mode needs TLS 1.2 and/or 1.3 enabled. TLS 1.3 does not work with optional client certificates in mutual authentication.
- **Default DV / Akamai-managed TLS profile**: cipher profile `ak-akamai-2020q1` (or `ak-akamai-2020q1-without-chacha20poly1305`), TLS 1.2 and 1.3 only, OCSP stapling on, FIPS mode not supported.
- **Client mTLS**: select a certificate set under Mutual Authentication in CPS, then finish in Property Manager.
- **Edge to origin**: the Origin Server behavior sets minimum and maximum origin TLS versions (option added 2023-10-30); exact option names and defaults not read in this pass. Use origin certificate verification and restrict origin access to Akamai.
- Akamai-to-Akamai mid-tier connections are PQ by default (see the SKILL.md PQC section).

## Post-quantum status

- Client-to-edge hybrid `X25519MLKEM768` (TLS 1.3) is GA and on by default via the "Post Quantum Cryptography (PQC) Client to Edge" behavior (`pqcClientToEdge`); edge-to-origin PQC is GA since June 2026 but off by default ("Post Quantum Cryptography (PQC) to Origin"). ML-DSA certificates are roadmap only.
- Hybrids need TLS 1.3 enabled in the certificate deployment settings; legacy certificates that disable TLS 1.3 negotiate classical only.
- Details, directives, and source URLs are in SKILL.md's PQC section.

## Actions

1. Disable TLS 1.0 and 1.1 in each certificate's deployment settings and keep TLS 1.3 enabled (required for PQC).
2. Enable PQC to Origin explicitly and set the origin minimum TLS version to 1.2 or higher; run origins on a PQ-capable stack.
3. Choose a current cipher profile; enable FIPS mode only where required (it constrains versions).
4. Protect `.edgerc` API credentials and Terraform state; rotate API clients.
5. Record the client and origin legs separately in your crypto inventory.

## Verification gaps

- Akamai at-rest encryption for configurations, logs, cached objects, and CPS private keys: not stated in techdocs pages read as of 2026-12-05.
- Default TLS protocol settings for new CPS enrollments, and origin TLS option names/defaults: not stated in the pages fetched 2026-12-05.

## Sources

- https://techdocs.akamai.com/cps/docs/view-edit-network-deploy-settings (fetched 2026-12-05)
- https://techdocs.akamai.com/property-mgr/docs/akamai-managed-tls-profile (fetched 2026-12-05)
- https://techdocs.akamai.com/property-mgr/changelog/oct-30-2023-origin-tls-version-options (fetched 2026-12-05)
- https://techdocs.akamai.com/cps/docs/cipher-profiles (located via search 2026-12-05, not fetched)
- https://techdocs.akamai.com/property-mgr/docs/pqc-client-to-edge (fetched 2026-12-05 by the earlier PQC pass)
- https://techdocs.akamai.com/property-mgr/docs/pqc-origin (fetched 2026-12-05 by the earlier PQC pass)
- https://www.akamai.com/site/en/documents/corporate/2024/pci-dss-attestation-of-compliance.pdf (located via search 2026-12-05, not fetched)
