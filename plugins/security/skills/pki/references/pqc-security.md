# PKI Post-Quantum Cryptography (PQC) Migration

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

This is the standards-level PQC reference for certificate infrastructure. For product specifics read the PQC section of the `ad-cs`, `ejbca`, `smallstep`, `cert-manager`, `lets-encrypt`, `digicert`, or `venafi` skill. For the cross-domain program view (NIST IR 8547 dates, CNSA 2.0, harvest-now-decrypt-later), read the `overview` skill's PQC reference.

## 1. Quantum exposure inventory for a PKI

| PKI asset | Public-key operation | Quantum threat | Urgency |
|---|---|---|---|
| TLS/mTLS sessions using your certs | Key exchange (ECDHE/RSA) | Harvest-now-decrypt-later (HNDL): recorded traffic decrypted later | **Urgent**, but fixed in the TLS stack (hybrid ML-KEM), not in the cert |
| Leaf TLS / mTLS certificates | Signature (CA over cert), auth (server/client key) | Forgery only once a CRQC exists; short-lived | Medium: lifetimes are days to months, re-issue fast |
| Issuing / intermediate CAs | Signature over leaf certs, CRLs, OCSP | Forged leaf certs once broken | High: 3 to 10 year lifetimes, embedded in configs |
| Root CAs / trust anchors | Signature over intermediates | Forged hierarchies; trust stores take years to update | **Highest signature priority**: 15 to 25 year lifetimes |
| Code-signing and firmware-signing CAs | Signature over long-lived artifacts | Forged updates; artifacts verified for decades | High: CNSA 2.0 puts software/firmware signing first |
| S/MIME, document signing | Signature + key transport (RSA/ECDH) | Signatures forgeable; encrypted mail is HNDL | High for encrypted mail archives |
| Key escrow / archival (CA-generated keys) | Key wrapping (RSA-OAEP, ECDH) | HNDL on escrowed private keys | High |
| OCSP responders, CRL signing | Signature | Forged revocation status | Medium, tracks issuing CA |
| ACME/EST/SCEP/CMP enrollment channels | TLS key exchange + CSR proof-of-possession | HNDL on enrollment traffic; KEM keys cannot sign a PKCS#10 | Medium |

Rule: key exchange (confidentiality) is the HNDL emergency; signatures (authenticity) are a forgery-in-the-future problem whose priority scales with how long the key or the signed artifact must be trusted.

## 2. Standards status (as of 2026-12-04)

### NIST algorithms

- **FIPS 203 ML-KEM** (key encapsulation, parameter sets 512/768/1024), **FIPS 204 ML-DSA** (signatures, 44/65/87), **FIPS 205 SLH-DSA** (stateless hash-based signatures) were approved by NIST in August 2024 (NIST announcement; Federal Register 2024-08-14).
- **SP 800-208** approves the stateful hash-based signatures **LMS/HSS** and **XMSS/XMSS^MT**. They are suited to firmware/code signing and roots where signing volume is small and the signer can guarantee one-time-key state is never reused (HSM-enforced state). Never use stateful HBS where keys are cloned, backed up and restored, or signed from multiple nodes: state reuse breaks security.
- **FN-DSA** (FALCON) is not yet a final FIPS; the IETF LAMPS FN-DSA certificate drafts expired 2026-05-20. Never deploy FALCON in production PKI.
- **NIST IR 8547** (final, published 2026-10-27): quantum-vulnerable public-key algorithms (RSA, ECDSA, EdDSA, ECDH, finite-field DH) are deprecated after 2030 and disallowed after 2035; the final text removes the draft's 112-bit vs 128-bit distinction, so RSA-3072/P-256 are no longer "safe until 2035". ML-KEM-768 is the recommended default KEM. Hybrid key establishment is FIPS-validatable if one component is approved (SP 800-56C). Read the primary PDF before quoting obligations.

### IETF LAMPS (X.509 and CMS profiles)

