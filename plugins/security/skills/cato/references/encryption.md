# Cato Networks Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Cato is SaaS: event logs, the account configuration, the TLS Inspection CA, and uploaded certificates are held in Cato's cloud. No at-rest encryption statement or customer-managed key option was found in the pages read.
- Endpoints: the Cato Client device posture can require disk encryption (see ZTNA in SKILL.md); that is the customer device, not Cato storage.
- Events exported through the API or event integrations fall under the destination's encryption.

## Transport encryption

- **Socket / vSocket to PoP:** underlay tunnel is **DTLS 1.2** on UDP/443 with PSK suites: `PSK-AES128-GCM-SHA256` (default) or `PSK-AES256-GCM-SHA384`.
- **Cato Client (SDP) to PoP:** DTLS 1.2 with `ECDHE-RSA-AES128-GCM-SHA256` (default). Where Cato has enabled it, Windows Client v6.0+ negotiates TLS 1.3 with hybrid `X25519MLKEM768` to compatible PoPs.
- **IPsec sites:** IKEv1/IKEv2 to third-party devices. Prefer IKEv2 with AES-256-GCM; an RFC 8784 post-quantum PPK is available where enabled.
- **TLS Inspection:** one decrypt at the PoP and a separate re-encrypted connection to the origin, so two handshakes per flow (see `pqc-security.md`).
- **CMA (admin UI) and API (`api.catonetworks.com`):** HTTPS. TLS versions not stated in the pages read.

## Post-quantum status

- **Available, where enabled on the account:** TLS Inspection PQC/hybrid enforcement per rule (disabled by default; enabled on request); Cato Client on Windows v6.0+ with `X25519MLKEM768`; IPsec IKEv2 with an RFC 8784 PPK.
- **Announced 2026-12-03, rollout "in the coming weeks", no dates:**
  - DTLS 1.3 with `X25519MLKEM768` for Sockets/vSockets, and with hybrid key exchange for the Cato Client (Windows/macOS first) and PoP-to-PoP.
  - RFC 9370 ML-KEM for IKEv2.
  - PQ TLS by default for CMA browser and API access.
- Read `pqc-security.md` for the exposure inventory, verification and hardening.

## Actions

1. Ask Cato to enable PQC for TLS Inspection and the Client, then set Standard (PQC + hybrid) on both sides of Inspect rules.
2. Upgrade Windows Cato Clients to v6.0+ and track the Socket DTLS 1.3 release; confirm the negotiated tunnel type in the CMA once shown.
3. For IPsec sites, use IKEv2 with AES-256-GCM and configure an RFC 8784 PPK on both peers where offered.
4. Ask Cato support whether your Sockets can be held to `PSK-AES256-GCM-SHA384` instead of the AES-128 default.
5. Bypass the most sensitive categories from inspection until both legs are PQ.

## Verification gaps

- At-rest encryption and key management for Cato-held data: not stated in the pages read as of 2026-12-05.
- How Socket DTLS pre-shared keys are provisioned and rotated; CMA/API TLS versions; ML-KEM group names used by TLS Inspection: not stated as of 2026-12-05.

## Sources

- https://support.catonetworks.com/hc/en-us/articles/115005910469-Cipher-Suites-Used-by-the-Cato-Socket-and-SDP-Client (fetched 2026-12-05)
- https://www.catonetworks.com/blog/the-joint-statement-and-catos-path-to-post-quantum-readiness/ (2026-12-03; fetched 2026-12-05)
- https://support.catonetworks.com/hc/en-us/articles/34309562891037 (What is PQC for TLS Inspection; fetched 2026-12-05)
- https://support.catonetworks.com/hc/en-us/articles/360014381337-Best-Practices-for-IPsec-Connections (located via search 2026-12-05, not fetched)
