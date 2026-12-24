# Ubuntu Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Ubuntu ships the crypto libraries every service on the host uses (OpenSSL, GnuTLS, libgcrypt, OpenSSH, Go toolchains, rustls). Canonical's stance: hybrid (classical + ML-KEM) key exchange is the default from 25.10 onward; a system-wide PQ-only option is planned but not shipped [UNVERIFIED].

## Quantum exposure inventory

| Surface | Component | Threat | Priority |
|---|---|---|---|
| TLS servers/clients (nginx, Apache, Squid, curl, APT over HTTPS, snapd) | OpenSSL (APT moved from GnuTLS to OpenSSL in 26.04), Go (snapd, LXD) | Harvest-now-decrypt-later (HNDL) | Urgent |
| SSH administration, sftp, Ansible | OpenSSH | HNDL | Urgent |
| VPN (strongSwan, WireGuard) | various | HNDL | Urgent (see VPN skills) |
| NTP with NTS (chrony, default in 26.04) | TLS-based key establishment | HNDL of session keys (low data value) | Low |
| TLS/mTLS certificates, Squid bump CAs | OpenSSL | Forgery later | Medium |
| SSH host/user keys | OpenSSH | Forgery later | Medium |
| APT archive and snap store signing, Livepatch | OpenPGP / snap assertions | Forgery of long-lived trust | Medium-high, vendor-controlled |
| Secure Boot, TPM-backed FDE | shim, kernel, TPM | Forgery of boot trust | High impact, vendor-controlled |

## Vendor PQC status by version

| Release | OpenSSL | OpenSSH | PQC position |
|---|---|---|---|
| 22.04 | 3.0 | 8.9p1 [UNVERIFIED] | No ML-KEM. OpenSSH may offer `sntrup761x25519-sha512@openssh.com` [UNVERIFIED] |
| 24.04 | 3.0 | 9.6p1 | TLS negotiates classical `X25519` only. SSH default KEX `sntrup761x25519-sha512` (NTRU Prime hybrid; PQ but not NIST ML-KEM). Canonical reportedly intends to try backporting the ML-KEM SSH default to 24.04 after 26.04 shipped [UNVERIFIED: intent and delivery] |
| 25.10 | 3.5.3 | 10.0+ | TLS servers negotiate `X25519MLKEM768` by default; SSH default `mlkem768x25519-sha256`. libgcrypt, wolfSSL and rustls ship ML-KEM/ML-DSA |
| 26.04 LTS | 3.5.5 per USN-8414-1 (ML-KEM, ML-DSA, SLH-DSA, QUIC) | 10.2p1 | Hybrid ML-KEM by default for TLS servers and SSH; sshd warns when a non-PQ key agreement is negotiated; DSA removed. Squid accepts ML-DSA/EdDSA certificate keys |

- FIPS: Ubuntu Pro FIPS modules are certified per LTS; no PQC algorithm in an Ubuntu FIPS module was found in vendor documentation as of 2026-12-04 [UNVERIFIED].
- Known interop issue: the LXD team disabled the Kyber/ML-KEM curves in Go 1.23/1.24 TLS connections to image servers because some middleboxes broke on the larger ClientHello.

## Configuration

On 25.10/26.04 hybrid PQC is on by default; avoid undoing it.

```bash
# OpenSSH: prefer not to set KexAlgorithms at all; if you must, keep hybrids first
# /etc/ssh/sshd_config.d/10-kex.conf
KexAlgorithms mlkem768x25519-sha256,sntrup761x25519-sha512,curve25519-sha256

# nginx on 26.04 (OpenSSL 3.5)
ssl_protocols TLSv1.3 TLSv1.2;
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1;
```

- Never copy CIS/USG or older hardening profiles that pin classical-only KEX/curve lists onto 26.04 without re-adding the hybrid; check the generated `sshd_config.d` and web server configs after applying USG.
- Always keep a classical fallback; 24.04 and older clients do not offer ML-KEM in TLS.
- For Go services built against your own toolchain, PQC depends on that Go version and its `tls.Config.CurvePreferences`, not on the Ubuntu release.
- On 24.04, terminate external TLS on a 26.04 reverse proxy to get hybrid ML-KEM without upgrading the backend.

## Verification

```bash
lsb_release -rs; openssl version; ssh -V
openssl list -kem-algorithms | grep -i ML-KEM
curl -v https://<pq-enabled-test-host> 2>&1 >/dev/null | grep 'SSL connection using'   # shows the group, e.g. X25519MLKEM768
openssl s_client -connect host:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>&1 | grep -iE 'group|Temp Key'
ssh -v -o PreferredAuthentications=none user@host 2>&1 | grep 'kex: algorithm:'
sshd -T | grep -i kexalgorithms
journalctl -u ssh | grep -i 'post-quantum\|not post-quantum'   # 26.04 sshd warning on non-PQ KEX [log text UNVERIFIED]
```

## Interim hardening (22.04, 24.04)

- Plan the move to 26.04 LTS as the TLS PQC fix; OpenSSL 3.0 in 22.04/24.04 has no ML-KEM.
- On 24.04 keep the default `sntrup761x25519-sha512` SSH KEX; never pin `curve25519-sha256` alone.
- TLS 1.3 only where clients allow; AES-256 for bulk and LUKS/TPM FDE.
- Shorten certificate lifetimes and automate renewal; inventory hand-set KEX/group lists across `/etc`.

## Gaps and roadmap

- System-wide PQ-only (non-hybrid) configuration: planned by Canonical, not shipped [UNVERIFIED].
- ML-DSA SSH authentication: not in OpenSSH 10.2.
- PQ signing for the APT archive, snap store and Secure Boot chain: not announced [UNVERIFIED].
- Falcon (expected FIPS 206) and HQC (backup KEM) tracked by Canonical; not packaged as defaults [UNVERIFIED].

## Sources

- https://ubuntu.com/blog/ubuntu-26-04-lts-security-updates (fetched 2026-12-04)
- https://documentation.ubuntu.com/release-notes/26.04/summary-for-lts-users/ (fetched 2026-12-05)
- https://ubuntu.com/security/notices/USN-8414-1 (fetched 2026-12-05; 26.04 openssl 3.5.5-1ubuntu3.2, 24.04 3.0.13, 22.04 3.0.2)
- https://csrc.nist.gov/pubs/fips/203/final (ML-KEM standard; not re-fetched in this pass)
