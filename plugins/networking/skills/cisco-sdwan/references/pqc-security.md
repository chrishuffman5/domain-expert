# Cisco Catalyst SD-WAN Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. The only Cisco source fetched was the Quantum-Safe Communications roadmap page (last updated Nov 4, 2026), and its extracted text lost some column alignment. No Catalyst SD-WAN configuration guide or release note covering PQC was reached.

## Why Catalyst SD-WAN is different

Catalyst SD-WAN data-plane tunnels between WAN Edges **do not use IKE**. Each WAN Edge generates its own AES-256 data-plane key per TLOC. It advertises the key in OMP over its DTLS/TLS control connection to the SD-WAN Controller (vSmart), which reflects it to the peers. The quantum exposure of every edge-to-edge tunnel therefore sits in the **control-plane DTLS/TLS key exchange**. A recording of the control connections plus a future CRQC yields the data-plane keys, and those decrypt the recorded overlay traffic. IKE (and the IOS XE IKEv2 ML-KEM features in the `ipsec` skill) applies only to tunnels toward non-SD-WAN peers: SIG/SSE (Umbrella, third-party SSE), cloud gateways, and third-party IPsec.

## Quantum exposure inventory

| Surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| WAN Edge ↔ Controller/Validator/Manager control connections (DTLS UDP 12346+, or TLS) | ECDHE/DHE key exchange + device certificates | Harvest-now-decrypt-later (HNDL); carries the **data-plane IPsec keys** inside OMP | **Urgent** |
| Edge ↔ edge IPsec (ESP, AES-256-GCM) | None directly (symmetric keys from OMP) | Inherits the control-plane exposure; ESP itself is symmetric (Grover only) | Urgent via control plane |
| IKEv2 tunnels to SIG/SSE, cloud and third-party peers | (EC)DH | HNDL | **Urgent** |
| SD-WAN Manager GUI/REST API (HTTPS), NETCONF, SSH | TLS, SSH | HNDL on admin sessions, templates and secrets in config | Medium |
| Device identity (chassis/SUDI certificates, enterprise or Cisco-signed controller certs) | RSA/ECDSA signatures | Forgery once a CRQC exists; long-lived roots | Medium |
| UTD TLS decryption | TLS on both legs | HNDL on inspected flows | Medium |

## Vendor PQC status

- **Cisco roadmap (fetched):** the Quantum-Safe Communications roadmap lists **"SD-WAN IPsec"** under Enterprise Routing (IOS XE) in Timeline 1 ("by December 2026"). The column reading is approximate because the page extraction was imperfect. The page does not name ML-KEM/ML-DSA or the control plane, and it does not say which SD-WAN release delivers this. [UNVERIFIED release]
- **IOS XE autonomous mode:** IKEv2 hybrid ML-KEM (`pqc mlkem768` in the IKEv2 proposal) ships from IOS XE 26.1, with ML-DSA in 26.2 (see the `ipsec` skill, sourced from Cisco's IPsec blog). Whether these IKEv2 options are configurable in **controller (SD-WAN) mode**, for example for SIG or third-party tunnels via configuration groups or CLI add-on templates, is [UNVERIFIED].
- **Control-plane DTLS/TLS with hybrid ML-KEM:** no Cisco documentation found. [UNVERIFIED]
- **This skill's release range (20.12 to 20.18 / 17.12 to 17.18)** predates the 26.x train. Do not expect PQ features on these releases. [UNVERIFIED]

## Configuration

What you can do on current releases:

- **Shorten data-plane key lifetime.** The `rekey` timer under the `security ipsec` settings rotates the per-TLOC keys (keep the default 24 h or lower). Each new key still travels over the classical control plane, but shorter keys limit how much traffic one control-plane break exposes. [UNVERIFIED exact template field names in your release]
- **Enable IPsec pairwise keys** where supported, so each edge pair uses distinct keys and one recovered key does not open traffic to every peer. [UNVERIFIED release]
- **SIG/third-party IKEv2 tunnels:** use IKEv2 with AES-256-GCM, SHA-384 PRF and DH group 20/21. Once your release exposes RFC 9370 ML-KEM in controller mode, add it as a hybrid additional key exchange and keep group 20/21 (see the `ipsec` skill for the IOS XE `pqc mlkem768` syntax).
- **Layer PQ protection under the overlay** for the most sensitive sites, for example a PQ-capable IPsec or MACsec underlay on private circuits, until SD-WAN IPsec PQC is available.

## Verification

```
show sdwan control connections            ! protocol (dtls/tls) per controller peer
show sdwan ipsec outbound-connections     ! data-plane SAs, cipher
show sdwan ipsec local-sa                 ! local SPI/key rotation
show sdwan security-info                  ! rekey timer, replay window, auth types
show crypto ikev2 sa detailed | include Quantum   ! IKEv2 tunnels on PQ-capable images
```

From an OpenSSL 3.5+ client, test the Manager GUI/API key exchange:

```
openssl s_client -connect vmanage.example:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -i group
```

A handshake failure when only the hybrid group is offered means no hybrid support.

## Interim hardening

- Treat control-plane connections as the crown jewel. Keep controllers on dedicated, filtered addresses, use enterprise-signed controller certificates with short lifetimes, and keep the authorised-serial (WAN Edge) list tight.
- Keep the data-plane rekey timer at or below the default and enable pairwise keys.
- Use IKEv2 only for SIG/third-party tunnels, with AES-256-GCM, DH 20/21 and PFS.
- Restrict Manager GUI/API/SSH to management networks. Front API consumers with a PQ-capable proxy where practical.
- Track Cisco's roadmap page for the SD-WAN IPsec PQC release, and plan controller-before-edge upgrades as usual (see the version alignment pitfall in SKILL.md).

## Gaps and roadmap

- The release that delivers "SD-WAN IPsec" PQC, and whether it covers the DTLS/TLS control plane (where data-plane keys travel), is [UNVERIFIED].
- PQ device certificates for SD-WAN onboarding: no documentation found. [UNVERIFIED]

## Sources

- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; "Last updated Nov 4, 2026"; Timeline 1 by December 2026, Timeline 2 by June 2027)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (IOS XE 26.1 `pqc mlkem768`; fetched 2026-12-04 by a sibling agent for the `ipsec` skill)
- https://www.cisco.com/c/en/us/td/docs/routers/sdwan/configuration/security/ (Catalyst SD-WAN Security Configuration Guide index, data-plane key distribution via OMP; not fetched in this pass)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem ; https://www.rfc-editor.org/rfc/rfc9370 (IETF)
- Standards primer: see the `pki` and `overview` skills in the security plugin.
