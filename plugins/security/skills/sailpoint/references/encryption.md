# SailPoint Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. The only fetched SailPoint crypto source is a 2018 IdentityNow white paper (WP1185-1807); confirm current behavior of SailPoint Identity Security (formerly Identity Security Cloud, abbreviated ISC below) with SailPoint.

## Storage encryption

- **ISC / IdentityNow (SaaS):** "Whenever sensitive data is in motion or at rest, IdentityNow employs at least two layers of encryption," always of different types. At-rest algorithms, tenant key hierarchy, KMS/HSM and BYOK are not stated [UNVERIFIED].
- **Source credentials (virtual appliance model):** the first VA in a cluster generates an RSA 2048-bit key unique to that cluster; an admin passphrase protects the key pair. The VA serves the public key, ISC encrypts service credentials with it, and only the VA (inside your firewall) holds the private key, so "even SailPoint cannot decrypt customers' data." Rotate per your policy.
- **SaaS connectors:** SailPoint documents zero-knowledge encryption for SaaS Connectivity (located via search, not fetched); details [UNVERIFIED].
- **Direct-auth passwords:** SHA-256 hashed; security answers salted with a constant plus the user's UUID (2018 paper; may be outdated).
- **IdentityIQ (self-hosted):** encryption of the IdentityIQ database and keystore is yours; algorithm and key-store defaults not read this round [UNVERIFIED].

## Transport encryption

- **Browser to ISC:** all traffic over HTTPS; TLS versions and ciphers not stated in the paper.
- **VA to ISC:** the VA cluster needs no inbound ports (outbound only). Secure tunnel and TLS configuration are covered in SailPoint's VA docs (located via search, not fetched) [UNVERIFIED].
- **VA to sources:** each connector uses the target's protocol (LDAPS, JDBC with TLS, HTTPS APIs); enforce TLS on every source.
- **IdentityIQ:** TLS is decided by your app server and JVM, or a reverse proxy in front.

## Post-quantum status

- No SailPoint PQC statement or roadmap found as of 2026-12-05 [UNVERIFIED: absence only].
- VA credential encryption is RSA-2048 per the 2018 paper: quantum-vulnerable for stored credentials over the long term; ask SailPoint for its migration plan.
- IdentityIQ inherits the JDK: JDK hybrid TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527); on older JDKs front it with a PQC-capable TLS terminator.

## Actions

1. Set a unique, strong passphrase per VA cluster and rotate the VA key pair on a schedule.
2. Require TLS (LDAPS, TLS-enabled JDBC, HTTPS) on every source a VA connects to; never plain LDAP for provisioning.
3. Restrict VA egress to SailPoint's documented endpoints; open no inbound ports.
4. For IdentityIQ, encrypt the database and keystore, enforce TLS 1.2+ on the app server, and terminate TLS on a hybrid-capable proxy.
5. Request SailPoint's current ISC encryption statement (algorithms, KMS, BYOK) and PQC roadmap.

## Verification gaps

- ISC at-rest algorithms, KMS and BYOK; TLS versions on ISC and VA tunnels: not stated in the 2018 paper; current docs not fetched as of 2026-12-05.
- Whether VA keys are still RSA-2048 in current ISC releases: not re-confirmed.

## Sources

- https://docs.sailpoint.com/wp-content/uploads/SailPoint-Innovative-Security-in-the-Cloud.pdf (fetched 2026-12-05; 2018 white paper)
- https://developer.sailpoint.com/docs/connectivity/saas-connectivity/zero-knowledge-encryption/ (located via search 2026-12-05, not fetched)
- https://documentation.sailpoint.com/saas/help/va/config_va.html (located via search 2026-12-05, not fetched)
