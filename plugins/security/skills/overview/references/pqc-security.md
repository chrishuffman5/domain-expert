# Post-Quantum Cryptography (PQC): Cross-Domain Primer

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Use this file for program-level PQC questions ("are we exposed", "what are the deadlines", "where do we start"). For certificate and CA standards detail (LAMPS RFCs, CA/Browser Forum, hierarchy strategy) read the `pki` skill's PQC reference.

## 1. The threat in one paragraph

A cryptographically relevant quantum computer (CRQC) running Shor's algorithm breaks RSA, finite-field DH, ECDH, ECDSA, and EdDSA. Symmetric ciphers and hashes are only weakened (Grover): AES-256 and SHA-384/512 remain adequate. Two different risks follow:

| Risk | What breaks | When it hurts | Priority |
|---|---|---|---|
| **Harvest-now-decrypt-later (HNDL)** | Key exchange / key transport (ECDHE, RSA key transport, ECIES, KMS key wrapping with RSA/ECDH) | Today: traffic and ciphertext recorded now is decrypted once a CRQC exists | **Urgent** for any data that must stay secret 5 to 10+ years |
| **Forgery-later** | Signatures and authentication (certs, code signing, JWTs, SSH host/user keys, firmware) | Only after a CRQC exists, but long-lived trust anchors and signed artifacts outlive migrations | High for roots, firmware, code signing; lower for short-lived tokens |

## 2. Standards and deadlines

- **NIST FIPS 203 (ML-KEM), FIPS 204 (ML-DSA), FIPS 205 (SLH-DSA)**: approved August 2024. **SP 800-208**: stateful hash-based signatures LMS/HSS and XMSS for firmware/code signing.
- **NIST IR 8547** (final 2026-10-27): quantum-vulnerable public-key algorithms are **deprecated after 2030 and disallowed after 2035**. The final version applies 2030 deprecation to all such algorithms, not only 112-bit parameter sets (RSA-3072, P-256, Ed25519 included). ML-KEM-768 is the recommended default KEM; hybrid key establishment can be FIPS-validated if one component is approved. Check the primary NIST PDF before quoting obligations.
- **NSA CNSA 2.0** (announced September 2022) for US National Security Systems: ML-KEM-1024, ML-DSA-87, LMS/XMSS, AES-256, SHA-384/512. Published transition targets (support-and-prefer / exclusive-use) [UNVERIFIED in this pass: re-check the NSA CSA PDF]:
  - Software and firmware signing: prefer by 2025, exclusive by 2030
  - Web browsers/servers and cloud services: prefer by 2025, exclusive by 2033
  - Traditional networking equipment (VPNs, routers): prefer by 2026, exclusive by 2030
  - Operating systems: prefer by 2027, exclusive by 2033
  - Niche equipment, custom and legacy apps: update or replace by 2033
  - All NSS quantum-resistant by 2035
- **Google Chrome** (announced 2026-12-03): from **2027-03-15** Chrome intends to stop trusting CA keys using ECDSA P-256; sites whose chain contains one get a full-page interstitial. Inventory every TLS chain for P-256 CA keys and replace affected certificates before then (detail and commands in `pki`). Chrome will also support Merkle Tree Certificates, with CA availability targeted for early 2027.
- **EU**: coordinated roadmap targets high-risk systems by end of 2030 and broad migration by 2035 (as cited by Let's Encrypt, 2026-06).
- **IETF**: hybrid TLS key exchange `X25519MLKEM768` is the deployed default in major browsers and CDNs; ML-DSA in X.509 is RFC 9881 (details in the `pki` skill).

## 3. Migration program

1. **Governance**: name an owner, set the target dates above as policy, add PQC requirements to procurement (vendors must publish a PQC roadmap and support hybrid ML-KEM).
2. **Inventory / CBOM**: discover every use of public-key crypto: TLS endpoints, SSH, IPsec/IKE, VPN, PKI and CAs, code signing, tokens (JWT/SAML/OIDC), KMS/HSM key wrapping, database and replication links, backups, embedded/firmware. Record algorithm, key size, library and version, data lifetime, and owner. Machine-readable CBOM (CycloneDX) makes it diffable.
3. **Prioritize** by data secrecy lifetime x exposure: internet-facing key exchange carrying long-lived secrets first (HNDL), then long-lived trust anchors (roots, firmware, code signing), then everything else.
4. **Upgrade the inherited layer**: most applications get PQC by updating the crypto library or runtime (OpenSSL 3.5+, BoringSSL, AWS-LC, Go 1.24+, OpenSSH 10, JDK, .NET/Windows CNG, rustls, NSS). Fix the library, not every application.
5. **Enable hybrid key exchange** (X25519MLKEM768 in TLS, mlkem768x25519-sha256 in SSH, ML-KEM in IKEv2) on terminators, proxies, and service meshes.
6. **Plan signature migration**: parallel PQC PKI hierarchy, code-signing with LMS/XMSS/ML-DSA, then leaf migration as relying parties support it.
7. **Crypto agility**: no hard-coded algorithms, configurable groups/sigalgs, automated certificate lifecycle, short lifetimes.
8. **Test**: handshake size (ML-DSA chains, ML-KEM key shares exceed one packet), middlebox breakage, HSM throughput, FIPS mode behavior.
9. **Verify and monitor**: log negotiated groups and signature algorithms; alert on classical-only negotiation for sensitive services.

## 4. Interim hardening (applies everywhere)

- Always use TLS 1.3 so hybrid groups are available; disable static RSA key transport.
- Always use AES-256-GCM (or ChaCha20-Poly1305) and SHA-384+ for long-lived data and archives.
- Shorten certificate and key lifetimes; automate rotation.
- Put a PQC-capable reverse proxy or gateway in front of legacy services that cannot be upgraded.
- Re-encrypt long-retention archives under symmetric keys whose wrapping keys can be rotated to ML-KEM later.

## 5. Where to look (sibling skills)

- `pki`: standards detail, LAMPS RFCs, CA/Browser Forum, CA hierarchy migration.
- `ad-cs`, `ejbca`, `smallstep`, `digicert`, `venafi`, `cert-manager`, `lets-encrypt`: vendor PQC status for certificates.
- `secrets`, `vault`, `azure-key-vault`, `aws-secrets`: key wrapping, KMS/HSM PQC support.
- `network-security`, `zero-trust`, `zscaler`, `cloudflare-zt`, `waf`: TLS termination/inspection and VPN/IKE with ML-KEM.
- `iam`, `entra-id`, `okta`, `keycloak`: token and assertion signing (JWT/SAML) algorithm agility.
- `backup-security`: long-retention encrypted backups (HNDL).
- Domain specialists in other plugins (OS, networking, cloud, database) cover their own runtime's PQC defaults.

## 6. Gaps and open questions

- No PQC algorithm is allowed in publicly trusted TLS certificates yet; Web PKI authentication will likely arrive via Merkle Tree Certificates or ML-DSA ballots (see `pki`).
- Hybrid TLS guidance for US federal systems is deferred to the next SP 800-52 revision [UNVERIFIED].
- FN-DSA (FALCON) is not yet a final FIPS.

## Sources

- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04)
- https://www.nist.gov/news-events/news/2024/08/announcing-approval-three-federal-information-processing-standards-fips (located 2026-12-04 via search; page not fetched, fetch budget exhausted)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (located 2026-12-04 via search; page not fetched)
- https://csrc.nist.gov/Projects/stateful-hash-based-signatures (located 2026-12-04 via search; page not fetched)
- https://datatracker.ietf.org/group/lamps/documents/ (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
