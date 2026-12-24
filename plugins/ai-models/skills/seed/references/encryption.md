# Seed Encryption and Post-Quantum Status

> Baseline from ByteDance / Volcano Engine documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: Volcano Engine (China) and BytePlus ModelArk (international) are separate services, verify the one you use.

## Storage encryption

- Volcano Engine Ark (Doubao Seed2.1 Pro): the "session no-trace" write-up promises data "visible only to you, used only by you, owned only by you"; session data is decrypted only inside a secure sandbox. It does not state whether or how long inference prompts and outputs are retained.
- Training data and fine-tuned models: plaintext only in sandbox memory, encrypted when written to disk; fine-tuned models stored encrypted in TOS object storage or Cloud FS. Algorithm, key hierarchy and customer-managed keys are not named; KMS appears in the audit-log scope.
- Ark provides verifiable audit logs (sandbox connections/logins, container-escape events, KMS access) you can cross-check against your account access logs.
- BytePlus ModelArk (Seed2.1 Turbo): at-rest and retention terms not checked this round [UNVERIFIED].
- Seed-OSS-36B-Instruct (Apache-2.0, `huggingface.co/ByteDance-Seed`): no encryption of its own; encrypt the weight store yourself.

## Transport encryption

- Volcano Engine Ark: HTTPS on the transport link, mTLS for content transmission, private links between VPCs, plus application-layer session encryption to a per-instance identity certificate held only by the sandbox. TLS versions, cipher suites and national (SM) algorithms are not stated.
- BytePlus ModelArk: not documented on pages read [UNVERIFIED].
- Self-hosted Seed-OSS: your TLS terminator decides protocol and groups.

## Post-quantum status

- No PQC statement for Volcano Engine Ark or BytePlus ModelArk endpoints (BytePlus [UNVERIFIED]); test each market endpoint.
- Ark's memory encryption and encrypted-state computing are described as future directions, not current features.
- Seed-OSS shards have no published signatures [UNVERIFIED]; SHA-256 digests resist quantum attack.

## Actions

1. Test each endpoint separately: `openssl s_client -connect <api-host>:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group` (OpenSSL 3.5+ client).
2. Confirm retention and key-management terms in the Ark platform terms (or BytePlus equivalent) before sending regulated data; enable private links where offered.
3. Self-host Seed-OSS-36B behind an OpenSSL 3.5+ or Go 1.24+ TLS terminator; keep the inference port private.
4. Pin Seed-OSS shards by Hugging Face revision and SHA-256 digest; encrypt weight stores.

## Verification gaps

- Ark retention periods, at-rest algorithm, CMK support and TLS versions not stated (2026-12-05); the 2023 Ark security whitepaper the page mentions was not read.
- BytePlus ModelArk security documentation not fetched.

## Sources

- https://www.volcengine.com/docs/6360/1381349 (redirects to docs.volcengine.com/docs/technical-analysis/conversation-trace-less-volcano; fetched 2026-12-05)
- https://www.volcengine.com/docs/82379/1803071 (Ark confidential deployment best practice; located via search 2026-12-05, not fetched)
- https://www.volcengine.com/docs/82379/1104498 (Ark platform terms; located via search 2026-12-05, not fetched)
- https://huggingface.co/ByteDance-Seed/Seed-OSS-36B-Instruct (cited in SKILL.md; not re-fetched)