| Document | Content | Status |
|---|---|---|
| RFC 9802 | HSS/LMS and XMSS in X.509 | Proposed Standard, 2025-06 |
| RFC 9708 | HSS/LMS in CMS (obsoletes RFC 8708) | Proposed Standard, 2025-01 |
| RFC 9814 | SLH-DSA in CMS | Proposed Standard, 2025-07 |
| RFC 9881 | ML-DSA algorithm identifiers in X.509 (certs + CRLs) | Proposed Standard, 2025-10 |
| RFC 9882 | ML-DSA in CMS | Proposed Standard, 2025-10 |
| RFC 9909 | SLH-DSA in X.509 | Proposed Standard, 2025-12 |
| RFC 9935 | ML-KEM in X.509 (KEM public keys in end-entity certs) | Proposed Standard, 2026-03 |
| RFC 9936 | ML-KEM in CMS | Proposed Standard, 2026-03 |
| RFC 10073 | Composite ML-DSA in X.509 | Proposed Standard, 2026-11 |
| RFC 10082 | Composite ML-DSA in CMS | Proposed Standard, 2026-11 |
| draft-ietf-lamps-pq-composite-kem | Composite ML-KEM in X.509 | Approved, in RFC Editor queue |
| draft-ietf-lamps-cms-composite-kem | Composite ML-KEM in CMS | Approved, in RFC Editor queue |
| RFC 9629 | KEM algorithms in CMS (generic) | Proposed Standard, 2024-08 |

Notes:
- ML-DSA in X.509 is **pure mode only**; the IETF disallowed pre-hash ML-DSA (HashML-DSA) for certificates (Keyfactor EJBCA docs echo this). Expect large CRLs to stream the whole TBS into the signer, which stresses network HSMs.
- ML-KEM keys cannot sign, so a PKCS#10 CSR cannot prove possession. Use CMP/CRMF with encrypted-certificate POP, CA-generated keys, or attestation. Never accept an ML-KEM key without an alternative POP.
- Watch `draft-rosomakho-lamps-mldsa-mlkem-seed-only` (prefer seed-only private key encoding) before choosing key export formats [UNVERIFIED as to adoption].

### CA/Browser Forum and the public Web PKI

- **TLS server certificates**: no PQC algorithm is permitted in the TLS Baseline Requirements as of 2026-12-04. Competing ML-DSA ballot proposals were discussed in the Server Certificate Working Group in 2026 [UNVERIFIED: ballot numbers and outcome not confirmed]. DigiCert states CertCentral does not issue publicly trusted ML-DSA, SLH-DSA, or ML-KEM certificates.
- **S/MIME**: Ballot SMC-013 "Enable PQC Algorithms for S/MIME" (CA/B Forum, 2025-07) [UNVERIFIED: confirm adoption and permitted parameter sets in the current S/MIME BR before issuing].
- **Merkle Tree Certificates (MTC)**: Let's Encrypt (2026-06-03) chose MTCs as its path for post-quantum Web PKI authentication, targeting a staging environment in late 2026 and production in 2027, because ML-DSA-44 signatures (2,420 bytes vs 64 for P-256) push a full chain past ~10 KB per handshake.
- **Chrome ECDSA P-256 CA distrust** (Google, 2026-12-03): starting **2027-03-15**, Chrome intends to stop trusting CA keys using ECDSA P-256 (secp256r1); a site whose chain contains such a CA key gets a full-page interstitial. Google advises: get a replacement certificate before then from a CA that does not use a P-256 key (ideally CNSA 1.0-compliant), migrate your own server keys off P-256, and adopt hybrid X25519MLKEM768; Google says it has contacted all CAs using affected keys. Chrome will also support Merkle Tree Certificates, with CA availability targeted for early 2027. Not stated by Google [UNVERIFIED]: whether locally/enterprise-installed private roots are in scope, whether roots, intermediates or both count beyond "any certificate in the chain", the Chrome version, and how P-384/RSA CA keys are treated.
- **Lifetimes**: Ballot SC-081v3 (April 2025; schedule below from memory of the ballot text, re-check the BR before quoting) cuts maximum TLS validity to 200 days from 2026-03-15, 100 days from 2027-03-15, and 47 days from 2029-03-15, with DCV reuse falling to 10 days [UNVERIFIED]. Short lifetimes are what make a future algorithm swap of leaf certificates a renewal event rather than a project.

Directive: for the public web, deploy hybrid ML-KEM key exchange now and keep classical certificates, but never let a chain served to Chrome contain an ECDSA P-256 CA key after 2027-03-15, and move server (leaf) keys off P-256 as Google advises. Never plan on publicly trusted ML-DSA TLS leaves before a BR ballot and root program policy allow them.

## 3. Migration strategies

