# TabPFN Encryption and Post-Quantum Status

> Baseline from Prior Labs documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify the package and API version in use.

## Storage encryption

- Hosted API (`tabpfn-client`): "Uploaded data may be stored temporarily for reproducibility and caching"; you can opt out of storage or request deletion by contacting Prior Labs. Only minimal metadata for authentication, billing and audit is retained.
- "Data stored on our servers is fully encrypted at rest" (algorithm not named); keys are managed and rotated by Prior Labs. No customer-managed key option is mentioned.
- Prior Labs states TabPFN foundation models are never trained or fine-tuned on customer data.
- Enterprise on-prem/VPC deployments are offered via AWS SageMaker and Azure AI Foundry; storage then follows that cloud (see cloud-platforms skills).
- Local package: weights download from `huggingface.co/Prior-Labs` to `~/.cache/tabpfn/` (Linux), `~/Library/Caches/tabpfn/` (macOS) or `%APPDATA%\tabpfn\` (Windows), or `TABPFN_MODEL_CACHE_DIR`; plaintext, so encrypt the cache volume.
- Gated weights: license acceptance via PriorLabs login; the token is cached locally (or `TABPFN_TOKEN` in CI). Treat the token as a secret.

## Transport encryption

- Hosted API: "All communication is encrypted in transit using TLS 1.2+". The API hostname is not stated on the security page.
- Weight downloads and API calls use the Python `ssl` module of your interpreter.

## Post-quantum status

- No Prior Labs PQC statement; TLS 1.2+ floor only.
- PQ for downloads and API calls needs Python linked to OpenSSL 3.5+ and a server that offers X25519MLKEM768.
- No checksum or signature verification is documented for weights; record SHA-256 digests yourself.

## Actions

1. For regulated tables prefer local inference or an enterprise VPC deployment; if using the hosted API, request storage opt-out.
2. Run `tabpfn` on Python linked to OpenSSL 3.5+ (`python -c 'import ssl; print(ssl.OPENSSL_VERSION)'`).
3. Pre-fetch weights (`scripts/download_all_models.py` or manual `.ckpt` download), pin them by SHA-256, and load via `model_path=`.
4. Test the hosted API host: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
5. Store `TABPFN_TOKEN` in a secrets manager; encrypt the model cache.

## Verification gaps

- At-rest algorithm, temporary-storage duration, hosting cloud/region, certifications and API hostname not stated (2026-12-05).
- The README copy read was cached 2026-09-09 and names the `Prior-Labs/tabpfn_3` repo; confirm the 3.5 checkpoint location.

## Sources

- https://docs.priorlabs.ai/api-reference/security (fetched 2026-12-05)
- https://github.com/PriorLabs/tabpfn (fetched 2026-12-05; cached copy dated 2026-09-09)
- https://github.com/PriorLabs/tabpfn-client (cited in README; not fetched)
- https://priorlabs.ai/pricing (cited in SKILL.md; not re-fetched)
