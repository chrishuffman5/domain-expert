# EJBCA Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation (partial re-check: Chrome P-256 CA distrust announcement). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards background (FIPS 203/204/205, LAMPS RFCs, composite vs dual chain) is in the `pki` skill's PQC reference.

## 1. Quantum exposure inventory

| EJBCA function | Crypto | Quantum risk |
|---|---|---|
| CA signing keys (root, sub CA) on crypto tokens/HSMs | Signatures over certs, CRLs | Forgery-later; roots are the top priority |
| OCSP responder / VA signing keys | Signatures | Forgery-later |
| Key recovery (CA-generated key escrow) | Key recovery encryption key pair (must still be RSA) | **Harvest-now-decrypt-later** on escrowed keys |
| Admin UI, REST/WS API, RA peer connectors, ACME/EST/CMP/SCEP endpoints | TLS (WildFly/JDK or fronting proxy) | HNDL on enrollment and admin traffic |
| Client-auth admin certificates | Signature + TLS client auth | Forgery-later |
| SignServer (code/document signing, sold alongside) | Signatures | Long-lived artifacts: high |

## 2. Vendor PQC status (Keyfactor docs)

| Algorithm | Use in EJBCA | Since |
|---|---|---|
| ML-DSA-44 / 65 / 87 (FIPS 204) | CA signing keys and end entities | EJBCA 9.1 |
| ML-KEM-512 / 1024 (FIPS 203) | **Client certificates only** (KEM keys cannot sign) | EJBCA 9.1 |
| SLH-DSA (SHA2 and SHAKE, 128s to 256f) (FIPS 205) | CA signing | EJBCA 9.3 |
| LMS/HSS (RFC 8554), XMSS (SP 800-208) | Listed as suitable for CAs | Version not stated |
| Composite: RSA/ECDSA/EdDSA + ML-DSA-44/65/87 | CA and end-entity keys | Version not stated |
| Falcon-512 / 1024 (round 3) | **Non-production only** | EJBCA 8.1 |

- Software crypto is Bouncy Castle. HSMs listed for ML-DSA and composite: AWS KMS, Entrust nShield Connect 5c, Fortanix DSM, Thales Luna 7, Thales TCT, Securosys Primus HSM and CloudHSM, Utimaco u.trust Anchor, Crypto4A QxHSM, I4P Trident. Not every composite combination works on every HSM; check model and firmware. External-mu ML-DSA is HSM-dependent.
- **SCEP does not support PQC** (as of February 2026).
- **Pre-hash**: the IETF disallowed pre-hash ML-DSA; SLH-DSA pre-hash was not finalized. Composite signatures always pre-hash before sending to the HSM.
- Keyfactor notes support "can change rapidly"; check the UI for the current list. EJBCA 9.4 is marketed as "quantum-safe" by Keyfactor (blog) [UNVERIFIED: specific 9.4/9.5/9.6 PQC additions not confirmed in this pass].
- FIPS 140 validation of EJBCA's PQC code paths: not stated in the PQC page [UNVERIFIED]. HSM FIPS status is per HSM vendor.

## 3. Configuration

- **New PQC CA**: create a crypto token, generate an ML-DSA (or SLH-DSA/composite) key pair, create the CA selecting that key and the matching signature algorithm. The key recovery encryption key must remain RSA.
- **CSR from CLI** (documented example):

```bash
bin/ejbca.sh gencsr --keyalg ML-DSA-44 --sigalg ML-DSA-44 --subjectdn "CN=mldsa subject"
```

- **Certificate profiles**: add the PQC key algorithms/parameter sets to Available Key Algorithms for pilot profiles only; keep public-TLS profiles classical (no CA/B Forum allowance for PQC).
- **ML-KEM end entities**: PKCS#10 cannot carry KEM keys (no signature for proof of possession). Use **CRMF with RA Verified POP** (for ML-DSA), **CMP with encrCert POP** (ML-KEM, 9.1+), CA-generated keys, or WS API plain public keys.
- **TLS on EJBCA endpoints**: inherited from the application server JDK or a fronting proxy. Terminate with a PQC-capable proxy (nginx/HAProxy on OpenSSL 3.5+, or a cloud LB offering X25519MLKEM768) if the bundled JDK lacks hybrid TLS groups.

## 4. Verification

```bash
openssl x509 -in ca.pem -noout -text | grep -E "Public Key Algorithm|Signature Algorithm"   # OpenSSL 3.5+ prints ML-DSA-65 etc.
openssl crl -in ca.crl -noout -text | head -20                                              # CRL signed with the PQC key
openssl s_client -connect ejbca.example.com:443 -groups X25519MLKEM768 -brief </dev/null       # endpoint key exchange
```

In the Admin UI, Crypto Tokens list the key algorithm per alias; CA Activation / CA view shows signing algorithm.

## 5. Interim hardening

- Test production-scale CRL generation early: PQC signatures are not hash-and-sign, so large CRLs stream the full data to the HSM and can hit HSM network limits. Partition CRLs or use OCSP.
- Keep CA keys in HSMs with PQC firmware roadmaps; ask vendors for ML-DSA/SLH-DSA firmware dates.
- Never create classical CAs on secp256r1 (P-256) keys if browsers trust them: Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (Google, 2026-12-03); whether privately installed roots are in scope is not stated by Google [UNVERIFIED]. Use secp384r1 or RSA-3072+.
- Run a parallel PQC hierarchy; cross-certify or dual-publish for legacy relying parties.
- Shorten leaf validity in profiles and automate via ACME/EST/CMP.
- Front admin and enrollment endpoints with TLS 1.3 + hybrid ML-KEM.

## 6. Gaps and roadmap

- SCEP: no PQC. Many MDM/network-device enrollments rely on SCEP; plan EST or CMP.
- FN-DSA will follow standardization; Falcon remains non-production.
- Relying-party support (browsers, appliances) lags CA capability.

## Sources

- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://docs.keyfactor.com/ejbca/9.5/ejbca-9-1-release-notes (located 2026-12-04 via search; not fetched, fetch budget exhausted)
- https://docs.keyfactor.com/ejbca/9.5/ejbca-9-3-release-notes (located 2026-12-04 via search; not fetched)
- https://www.keyfactor.com/blog/whats-new-in-keyfactor-ejbca-9-4-quantum-safe-planet-scale-appliance-ready/ (located 2026-12-04 via search; not fetched)
- https://www.keyfactor.com/blog/another-step-into-the-pqc-future-inside-ejbca-9-3-and-signserver-7-3/ (located 2026-12-04 via search; not fetched)
- https://www.rfc-editor.org/info/rfc9881 (fetched 2026-12-04)
- https://datatracker.ietf.org/group/lamps/documents/ (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
