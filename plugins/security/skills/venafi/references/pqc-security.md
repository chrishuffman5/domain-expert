# Venafi / CyberArk Machine Identity Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Venafi is now part of Palo Alto Networks via CyberArk (products rebranded as Certificate Manager; see SKILL.md for current names). As of 2026-12-05 the self-hosted docs on docs.venafi.com (v26.2) call TPP "Trust Protection Foundation" and carry a Palo Alto Networks copyright; the encryption-drivers page read that day did not cover ML-DSA, so the markers below stand. Venafi is mainly a control plane: it enforces policy, discovers certificates, and brokers issuance from CAs (DigiCert, Entrust, AD CS, EJBCA, its own built-in CA). PQC certificates therefore also depend on the issuing CA. Standards background is in the `pki` skill's PQC reference.

## 1. Quantum exposure inventory

| Area | Crypto | Quantum risk |
|---|---|---|
| Managed certificates (TLS, mTLS, device, code signing) | Issuing CA signatures + subject keys | Forgery-later; inventory is Venafi's main PQC value |
| CodeSign Protect signing keys (HSM-backed) | Code/artifact signatures | High: long-lived signed artifacts |
| Firefly / built-in CA / VaaS issuing keys | Signatures | Forgery-later |
| TPP/TLS Protect platform UI, API, drivers to CAs and endpoints | TLS key exchange | **Harvest-now-decrypt-later** on traffic carrying private keys during provisioning |
| Private key provisioning to endpoints (F5, load balancers, servers) | Keys transported over TLS/SSH | HNDL: provisioning sessions carry private keys |
| Secret store / vault encryption | Symmetric + HSM wrapping | Symmetric is fine at AES-256; HSM wrapping keys depend on HSM |

## 2. Vendor PQC status

- **October 2, 2024** (Venafi press release, Machine Identity Security Summit): TLS Protect and CodeSign Protect, on Venafi's Control Plane for Machine Identities, support "NIST-approved post-quantum algorithms", including **ML-DSA and SLH-DSA**, with tools for testing PQC migrations; teams can issue TLS certificates and sign code with the new algorithms. Stated as available on that date.
- Which issuing CAs, connectors, and TPP (self-hosted) versions support ML-DSA is not detailed in the press release [UNVERIFIED: check CyberArk Certificate Manager docs for supported key algorithms per CA connector].
- ML-KEM certificates, composite certificates, and LMS/XMSS: not mentioned [UNVERIFIED].
- Current CyberArk-branded PQC features (e.g. quantum-readiness dashboards) were not confirmed in this pass [UNVERIFIED].
- FIPS validation of PQC paths: not stated.

## 3. Configuration

- **Policy**: in pilot policy folders/issuing templates, add ML-DSA (and SLH-DSA where the CA supports it) to allowed key algorithms; keep public-TLS policy folders restricted to RSA/ECDSA (CA/B Forum allows no PQC). Example in TPP terms (adapt to your UI/API version):

```
Policy folder: \VED\Policy\PQC-Pilot
  Allowed Key Types: ECDSA P-256+, ML-DSA (per CA support)
  CA Template: <EJBCA / DigiCert Private CA / AD CS 2025 ML-DSA template>
```

- **CodeSign Protect**: create a PQC signing project only for internal verifiers that accept ML-DSA/SLH-DSA; keep classical signatures for public platform verification.
- **Reporting**: build a report/dashboard of certificates by key algorithm and size to drive the inventory (RSA, ECDSA, Ed25519 are all quantum-vulnerable per NIST IR 8547).
- **Endpoints**: Venafi provisions certs but does not set TLS groups; enable hybrid X25519MLKEM768 on each endpoint's TLS stack (load balancer, web server).

## 4. Verification

```bash
# vcert (Venafi CLI) retrieves a cert; inspect its algorithms with OpenSSL 3.5+
vcert pickup -u https://tpp.example.com -t <access-token> --pickup-id '\VED\Policy\PQC-Pilot\app.example.com' --file app.pem
openssl x509 -in app.pem -noout -text | grep -E "Public Key Algorithm|Signature Algorithm"
openssl s_client -connect tpp.example.com:443 -groups X25519MLKEM768 -brief </dev/null 2>&1 | grep -i group
```

Check `vcert` flag names against your installed version (`vcert pickup -h`).

## 5. Interim hardening

- Use discovery (network and CA import) to build a complete certificate inventory with algorithm, owner, and expiry; this is the CBOM base.
- Enforce maximum validity in policy (align with CA/B: 200 days from 2026-03-15, 47 days by 2029-03-15) and automate renewal/provisioning.
- Flag every certificate whose chain contains an ECDSA P-256 CA key and replace it before 2027-03-15 (Chrome distrust, Google 2026-12-03); public-CA issuing templates must point at CAs without P-256 keys, and Google advises moving server keys off P-256 too (tighten `Allowed Key Types` beyond `ECDSA P-256+`).
- Ban new long-lived RSA/ECDSA private roots in policy; require a PQC-capable CA for new private hierarchies.
- Prefer central key generation in HSMs and short provisioning paths over TLS 1.3.

## 6. Gaps and roadmap

- PQC issuance depends on the downstream CA and on relying parties; Venafi cannot make an endpoint accept ML-DSA.
- Public TLS PQC is blocked by CA/B Forum rules.

## Sources

- https://www.cyberark.com/press/venafi-unveils-new-product-capabilities-to-help-organizations-prepare-for-a-multi-cloud-and-post-quantum-future/ (fetched 2026-12-04)
- https://venafi.com/blog/how-venafi-multi-cloud-and-post-quantum-innovations-help-you-forge-the-future-of-cybersecurity (located 2026-12-04 via search; not fetched, fetch budget exhausted)
- https://www.cyberark.com/resources/machine-identity-security/cyberark-certificate-manager-saas (located 2026-12-04 via search; not fetched)
- https://learn.microsoft.com/windows-server/identity/ad-cs/ml-dsa-overview (fetched 2026-12-04)
- https://docs.keyfactor.com/ejbca/9.6/post-quantum-cryptography-keys-and-signatures (fetched 2026-12-04)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
