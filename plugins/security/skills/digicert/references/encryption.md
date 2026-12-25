# DigiCert Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your DigiCert ONE / CertCentral tenant.

Read this for: how DigiCert protects CA keys and customer data, the TLS posture of DigiCert services, and the Chrome P-256 CA distrust deadline.

## Storage encryption

- **Customer data (SaaS: CertCentral, DigiCert ONE, TLM):** "All data stored in DigiCert systems is encrypted using an industry-recommended cipher"; databases likewise. No algorithm, key hierarchy, or customer-managed key (BYOK/HYOK) option is named on DigiCert's security-measures page.
- **CA private keys:** "most often stored on FIPS-level 3 certified Hardware Security Modules", run by DigiCert PKI Operations (Private CA key-management docs). Private CA docs cover HSM/keypool setup and deployment models; check them for where your CA keys live.
- **SLH-DSA CA keys** need DigiCert's PQC HSM, available only in U.S. data centers (see `pqc-security.md`).
- **Key escrow in TLM:** escrowed subscriber keys are stored by DigiCert; treat them as harvest-now-decrypt-later exposure and limit escrow to encryption certificates that need recovery.
- **Your side:** the private keys for DigiCert-issued certificates live on your servers/agents; DigiCert agents and ACME clients write them locally, so file permissions and HSM/KMS storage are yours to enforce.

## Transport encryption

- DigiCert states customer data is "encrypted in transit using an industry-recommended cipher". TLS versions for CertCentral UI/API, DigiCert ONE and TLM agent channels are not stated on that page.
- API access (CertCentral Services API, ACME with EAB, TLM REST) is HTTPS with bearer API keys: a captured key is replayable until revoked.
- TLM agent/sensor channel encryption is not described in the pages fetched (see gaps).
- **Certificates you serve:** TLS versions and key exchange are set on your terminators, not by DigiCert. Enable hybrid `X25519MLKEM768` there.
- **Chrome P-256 CA distrust:** Chrome intends to stop trusting CA keys using ECDSA P-256 (secp256r1) from 2027-03-15 and will show a full-page interstitial for sites chaining to one. Google advises reissuing from a CA without a P-256 key ("ideally" CNSA 1.0 compliant) before then and strongly encourages moving server (leaf) keys off P-256. Scope for privately installed roots is not stated [UNVERIFIED].

## Post-quantum status

- Private CA issues ML-DSA, SLH-DSA and ML-KEM certificates; TLM, Device Trust and Software Trust Manager support ML-DSA and SLH-DSA; Quantum Central provides discovery. CertCentral issues no publicly trusted PQC certificates (CA/B Forum rules).
- DigiCert's own endpoints: no PQ key-exchange statement found in DigiCert docs as of 2026-12-05.
- Details, matrix and verification: `pqc-security.md`.

## Actions

1. Inventory every public TLS chain for an ECDSA P-256 intermediate or root and reissue under a P-384 or RSA hierarchy before 2027-03-15; move leaf keys to P-384 at the same time.
2. Enable hybrid `X25519MLKEM768` on your terminators serving DigiCert certificates.
3. Pilot ML-DSA in Private CA/TLM for internal mTLS and devices; keep public TLS classical.
4. Rotate CertCentral/TLM API keys and ACME EAB credentials; scope them per integration.
5. Limit TLM key escrow to certificates that need recovery.

## Verification gaps

- At-rest cipher, KMS/HSM for customer data, and BYOK: not stated on DigiCert's security-measures page as of 2026-12-05.
- TLS minimum version and groups for CertCentral, DigiCert ONE and TLM endpoints: not stated in docs fetched 2026-12-05.
- Whether any current DigiCert public intermediate uses a P-256 key: not checked (the default G5 ECC root is P-384); inspect the chain you are served.

## Sources

- https://www.digicert.com/legal-repository/security (fetched 2026-12-05)
- https://docs.digicert.com/en/digicert-private-ca/set-up-a-private-ca/set-up-hsms-and-keypools/key-management.html (fetched 2026-12-05)
- https://docs.digicert.com/en/trust-lifecycle-manager/get-started/trust-architecture-playbook/issuance-pillar/digicert-private-ca-deployment-models.html (located via search 2026-12-05, not fetched)
- https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome; fetched 2026-12-05)
