# Debian Post-Quantum Cryptography (PQC)

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Debian ships the crypto libraries every service on the host links against (OpenSSL, GnuTLS, libgcrypt, OpenSSH). Debian has no RHEL-style system-wide crypto policy, so PQC behavior is whatever the upstream defaults of the packaged versions are, plus any per-service overrides you add.

## Quantum exposure inventory

| Surface | Component | Threat | Priority |
|---|---|---|---|
| TLS servers and clients (nginx, Apache, Postfix, curl, APT over HTTPS) | OpenSSL, GnuTLS | Harvest-now-decrypt-later (HNDL) on key exchange | Urgent |
| SSH administration, sftp, Ansible, rsync over SSH | OpenSSH | HNDL on key exchange | Urgent |
| IPsec / WireGuard VPN | strongSwan, libreswan, WireGuard (Curve25519) | HNDL | Urgent (see the VPN skills) |
| TLS certificates, mTLS client certs | OpenSSL, GnuTLS | Forgery later | Medium |
| SSH host/user keys | OpenSSH | Forgery later | Medium |
| APT archive signing (OpenPGP release keys) | apt, Sequoia `sqv` / gpgv | Forgery of long-lived repo trust | Medium-high |
| Secure Boot (shim, GRUB, kernel, DKMS module signing keys) | shim, MOK | Forgery of boot trust | High impact, slow to change |
| LUKS disk encryption | cryptsetup (symmetric) | Symmetric only | Low (use AES-256) |

## Vendor PQC status by version

Debian publishes no PQC-specific statement; status follows the packaged upstream versions.

| Release | OpenSSL | OpenSSH | PQC position |
|---|---|---|---|
| 11 bullseye | 1.1.1 | 8.4p1 [UNVERIFIED] | No ML-KEM anywhere. EOL; migrate |
| 12 bookworm | 3.0 | 9.2p1 | No ML-KEM in TLS. OpenSSH 9.x upstream defaults to the hybrid `sntrup761x25519-sha512@openssh.com` KEX, which is post-quantum (NTRU Prime, not NIST ML-KEM) [UNVERIFIED for Debian's build] |
| 13 trixie | 3.5 | 10.0p1 | OpenSSL 3.5 brings ML-KEM, ML-DSA, SLH-DSA and the hybrid TLS 1.3 group `X25519MLKEM768`; OpenSSH 10.0 defaults to `mlkem768x25519-sha256` (upstream defaults; same versions verified as PQ-by-default on Ubuntu 25.10) |

- Debian 12 to 13 is the PQC upgrade for TLS: OpenSSL 3.0 has no ML-KEM.
- FIPS: Debian ships no FIPS-validated OpenSSL module; no PQC FIPS status applies.
- APT/OpenPGP: no post-quantum Debian archive signing key has been announced as of 2026-12-04 [UNVERIFIED].

## Configuration

Debian 13 needs no change to get hybrid PQC; the job is to avoid disabling it.

```bash
# OpenSSH: do not pin KexAlgorithms; if you must, keep the PQ hybrids first
# /etc/ssh/sshd_config.d/10-kex.conf
KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,sntrup761x25519-sha512@openssh.com,curve25519-sha256

# nginx (OpenSSL 3.5): only set ssl_ecdh_curve if you need to; keep the hybrid first
ssl_protocols TLSv1.3 TLSv1.2;
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;

# Apache httpd (mod_ssl, OpenSSL 3.5)
SSLOpenSSLConfCmd Groups X25519MLKEM768:X25519:prime256v1
```

- Never copy pre-2025 hardening snippets that set `KexAlgorithms curve25519-sha256,...` or `ssl_ecdh_curve X25519:prime256v1`; they silently remove PQC on trixie.
- Always keep a classical fallback group after the hybrid; peers on bookworm/OpenSSL 3.0 do not offer ML-KEM.
- GnuTLS-linked services use GnuTLS priority strings, not OpenSSL group names; check the GnuTLS version in trixie before enabling hybrid groups there [UNVERIFIED].
- ML-DSA certificates: OpenSSL 3.5 can generate them (`openssl genpkey -algorithm ML-DSA-65`), but public CAs do not issue them; limit to private-PKI pilots and keep ECDSA/RSA chains.

## Verification

```bash
cat /etc/debian_version; openssl version; ssh -V
openssl list -kem-algorithms | grep -i ML-KEM
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 | grep -iE 'group|Temp Key'
ssh -Q kex | grep -E 'mlkem|sntrup'
ssh -v -o PreferredAuthentications=none user@host 2>&1 | grep 'kex: algorithm:'
sshd -T | grep -i kexalgorithms
grep -rn -i 'KexAlgorithms\|ecdh_curve\|Groups' /etc/ssh /etc/nginx /etc/apache2 2>/dev/null   # find overrides
```

## Interim hardening (11, 12, or services pinned to old libraries)

- Upgrade to trixie for ML-KEM TLS; on bookworm keep the OpenSSH default sntrup761 hybrid KEX and never remove it.
- Front bookworm TLS services with a trixie-based reverse proxy or load balancer so the external handshake is hybrid.
- TLS 1.3 only where clients allow; hybrid groups are TLS 1.3-only.
- AES-256 for LUKS and bulk ciphers; shorten certificate lifetimes and automate renewal (certbot/ACME).
- Inventory hand-set KEX/group/cipher lists across `/etc` before and after each upgrade.

## Gaps and roadmap

- No Debian-specific PQC roadmap or system-wide crypto policy found in vendor documentation as of 2026-12-04.
- No ML-DSA SSH authentication in OpenSSH 10.0.
- PQ OpenPGP for APT archive signing and PQ Secure Boot signing: not announced [UNVERIFIED].

## Sources

- https://www.debian.org/releases/stable/release-notes/whats-new.html (fetched 2026-12-04; OpenSSL 3.0 to 3.5, OpenSSH 9.2p1 to 10.0p1)
- https://discourse.ubuntu.com/t/post-quantum-support-in-the-upcoming-26-04-lts/76840 (fetched 2026-12-04; secondary for Debian: upstream OpenSSL 3.5 / OpenSSH 10.0 PQ defaults observed on Ubuntu)
- https://csrc.nist.gov/pubs/fips/203/final (ML-KEM standard; not re-fetched in this pass)
