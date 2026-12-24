# IBM Granite Encryption and Post-Quantum Status

> Baseline from IBM documentation fetched 2026-12-05. Documentation baseline, not a runtime audit. Granite is open-weight: you own storage and transport unless an IBM-managed route (watsonx.ai) serves it.

## Storage encryption

- Weights: Apache 2.0 checkpoints on `huggingface.co/ibm-granite`; they carry no encryption. Encrypt the weight store (volume or KMS-backed object storage) and serving caches.
- Prompts, outputs and logs live wherever your vLLM/Ollama stack writes them; apply at-rest controls there.
- Integrity: IBM states Granite language models "feature cryptographic signatures to verify IBM model provenance" (labelled experimental, may change):
  - Granite 4.2 and earlier (includes 4.0 H Small): fetch the Git LFS files, install `model-signing` (IBM's command pins v1.1.1), run `python -m model_signing verify sigstore`, expecting identity `Granite.Preview@ibm.com` via IBM's Sigstore OAuth2 provider.
  - Granite 5.0 and later: `python -m model_signing verify certificate` with the DigiCert root (DigiCertTrustedRootG4); IBM lists the expected SHA-256 certificate fingerprints.
- Governance: the Granite AI Management System is ISO 42001 certified.
- watsonx.ai at-rest encryption and BYOK: not on the pages read; check IBM Cloud docs for the account in use [UNVERIFIED].

## Transport encryption

- Self-hosted vLLM/Ollama: your TLS terminator decides protocol and groups; keep the inference port private.
- Hugging Face downloads use Hugging Face's HTTPS endpoint; IBM documents no PQ status for it.
- IBM-managed endpoints: TLS versions and groups not stated on the pages read.

## Post-quantum status

- Checkpoints have no PQC properties; self-hosted Granite is PQ only if your terminator is (OpenSSL 3.5+ defaults include X25519MLKEM768; Go 1.24+ with go.mod `go 1.24`+).
- No IBM PQ statement found for watsonx.ai endpoints [UNVERIFIED].
- IBM's signatures (Sigstore, DigiCert certificate chain) use no PQ algorithm IBM names; treat them as classical [UNVERIFIED]. SHA-256 digests resist quantum attack.

## Actions

1. Verify every checkpoint with IBM's `model_signing` command for its version before first load; also pin revision and SHA-256 digest.
2. Put vLLM serving Granite behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator, or a cloud load balancer with a PQ policy (see cloud-platforms skills).
3. Encrypt weight stores, caches and inference logs with KMS-backed keys.
4. Test managed endpoints: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).

## Verification gaps

- watsonx.ai encryption, BYOK and TLS documentation not fetched this round.
- Signature algorithms behind IBM's Sigstore identity and certificate not stated on the trust page.

## Sources

- https://www.ibm.com/granite/trust (fetched 2026-12-05)
- https://huggingface.co/ibm-granite/granite-4.0-h-small (cited in SKILL.md; not re-fetched)
- https://www.ibm.com/granite/docs/run/granite-with-vllm-containerized (cited in SKILL.md; not re-fetched)
