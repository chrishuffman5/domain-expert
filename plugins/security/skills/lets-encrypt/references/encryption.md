# Let's Encrypt Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05, updated 2026-12-25. Documentation baseline, not a runtime audit: verify against the running ACME client and server.

## Storage encryption

- Let's Encrypt (the CA) stores no customer data you manage beyond ACME accounts and issued certificates (public, in CT logs).
- The secrets that matter live on your host: certificate private keys and the ACME account key.
- Certbot: keys and certs in `/etc/letsencrypt/live/<domain>/` (symlinks into `archive/`). Private keys are `0600` since Certbot 0.29.0 and directories `0700`. Keys are NOT encrypted on disk: the server must read them. Protect with filesystem permissions, disk encryption and backup encryption.
- acme.sh and other clients: same model (plaintext key files in their home or config dir); restrict permissions and exclude them from world-readable backups.
- Certbot key defaults: `--key-type` default `ecdsa` with `--elliptic-curve` default `secp384r1` (P-384) since Certbot 5.11.0 (earlier 2.0+ releases used P-256); `--rsa-key-size` default 2048.

## Transport encryption

- ACME API (`acme-v02.api.letsencrypt.org`) is HTTPS only; client TLS comes from the client's runtime (Python/OpenSSL for Certbot, curl/OpenSSL for acme.sh, Go for lego/Caddy/Traefik).
- HTTP-01 challenges run over plain HTTP on port 80 by design (the token is not secret); TLS-ALPN-01 uses port 443; DNS-01 needs no inbound port.
- The certificate does not decide key exchange: the TLS version and groups of your site come from your web server or load balancer.
- Current CA keys (letsencrypt.org/certificates): ISRG Root X1 RSA 4096, ISRG Root X2 ECDSA P-384; issuing intermediates YE1/YE2 ECDSA P-384 and YR1/YR2 RSA 2048 (Gen Y hierarchy; Root YE/YR not yet in major trust stores). ECDSA leaves chain through YE*, RSA leaves through YR*.

## Post-quantum status

- Only RSA/ECDSA certificates in production; Merkle Tree Certificates are test-only in staging, with general availability targeted for early February 2027. Public Web PKI allows no PQC signatures yet.
- Chrome intends to stop trusting ECDSA P-256 CA keys from 2027-03-15 (Google, 2026-12-03). LE's current roots and intermediates are RSA or P-384, so the LE chain itself is not P-256; Certbot 5.11.0+ also defaults leaf keys to P-384.
- Quantum protection available now is hybrid ML-KEM on your TLS terminator. Details: `references/pqc-security.md`.

## Actions

1. Enable `X25519MLKEM768` on the web server or load balancer that serves the LE certificate (OpenSSL 3.5+, Go 1.24+).
2. Use P-384 leaf keys: Certbot 5.11.0+ does by default; on older versions pass `--key-type ecdsa --elliptic-curve secp384r1`.
3. Keep `/etc/letsencrypt` (or the acme.sh home) at `0700`/`0600`, encrypt the disk and backups, and never commit keys.
4. Fully automate renewal and deployment so MTC/PQ profiles become a client-config change.

## Verification gaps

- Supported `--elliptic-curve` values: Certbot docs say "SECG curve name, see RFC 8446" and do not list them inline.
- TLS versions and groups offered by the ACME API endpoint itself: not stated in the pages read (2026-12-05).

## Sources

- https://eff-certbot.readthedocs.io/en/stable/using.html (Certbot user guide; fetched 2026-12-05)
- https://letsencrypt.org/certificates/ (fetched 2026-12-05)
- https://letsencrypt.org/2026/06/03/pq-certs.html (fetched 2026-12-04)
- https://letsencrypt.org/2026/12/03/crypto-algorithms (read 2026-12-25)
- https://github.com/certbot/certbot/blob/main/certbot/CHANGELOG.md (read 2026-12-25)
- https://blog.google/security/keeping-https-connections-safe-in-chrome/ (Google, Chrome P-256 CA distrust; fetched 2026-12-05)
