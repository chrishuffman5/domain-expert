# Python: Post-Quantum Cryptography (PQC)

Last verified: 2026-12-05 (Paramiko and bundled OpenSSL: 2026-12-25) against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

CPython's `ssl` module, `urllib`, `http.client`, `requests`/`urllib3`, `httpx`, `aiohttp`, boto3/botocore, and every Python web framework (Django, Flask, FastAPI/uvicorn) use **the OpenSSL that the interpreter's `_ssl` extension is linked against**. PQC is decided by that OpenSSL version plus the OS crypto policy, not by the Python version alone. Application-level primitives come from the **`cryptography`** package (pyca).

## Quantum exposure inventory

| Use | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Outbound HTTPS in scripts (`requests`, `httpx`, boto3, `urllib`) | TLS key exchange | Harvest-now-decrypt-later | High |
| TLS servers (uvicorn/gunicorn `--certfile`, `ssl.SSLContext` servers) | TLS key exchange | Harvest-now-decrypt-later | High |
| SSH automation (`paramiko`, `asyncssh`, `fabric`) | SSH KEX + host keys | KEX harvestable; host-key forgery later | High (KEX) |
| JWT (`PyJWT`, `python-jose`, `authlib`) | RS256/ES256/EdDSA | Token forgery later | Medium |
| File encryption/signing with `cryptography` (RSA-OAEP, ECDH, ECDSA) | Public-key | HNDL for encrypted archives | High if data is long-lived |

## Vendor PQC status

- **`ssl` module:** groups come from OpenSSL. With OpenSSL **3.5+**, `X25519MLKEM768` is in the default keyshare, so Python gets hybrid PQ TLS with no code changes. python.org 3.14.8 (2026-09-30) updated the bundled OpenSSL to 3.5.9 for Windows and macOS (python.org release page). Homebrew `python@3.14` uses Homebrew `openssl@3` (3.5+ = PQ). On Linux, Python links the system libssl: OpenSSL 3.5+ is necessary but not sufficient; the system crypto policy must include PQ groups.
- **Group selection API:** before Python 3.15 the only knob is `SSLContext.set_ecdh_curve(name)`, which takes a single curve and so cannot express a hybrid preference list. CPython issue gh-136306 added `SSLContext.set_groups()`, `SSLContext.get_groups()` (OpenSSL 3.5+), and `SSLSocket.group()` (OpenSSL 3.2+) for **Python 3.15**, motivated by OpenSSL 3.5 PQ groups. All three are marked "Added in version 3.15" in the 3.15 `ssl` docs (Python 3.15 is released). Source: CPython issue gh-136306; docs.python.org 3.15 `ssl` reference.
- **`cryptography` (pyca):** 47.0.0 (2026-04-24) added ML-KEM and ML-DSA modules requiring AWS-LC/BoringSSL builds; **48.0.0 (2026-05-04)** made ML-KEM and ML-DSA available in the wheels when using OpenSSL 3.5.0+; 49.0.0 added ML-DSA X.509 cert/CSR/CRL signing; 50.0.0 verifies ML-DSA-44/65/87 in X.509 by default; 51.0.0 (2026-12-01) added composite ML-DSA-44+Ed25519 for OpenSSH `ssh-mldsa44-ed25519` keys. No SLH-DSA entries. Source: cryptography changelog.
- **JWT:** ML-DSA for JOSE/COSE is published as RFC 9964. PyJWT/authlib ML-DSA support not confirmed [UNVERIFIED].

## Configuration

```bash
python3 -c "import ssl; print(ssl.OPENSSL_VERSION)"            # need OpenSSL >= 3.5
python3 -c "import cryptography; print(cryptography.__version__)"  # >= 48 for ML-KEM/ML-DSA on OpenSSL 3.5
# Amazon Linux 2023 (AL2023.12+): enable PQ crypto policy for system OpenSSL
sudo update-crypto-policies --set DEFAULT:PQ
```

Python 3.15+ explicit groups (hybrid first):

```python
ctx = ssl.create_default_context()
ctx.minimum_version = ssl.TLSVersion.TLSv1_3
ctx.set_groups("X25519MLKEM768:X25519:P-256")   # Python 3.15+, OpenSSL 3.5+
```

- Never call `ctx.set_ecdh_curve("prime256v1")` in new code: it pins one classical curve and removes the hybrid group.
- On Python < 3.15 with OpenSSL 3.5+, leave groups at the default; to force hybrid-only, use the OpenSSL config (`openssl.cnf` `Groups` under a `system_default` section) [UNVERIFIED directive path] or the distro crypto policy.
- ML-KEM in `cryptography` (classes added in 47.0.0; in OpenSSL 3.5+ wheels from 48): `MLKEM768PrivateKey` / `MLKEM1024PrivateKey` with `generate()`, `public_key()`, `decapsulate()`; public keys have `encapsulate()`. `generate()` raises `UnsupportedAlgorithm` if the backend lacks ML-KEM.

```python
from cryptography.hazmat.primitives.asymmetric import mlkem
priv = mlkem.MLKEM768PrivateKey.generate()
pub = priv.public_key()
```

## Verification

```python
import socket, ssl
ctx = ssl.create_default_context()
with ctx.wrap_socket(socket.create_connection(("example.com", 443)), server_hostname="example.com") as s:
    print(s.version(), getattr(s, "group", lambda: "n/a (Python < 3.15)")())
```

```bash
openssl s_client -connect example.com:443 -groups X25519MLKEM768 -tls1_3 </dev/null 2>/dev/null | grep -i 'group\|Temp Key'
```

## Interim hardening

- Use current python.org installers (3.14.8 and later ship OpenSSL 3.5.9 or newer), Homebrew Python, or a container base image with OpenSSL 3.5+; check `ssl.OPENSSL_VERSION` in CI.
- Paramiko 5.1.0 (2026-10-17) added the hybrid `mlkem768x25519-sha256` key exchange. It is first in the preference list when the installed `cryptography` exposes ML-KEM (checked with paramiko 5.1.0 and cryptography 51.0.1). There is no `sntrup761` support. On older Paramiko, shell out to OpenSSH 10+.
- Encrypt long-lived data with AES-256-GCM; avoid RSA key transport for archives.
- JWT: short lifetimes, JWKS rotation, keys in KMS.

## Gaps and roadmap

- No hybrid group API before Python 3.15 (3.15 adds `set_groups()`).
- `cryptography` has no SLH-DSA yet (per changelog).

## Sources

- https://github.com/python/cpython/issues/136306 (fetched 2026-12-04)
- https://docs.python.org/3.15/whatsnew/3.15.html (fetched 2026-12-04, search listing only)
- https://docs.python.org/3.15/library/ssl.html (fetched 2026-12-05)
- https://www.python.org/downloads/release/python-3148/ (fetched 2026-12-05)
- https://cryptography.io/en/latest/hazmat/primitives/asymmetric/mlkem/ (fetched 2026-12-05)
- https://cryptography.io/en/latest/changelog (fetched 2026-12-04)
- https://datatracker.ietf.org/doc/rfc9964/ (fetched 2026-12-04)
- https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf (fetched 2026-12-04)
