# Python Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify with `python -c "import ssl; print(ssl.OPENSSL_VERSION)"`.

## Storage encryption

- CPython stores no secrets of its own. At-rest encryption in scripts comes from the `cryptography` package (Fernet, AES-GCM) with keys from a KMS or secret manager.
- Credential stores around Python: `~/.netrc`, `~/.pypirc` (plaintext upload tokens), `pip.conf` index URLs with embedded credentials, `.env` files. Keep them `chmod 600` and out of images.
- The third-party `keyring` package delegates to the OS store (Windows Credential Manager, macOS Keychain, Secret Service); its behaviour is not covered by python.org docs.

## Transport encryption

- `ssl`, `urllib`, `http.client`, `requests`, `httpx`, and boto3 use the OpenSSL linked into the interpreter's `_ssl` module.
- `ssl.create_default_context()` (client) sets `CERT_REQUIRED` and `check_hostname`; `PROTOCOL_TLS_CLIENT` / `PROTOCOL_TLS_SERVER` use TLS 1.2 as minimum. Never disable verification (`verify=False`, `CERT_NONE`).
- python.org Windows/macOS installers bundle OpenSSL: 3.14.8 (2026-09-30) bundles 3.5.9 (python.org release page); the CPython build files for 3.14.11 and 3.15.3 (2026-12-08) use 3.5.10 on Windows.
- Since 3.13, `ssl.create_default_context()` also sets `VERIFY_X509_STRICT` and `VERIFY_X509_PARTIAL_CHAIN`, so malformed private-CA certificates that 3.12 accepted can fail. 3.15.2 rejects chains with a set of compromised eMudhra intermediates (CVE-2026-115557). Linux builds link the system libssl and follow the distro crypto policy.
- Python 3.15 adds `SSLContext.set_groups()`, `get_groups()`, and `SSLSocket.group()` for key-exchange group control and inspection.

## Post-quantum status

- OpenSSL 3.5+ gives hybrid `X25519MLKEM768` by default; on Linux the crypto policy must also include PQ groups (AL2023: `update-crypto-policies --set DEFAULT:PQ`).
- `cryptography` 47.0.0 added `cryptography.hazmat.primitives.asymmetric.mlkem` (`MLKEM768PrivateKey`, `MLKEM1024PrivateKey`); 48.0.0 enabled ML-KEM/ML-DSA in wheels on OpenSSL 3.5+.
- Read `pqc-security.md` for the version matrix, group configuration, and verification.

## Actions

1. Use current python.org installers (3.14.11 or 3.15.3), Homebrew Python, or images with OpenSSL 3.5+; assert `ssl.OPENSSL_VERSION` in CI.
2. On Linux, enable PQ groups in the system crypto policy where the distro supports it.
3. Never call `set_ecdh_curve()` with a classical curve; on 3.15+ use `set_groups("X25519MLKEM768:X25519:...")` if you must set groups.
4. Remove `verify=False` and plaintext tokens in `.pypirc` / `.netrc`; inject credentials at runtime.

## Verification gaps

- Minimum OpenSSL version for `set_groups()` / `group()`: not stated in the 3.15 `ssl` docs (CPython issue gh-136306 says 3.5+ / 3.2+).
- `keyring` backends and their encryption: third-party, not documented by the PSF.

## Sources

- https://docs.python.org/3.15/library/ssl.html (fetched 2026-12-05)
- https://www.python.org/downloads/release/python-3148/ (fetched 2026-12-05)
- https://cryptography.io/en/latest/hazmat/primitives/asymmetric/mlkem/ (fetched 2026-12-05)
- https://github.com/python/cpython/issues/136306 (fetched 2026-12-04)
