# Netskope Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant and release. Netskope is SaaS (NewEdge); the SWG is an active TLS proxy with two independently negotiated legs.

## Storage encryption

- **Netskope's own at-rest encryption of tenant data, logs and captured files:** not stated in the docs pages read; request it from Netskope (trust/compliance package) before relying on it.
- **Encryption feature for your SaaS data (CASB):** Netskope can encrypt structured data (format-preserving) and unstructured files at rest in managed cloud services or in real time, with AES-256. Keys sit in a "FIPS 140-2 Level 3-certified KMS", with an option to keep them in an on-premises HSM. CSP bring-your-own-key integrations are also listed.
- **SSL decryption CA:** Netskope-generated or customer-provided intermediate; it is the most sensitive key in the tenant because it can impersonate every site for steered users.
- **Endpoints:** the Netskope Client stores its tunnel identity (client certificate) on the device; protect it with device management.

## Transport encryption

- **SWG client leg and origin leg:** TLS 1.2 and 1.3; TLS 1.2 stays classical. Each leg is negotiated separately, so the browser's own settings do not carry through decrypted traffic.
- **Netskope Client steering:** DTLS over UDP with TCP/443 fallback, mutual TLS to the NewEdge PoP (see `architecture.md`).
- **IPsec / GRE steering:** IPsec encrypts; **GRE has no encryption**. Never use GRE across untrusted networks.
- **SSL Bypass:** bypassed traffic keeps the client-to-origin end-to-end TLS.
- **API/REST, Cloud Exchange, log streaming:** HTTPS; versions not stated in the pages read.

## Post-quantum status

- NG-SWG supports hybrid `X25519MLKEM768` in TLS 1.3 (Beta from Release 137) on the client and origin legs, each behind a per-tenant flag that Netskope Support enables; falls back to classical.
- ML-DSA certificates are not supported; no PQC statement covers the Client tunnel, NPA or IKE.
- Full inventory, enablement and verification: `pqc-security.md`.

## Actions

1. Ask Netskope Support to enable both SWG PQC legs, then verify each leg separately.
2. Replace GRE steering with IPsec or the Netskope Client wherever the underlay is untrusted.
3. Use a short-lived, customer-provided intermediate decryption CA from your own PKI.
4. Keep NPA private apps on their own TLS 1.3 so private traffic does not depend on the tunnel.
5. Get Netskope's written at-rest encryption and key-custody statement for tenant data and logs.

## Verification gaps

- Netskope at-rest encryption of tenant data, event logs and incident file copies: not stated in docs read as of 2026-12-05.
- Minimum TLS version and cipher defaults for the SWG legs, REST API and Cloud Exchange: not stated in pages read.
- FIPS 140-3 validation of the NewEdge TLS stack: not claimed in pages read.

## Sources

- https://docs.netskope.com/en/encryption-and-tokenization-features (fetched 2026-12-05)
- https://docs.netskope.com/en/post-quantum-cryptography-support (fetched 2026-12-05)
- https://docs.netskope.com/en/ssl-decryption (located via search 2026-12-04, not fetched)
