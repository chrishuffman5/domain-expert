# Let's Encrypt Post-Quantum Cryptography (PQC)

Last verified: 2026-12-25 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Standards background (RFC 9881, CA/B Forum, Merkle Tree Certificates) is in the `pki` skill's PQC reference.

## 1. Quantum exposure inventory

| Area | Crypto | Quantum risk |
|---|---|---|
| Your server's TLS sessions using an LE cert | Key exchange in your TLS stack | **Harvest-now-decrypt-later**; fixed in your web server/TLS library, not by Let's Encrypt |
| LE-issued leaf certs (RSA/ECDSA) | CA signature + your key | Forgery-later; 90/45/6-day lifetimes keep exposure short |
| LE roots and intermediates | CA signatures | Forgery-later; root replacement is LE's and browsers' job |
| ACME account key (certbot, acme.sh) | JWS signatures (RSA/ECDSA) | Forgery-later; could let an attacker act as your ACME account |
| ACME API traffic | TLS to acme-v02 | HNDL; low value (no secrets beyond account actions) |

## 2. Vendor PQC status

- **Today**: Let's Encrypt issues only classical (RSA, ECDSA) certificates. "Nothing changes for current users" (2026-06-03).
- **Plan**: Let's Encrypt is implementing **Merkle Tree Certificates** (ML-DSA) and on 2026-12-03 said it is accelerating, aiming for general availability in early February 2027 with no committed timeline. A test-only `mtcshortlived` profile (6-day, ML-DSA keys only) runs in staging. Post-quantum certificates will remain free and automated through ACME clients.
- **ML-DSA X.509**: not a committed deliverable; LE tracks RFC 9881 and `draft-ietf-tls-mldsa` and notes ML-DSA-44 signatures (2,420 bytes vs 64 for ECDSA P-256) would push a handshake past ~10 KB.
- **PQ key exchange on LE infrastructure**: not stated in the post. LE urges server operators to enable hybrid ML-KEM because major browsers and OSes already support it.
- **Chrome (Google, 2026-12-03)**: from 2027-03-15 Chrome intends to stop trusting CA keys using ECDSA P-256; Chrome will support Merkle Tree Certificates, with CA availability targeted for early 2027. Let's Encrypt's current CA keys are not P-256: ISRG Root X1 and Root YR are RSA 4096, ISRG Root X2 and Root YE are ECDSA P-384, issuing intermediates YE1/YE2 are ECDSA P-384 and YR1/YR2 are RSA 2048 (letsencrypt.org/certificates, fetched 2026-12-05). Still check chains you pin or cache.
- **CA/B Forum**: no PQC algorithm is allowed in public TLS certificates yet, so no public CA can issue ML-DSA TLS leaves (see `pki`).

## 3. Configuration (what you control)

PQC protection for an LE-certified site comes from the web server's TLS stack:

```nginx
# nginx built against OpenSSL 3.5+ (X25519MLKEM768 is in OpenSSL's default group list there)
ssl_protocols TLSv1.3 TLSv1.2;
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;
```

- Caddy and other Go servers inherit Go crypto/tls, which offers X25519MLKEM768 by default on Go 1.24+ builds [UNVERIFIED for your Caddy version].

- Prefer ECDSA certificate keys for smaller handshakes; that leaves byte budget for ML-KEM key shares. Certbot 5.11.0+ defaults to P-384; on older versions request it with `certbot --key-type ecdsa --elliptic-curve secp384r1`.
- Keep ACME clients current so you can opt into MTC/PQ profiles when LE ships them (ACME profiles are how LE already exposes 6-day and 45-day certs).

## 4. Verification

```bash
openssl s_client -connect example.com:443 -groups X25519MLKEM768 -brief </dev/null 2>&1 | grep -i -E "group|protocol"
openssl s_client -connect example.com:443 </dev/null 2>/dev/null | openssl x509 -noout -text | grep -E "Public Key Algorithm|Signature Algorithm"
```

Browser check: Chrome DevTools > Security shows the key exchange group (X25519MLKEM768).

## 5. Interim hardening

- Always enable hybrid ML-KEM on the TLS terminator; this is the only quantum protection available for public sites today.
- Use short-lived profiles (45-day or 6-day) where automation is solid; algorithm changes then roll out with normal renewal.
- Fully automate renewal and deployment; a manual step will block the MTC/PQ transition.
- Rotate ACME account keys periodically and store them like any credential.

## 6. Gaps and roadmap

- No production PQ certificates yet; early February 2027 is a target that depends on root programs and browsers.
- MTC requires browser/relying-party support; non-browser clients may need ML-DSA X.509 instead [UNVERIFIED: LE has not said it will offer both].

## Sources

- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
- https://letsencrypt.org/2026/12/03/crypto-algorithms (read 2026-12-25)
- https://letsencrypt.org/docs/profiles/ (read 2026-12-25)
- https://www.rfc-editor.org/info/rfc9881 (fetched 2026-12-04)
- https://letsencrypt.org/certificates/ (CA key types; fetched 2026-12-05)
- https://eff-certbot.readthedocs.io/en/stable/using.html (Certbot `--key-type`/`--elliptic-curve` defaults; fetched 2026-12-05)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome Security Team, 2026-12-03; fetched 2026-12-05)
