# Ping Identity Encryption and Post-Quantum Status

> Baseline from vendor documentation checked 2026-12-05. Documentation baseline, not a runtime audit: verify against your product version. Two models: **PingOne** (SaaS, Ping's controls) and **PingFederate / PingAccess / PingDirectory** (self-managed Java, your controls).

## Storage encryption

- **PingFederate configuration:** PingFederate "maintains a set of configuration encryption keys to encrypt and decrypt sensitive information" (PingFederate 13.0 docs). Algorithm, key file location and rotation steps were not readable in the page fetched.
- **Signing/decryption keys:** held in PingFederate keystores, or in an HSM. The 13.0 docs list integrations with AWS CloudHSM, Thales Luna Network HSM and Entrust nShield Connect, plus a Bouncy Castle FIPS provider option (page titles seen 2026-12-05; content not read).
- **Clustering:** the docs include "Configuring cluster encryption and authentication" for the node-to-node channel (title seen; content not read).
- **Archives and backups:** configuration archives contain encrypted secrets; their key handling is not stated in pages read. Treat archives as sensitive.
- **PingDirectory / data stores:** at-rest encryption is product-specific and not covered here [UNVERIFIED].
- **PingOne:** Ping's at-rest statement and any customer-managed key option were not located in vendor docs as of 2026-12-05.

## Transport encryption

- **PingFederate runtime (9031) and admin (9999), PingAccess, PingDirectory LDAPS:** JSSE TLS from the certified JVM, or the configured provider/HSM. The docs have a "Managing cipher suites" page; protocol defaults and TLS 1.3 status were not readable in pages fetched.
- **Outbound:** LDAP/JDBC data stores and partner endpoints use JSSE; require LDAPS/TLS on every data store.
- **Federation:** SAML XML-DSig and assertion encryption (RSA key transport), OIDC tokens RS/ES/PS families.
- **PingOne:** TLS terminated by Ping; versions not stated in pages read.

## Post-quantum status

- Ping (blog 2026-06-30) "continues to evaluate" NIST PQC standards; no product setting, no dates.
- JDK hybrid `X25519MLKEM768` is on by default in JDK 27+ and 25.0.5+ (JEP 527); current Ping container images use Java 25, but check the patch level (25.0.5+) and your product's supported JDK list. Until then, front PingFederate/PingAccess with a PQC-capable terminator.
- Full inventory, JVM settings and verification: `pqc-security.md`.

## Actions

1. Keep PingFederate signing and decryption keys in an HSM (CloudHSM, Luna, nShield) so algorithm changes happen centrally.
2. Enable cluster encryption and authentication between PingFederate nodes.
3. Restrict runtime, admin and LDAPS listeners to TLS 1.2+ (1.3 where clients allow) with the cipher-suite settings.
4. Protect configuration archives and the configuration encryption keys; rotate keys per Ping's procedure.
5. Terminate client TLS on a PQC-capable load balancer until you run a Ping-supported JDK 27+ or 25.0.5+.

## Verification gaps

- PingFederate configuration-encryption algorithm, key location, default TLS protocols and ciphers: pages located but body not readable via fetch on 2026-12-05.
- PingOne at-rest encryption, CMK and TLS policy: not located in vendor docs as of 2026-12-05.

## Sources

- https://docs.pingidentity.com/pingfederate/13.0/administrators_reference_guide/pf_managing_configuration_encryption_keys.html (fetched 2026-12-05; summary and navigation only)
- https://docs.pingidentity.com/pingfederate/13.1/administrators_reference_guide/pf_config_pf_propert.html (fetched 2026-12-05; TLS properties not readable)
- https://docs.pingidentity.com/pingfederate/13.1/installing_and_uninstalling_pingfederate/pf_system_requirements.html (located via search 2026-12-05, not fetched)
- https://www.pingidentity.com/en/resources/blog/post/identity-foundation-secure-quantum-innovation.html (fetched 2026-12-04)
- https://openjdk.org/jeps/527 (fetched 2026-12-04)