| Strategy | What it is | Pros | Cons | Use when |
|---|---|---|---|---|
| **Pure PQC hierarchy** | New root/ICA/leaves all ML-DSA (or SLH-DSA/LMS for roots) | Simple, standards-final (RFC 9881), full PQ protection | Every relying party must parse ML-DSA; no fallback | Closed ecosystems you control end-to-end (IoT fleets, internal mTLS, code signing) |
| **Composite** | One cert, one composite key: ML-DSA + RSA/ECDSA, both signatures must verify (RFC 10073) | Security holds if either algorithm holds; single chain | Relying parties need composite support (thin today); large certs | High-assurance private PKI that distrusts lattice-only maturity |
| **Dual / parallel chains** | Two independent hierarchies (classical and PQC); endpoint serves the one the peer supports, or two certs | Works with legacy clients today; clean cutover | Two hierarchies to run, two sets of policies and monitoring | Mixed fleets; the default enterprise path |
| **Hybrid (non-composite) extensions** | Classical cert carrying alt PQ key/signature in extensions (ITU-T X.509 alt-sig / "catalyst") | Backward compatible | Not the IETF direction; weak library support | Avoid for new designs [UNVERIFIED as to any vendor deprecation] |

Default recommendation: build a **parallel PQC hierarchy** (Microsoft explicitly requires newly installed ML-DSA CAs, no in-place migration), test with composite where your vendor supports it (EJBCA), and keep the classical hierarchy until relying-party support is proven. "Full post-quantum protection requires ML-DSA signatures across the entire certificate chain" (Microsoft AD CS docs): a PQ leaf under an RSA root buys nothing against a quantum forger.

### Algorithm choices

- **Roots**: ML-DSA-87 or SLH-DSA (conservative, hash-based); LMS/XMSS only with HSM-managed state and a known, bounded signing count. CNSA 2.0 specifies ML-DSA-87 for NSS [UNVERIFIED in this pass].
- **Intermediates**: ML-DSA-65 or ML-DSA-87.
- **Leaves**: ML-DSA-44/65 for signatures; ML-KEM-768/1024 only for key-establishment certs (rare; RFC 9935).
- **Code/firmware signing**: LMS/XMSS (SP 800-208) or ML-DSA-87/SLH-DSA; CNSA 2.0 prefers these first.

### Order of migration

1. **Inventory** (CBOM): every CA, cert, key, algorithm, HSM, protocol, relying-party library. Tag by lifetime and by HNDL exposure.
2. **Key exchange first**: enable hybrid X25519MLKEM768 on TLS terminators (done in OpenSSL 3.5+, BoringSSL, Go 1.24+, OpenSSH 10). This needs no certificate changes.
3. **HSM readiness**: confirm firmware supports ML-DSA/SLH-DSA/LMS key generation and signing, and the external-mu / large-message behavior for CRLs.
4. **Stand up a PQC root offline** now. Roots take longest to distribute into trust stores (OS images, firmware, MDM, Java cacerts, container base images).
5. **PQC issuing CAs** under it; pilot with code signing and internal mTLS where you own both ends.
6. **Cross-sign or dual-publish** so legacy relying parties keep validating via the classical chain.
7. **Migrate leaves** by profile as relying parties upgrade; short lifetimes make this a renewal.
8. **Retire classical** hierarchy before NIST IR 8547 disallowance (2035) or your sector deadline.

## 4. Configuration patterns

- Generate test ML-DSA keys and certs with OpenSSL 3.5+ (algorithm names `ML-DSA-44`, `ML-DSA-65`, `ML-DSA-87`, `ML-KEM-768`):

```bash
openssl genpkey -algorithm ML-DSA-65 -out root.key
openssl req -x509 -new -key root.key -subj "/CN=Test PQC Root" -days 3650 -out root.crt
openssl x509 -in root.crt -noout -text | grep -A1 "Signature Algorithm"
```

- EJBCA CLI CSR: `bin/ejbca.sh gencsr --keyalg ML-DSA-44 --sigalg ML-DSA-44 --subjectdn "CN=mldsa subject"` (Keyfactor docs).
- AD CS: new CA install with an ML-DSA key on Windows Server 2025 + KB5087539; templates must use a CNG KSP, purpose Signature, no Key Encipherment/Key Agreement.
- Policy engines (Venafi/CyberArk, DigiCert TLM, EJBCA profiles): add ML-DSA to allowed key types for pilot zones only; block it in public-TLS zones.

## 5. Verification

