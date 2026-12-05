# DigiCert Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation (partial re-check: Chrome P-256 CA distrust announcement). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards background is in the `pki` skill's PQC reference.

## 1. Quantum exposure inventory

| DigiCert service | Crypto | Quantum risk |
|---|---|---|
| CertCentral public TLS / code signing / S/MIME | CA signatures (RSA/ECDSA) | Forgery-later; public PQC blocked by CA/B Forum rules |
| Your servers using DigiCert certs | TLS key exchange in your stack | **Harvest-now-decrypt-later**: enable hybrid ML-KEM yourself |
| DigiCert Private CA (ONE) roots/ICAs | CA signatures | Forgery-later; long-lived private roots |
| Trust Lifecycle Manager (TLM) / Device Trust leaves | Signatures | Forgery-later |
| Software Trust Manager (code signing) | Signatures over long-lived artifacts | High: signed code is trusted for years |
| Key escrow/recovery in TLM | Key wrapping | HNDL on escrowed keys |
| CertCentral API keys, ACME EAB | TLS + bearer secrets | HNDL on API traffic |

## 2. Vendor PQC status (DigiCert docs, "DigiCert solutions for post-quantum computing", modified 2026-09-30)

| Product | PQC capability | Algorithms |
|---|---|---|
| **Private CA** | Issues private PQC certificates | ML-DSA, SLH-DSA, ML-KEM |
| **Trust Lifecycle Manager** | Pure ML-DSA certs, batch issuance, ML-DSA lifecycle automation, discovery of quantum-vulnerable certs/endpoints | ML-DSA, SLH-DSA (no ML-KEM) |
| **Device Trust** | Pure ML-DSA certs, batch issuance | ML-DSA, SLH-DSA |
| **Software Trust Manager** | Sign software and verify hashes with PQC | ML-DSA, SLH-DSA |
| **Quantum Central** | Crypto discovery, posture assessment, standards, remediation; "now generally available" | n/a |
| **TrustEdge** (free CLI) | Generate ML-DSA key pairs, CSRs, enroll over EST or SCEP | ML-DSA, SLH-DSA, ML-KEM |
| **TrustCore SDK** | Embedded toolkit with TLS 1.3 and FIPS 140-3 certified crypto | ML-KEM, ML-DSA, SLH-DSA |
| **DigiCert Labs** | Free playground for PQC issuance, including algorithms not yet allowed by CA/B Forum | various |
| Document Trust | No PQC listed | none |

- Parameter sets: ML-DSA-44/65/87; SLH-DSA in 12 SHA2/SHAKE variants (128/192/256, f and s); ML-KEM-512/768/1024.
- SLH-DSA requires a PQC-enabled HSM available **only in U.S. data centers**.
- **Public trust**: CertCentral does **not** issue publicly trusted ML-DSA, SLH-DSA, or ML-KEM certificates.
- OCSP for ML-DSA is noted as not yet defined in an RFC (Software Trust Manager context).
- TLM PQC certs support revoke, suspend/resume, escrow/recover; network scans can discover existing PQC certificates.
- Composite certificates: not mentioned in the docs fetched [UNVERIFIED].

## 3. Configuration

- **TLM**: create a certificate profile on a Private CA with an ML-DSA (or SLH-DSA) issuing CA, then issue via the "Issue PQC ML-DSA (Dilithium) certificates" workflow (TLM docs). Use batch issuance for fleets.
- **TrustEdge CLI** for devices: generate an ML-DSA key and CSR on the device and enroll over EST (preferred) or SCEP against the Private CA/TLM profile. Use the command syntax from DigiCert's TrustEdge docs; never guess flag names.
- **Public TLS**: keep ECDSA certs from CertCentral and enable hybrid X25519MLKEM768 on your TLS terminators. Confirm the issuing CA chain uses no ECDSA P-256 CA key (Chrome distrust from 2027-03-15, Google 2026-12-03) and prefer P-384 leaf keys, as Google advises moving server keys off P-256.
- **Code signing**: pilot ML-DSA/SLH-DSA signing in Software Trust Manager for internal artifacts; keep classical signatures for public OS trust (Authenticode/Apple/Android verifiers) until they accept PQC [UNVERIFIED for platform acceptance].

## 4. Verification

```bash
openssl x509 -in pqc-leaf.pem -noout -text | grep -E "Public Key Algorithm|Signature Algorithm"   # OpenSSL 3.5+ shows ML-DSA-65 etc.
openssl s_client -connect www.example.com:443 -groups X25519MLKEM768 -brief </dev/null 2>&1 | grep -i group
```

In TLM, inventory views and discovery scans report algorithm per certificate; use them to track classical vs PQC counts.

## 5. Interim hardening

- Run Quantum Central or TLM discovery to build the crypto inventory and flag quantum-vulnerable endpoints.
- Shorten public TLS validity ahead of the CA/B schedule (200 days from 2026-03-15, 47 days from 2029-03-15) [UNVERIFIED] and automate via ACME/TLM agents.
- Prefer ECDSA for public certs (smaller handshakes leave room for ML-KEM key shares).
- Stand up a PQC private root in DigiCert Private CA now for internal mTLS and device identity pilots.

## 6. Gaps and roadmap

- No public PQC certificates until CA/B Forum Baseline Requirements allow them.
- SLH-DSA is region-limited (U.S. HSMs).
- ML-KEM unsupported in TLM, Device Trust and Software Trust Manager.

## Sources

- https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html (fetched 2026-12-04)
- https://docs.digicert.com/en/trust-lifecycle-manager/post-quantum-cryptography-pqc.html (fetched 2026-12-04)
- https://docs.digicert.com/en/trust-lifecycle-manager/post-quantum-cryptography-pqc/issue-pqc-dilithium-certificates.html (located 2026-12-04 via search; not fetched, fetch budget exhausted)
- https://docs.digicert.com/zf/digicert-private-ca/use-post-quantum-cryptography.html (located 2026-12-04 via search; not fetched)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
