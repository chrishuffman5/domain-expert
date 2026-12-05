# TabICL Encryption and Post-Quantum Status

> Baseline from the official soda-inria/tabicl repository fetched 2026-12-05. Documentation baseline, not a runtime audit. TabICL is a local Python library: you own storage and transport.

## Storage encryption

- No hosted service: the README presents TabICL as a pip-installable library that runs locally, so no vendor holds your tables.
- Checkpoints (e.g. `tabicl-classifier-v2-20260212.ckpt`) auto-download from Hugging Face on first use (`allow_auto_download=True`; `model_path=None` default). The Hugging Face repo is under the first author's personal account, not the soda-inria org (vet first).
- Checkpoints and cached training tables are plaintext files: encrypt the cache directory, feature stores and any persisted fitted estimators with volume or KMS-backed storage encryption.

## Transport encryption

- Only outbound traffic is the checkpoint download over HTTPS, using the Python `ssl` module (OpenSSL linkage of your interpreter).
- Any prediction service you wrap around TabICL: your TLS terminator decides protocol and groups.

## Post-quantum status

- No PQC statement; nothing to configure inside TabICL.
- PQ for the download depends on your Python's OpenSSL (3.5+ offers X25519MLKEM768 by default) and on the download host.
- The README documents no checksum or signature verification; SHA-256 digests you record resist quantum attack.

## Actions

1. Disable auto-download in production: pre-fetch checkpoints, pass `model_path=`, and verify a recorded SHA-256 before load.
2. Run on Python linked to OpenSSL 3.5+ (`python -c 'import ssl; print(ssl.OPENSSL_VERSION)'`).
3. Put any TabICL prediction service behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator; keep the inference port private.
4. Encrypt checkpoint caches and stored training tables.
5. Test the download host: `openssl s_client -connect <host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group`.

## Verification gaps

- Checkpoint license and an official (org-owned) checkpoint location not confirmed on vendor pages [UNVERIFIED].

## Sources

- https://github.com/soda-inria/tabicl (fetched 2026-12-05)
- https://github.com/soda-inria/tabicl/blob/main/LICENSE (cited in SKILL.md; not re-fetched)