```bash
# What did the TLS key exchange negotiate? (OpenSSL 3.5+)
openssl s_client -connect host:443 -groups X25519MLKEM768 -brief </dev/null 2>&1 | grep -i -E "group|Negotiated"
# What algorithm signed each cert in the chain?
openssl s_client -connect host:443 -showcerts </dev/null 2>/dev/null | grep -E "^ *[0-9]+ s:|a:PKEY|v:NotBefore"
#   the "a:PKEY: ... sigalg: ..." line per chain element shows key and signature algorithm (OpenSSL 3.2+)
# Chrome P-256 CA distrust (2027-03-15): list key curves of every CA cert in the served chain
openssl s_client -connect host:443 -servername host -showcerts </dev/null 2>/dev/null \
  | openssl crl2pkcs7 -nocrl -certfile /dev/stdin | openssl pkcs7 -print_certs -text -noout \
  | grep -E "Subject:|Issuer:|ASN1 OID|CA:TRUE"
#   prime256v1 on any CA:TRUE cert = affected. The root is usually not sent: look up the last Issuer's key in the trust store too.
# Windows
certutil -dump ca.cer      # look for ML-DSA OID 2.16.840.1.101.3.4.3.17/18/19
```

ML-DSA OIDs (RFC 9881): ML-DSA-44 `2.16.840.1.101.3.4.3.17`, ML-DSA-65 `.18`, ML-DSA-87 `.19`.

Size check: measure handshake bytes with `openssl s_client -msg` or a packet capture; ML-DSA chains can exceed initial congestion windows and middlebox buffers.

## 6. Interim hardening (until PQC certs are deployable)

- Always enable hybrid ML-KEM key exchange on every TLS endpoint you terminate; it protects confidentiality regardless of the certificate algorithm.
- Never create new CA keys on ECDSA P-256 (Chrome distrust from 2027-03-15). Prefer ECDSA P-384 or RSA-3072+ for new long-lived CAs only as a bridge (Google did not state their treatment); NIST IR 8547 deprecates them all after 2030, so plan replacement, not extension.
- Shorten lifetimes: leaves to 90 days or less now (47 days is mandatory for public TLS from 2029-03-15), intermediates to 5 years or less, so the PQC swap is routine.
- Automate everything (ACME, EST, CMP, cert-manager, TLM/Venafi). Manual issuance is the main blocker to algorithm agility.
- Keep root validity aligned with expected PQC cutover; avoid minting new 25-year RSA roots.
- Use AES-256 / SHA-384 for archival and key-escrow wrapping.
- Build crypto agility into relying parties: no pinned algorithms, trust stores updatable over the air.

## 7. Crypto inventory / CBOM

- Discover: network scans (TLS endpoints), CA database exports, cloud cert managers, Kubernetes secrets, HSM key lists, code-signing services, SSH CAs.
- Record per asset: algorithm, key size, signature hash, issuer chain, lifetime, owner, protocol, HNDL exposure, relying-party library version.
- Produce a **CBOM** (CycloneDX 1.6 adds cryptographic asset types) so inventory is machine-readable and diffable [UNVERIFIED: version not confirmed in this pass].
- Tools with PQC-readiness views: DigiCert Trust Lifecycle Manager and Quantum Central, Venafi/CyberArk TLS Protect, Keyfactor Command [UNVERIFIED for Command].

## 8. Gaps and roadmap

- No PQC in public TLS BRs; browsers favor MTC-style approaches for PQ authentication rather than ML-DSA X.509 chains (Let's Encrypt, Chrome) [UNVERIFIED for Chrome's formal policy].
- Composite ML-KEM certificates still awaiting RFC publication.
- OCSP with ML-DSA: DigiCert notes it is "not yet defined in an RFC" for its Software Trust Manager context; Microsoft supports ML-DSA OCSP signing on AD CS Online Responders.
- Relying-party support is the critical path: OS trust stores, Java, browsers, embedded TLS stacks, network appliances.
- FN-DSA (smaller signatures) is not final; re-evaluate leaf algorithm choice when it is.

## Sources

- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04)
- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://docs.digicert.com/en/platform-overview/digicert-solutions-for-post-quantum-computing.html (fetched 2026-12-04)
- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
- https://smallstep.com/blog/post-quantum-cryptography-at-smallstep/ (fetched 2026-12-04)
- https://www.nist.gov/news-events/news/2024/08/announcing-approval-three-federal-information-processing-standards-fips (located 2026-12-04 via search; page not fetched, fetch budget exhausted)
- https://csrc.nist.gov/Projects/stateful-hash-based-signatures (SP 800-208) (located 2026-12-04 via search; page not fetched, fetch budget exhausted)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (located 2026-12-04 via search; page not fetched, fetch budget exhausted)
- https://www.rfc-editor.org/info/rfc9881 (fetched 2026-12-04)
- https://datatracker.ietf.org/group/lamps/documents/ (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
