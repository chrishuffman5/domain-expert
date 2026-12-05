# Cisco Meraki Post-Quantum Cryptography (PQC) Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-search and web-fetch budgets ran out during this pass. The only Cisco source fetched was the Quantum-Safe Communications roadmap page (last updated Nov 4, 2026). No Meraki documentation page on PQC, AutoVPN key exchange, or Dashboard TLS was reached. Re-check 2026-12-05: the Meraki Cloud Architecture and Device-to-Cloud (FIPS) pages were fetched; neither mentions PQC or a key-exchange group.

## Quantum exposure inventory

| Meraki surface | Public-key crypto | Quantum risk | Priority |
|---|---|---|---|
| AutoVPN (MX ↔ MX, vMX) | IPsec. The cloud orchestrates IKE parameters and secrets (per this skill's architecture notes); the exact key exchange is not user-visible [UNVERIFIED] | Harvest-now-decrypt-later (HNDL) on all inter-site traffic if tunnel keys come from classical (EC)DH or from secrets delivered over a classical channel | **Urgent** |
| Non-Meraki site-to-site VPN (MX ↔ ASA/FortiGate/PAN/cloud) | IKEv1/IKEv2 with the selected DH group, PSK auth | HNDL | **Urgent** |
| Client VPN (MX, L2TP/IPsec or AnyConnect/Secure Client on MX) | IKE / TLS | HNDL | High |
| Device ↔ Dashboard management tunnel | Classic: proprietary AES-256 tunnel (TCP 7734/UDP 7351). Nextunnel: mutual TLS 1.2 on TCP 443, AES-256, CiscoSSL, FIPS 140-2 algorithms. Key-exchange group not stated (Meraki docs, 2026-12-05) | HNDL on config, which includes VPN secrets, RADIUS secrets and PSKs | High |
| Dashboard web UI and API (api.meraki.com) | TLS | HNDL on admin sessions and API keys | Medium |
| MR wireless: WPA2/WPA3-Personal, 802.1X/EAP-TLS, RadSec (where offered) | See the `wireless` skill | SAE/EAP key exchange is classical | Medium |
| HTTPS inspection on MX | TLS on both legs; MX re-signs leaf certificates | HNDL; client hybrid key shares may hit the MX | Medium |

## Vendor PQC status

- **Cisco roadmap (fetched):** the Meraki Dashboard row reads "TLS implemented in Secure OS, NGINX, and Envoy Gateway" and mentions a hybrid configuration. The rest of the row and its timeline were cut off in the extraction. The page does not mention AutoVPN or MX IPsec. [UNVERIFIED timeline and scope]
- **AutoVPN PQC (ML-KEM, PPK):** no Meraki documentation found. [UNVERIFIED]
- **Non-Meraki VPN:** the Dashboard exposes IKE version, encryption, hash, DH group and lifetime. No ML-KEM or RFC 9370 additional key-exchange option is documented. [UNVERIFIED]
- **Meraki-managed TLS endpoints:** Cisco controls the Dashboard and API key exchange. The roadmap's NGINX/Envoy mention suggests a hybrid ML-KEM path on the Dashboard edge. [UNVERIFIED]

Meraki is cloud-managed with no CLI for crypto, so PQC arrives only through firmware and cloud changes Cisco ships. Your levers are architecture and interim hardening.

## Configuration

- **Non-Meraki peers:** use IKEv2, AES-256, SHA-256 or stronger and DH group 14 at minimum (prefer the strongest elliptic-curve group your MX firmware offers) with PFS. Use long, random, per-peer PSKs and rotate them. Check the Dashboard's IPsec policy picker for the groups your firmware offers. [UNVERIFIED group list]
- **Need PQ now for a site pair?** Terminate those flows on a PQ-capable device instead of AutoVPN. Options include an IOS XE 26.1+ router (`pqc mlkem768`), FortiOS 7.6.1+, PAN-OS 11.2+ or strongSwan 6.x (see the `ipsec` skill). Alternatively, carry the traffic inside an application-layer PQ channel (TLS 1.3 with `X25519MLKEM768` end to end).
- **Dashboard API clients:** use clients with hybrid-capable TLS stacks (OpenSSL 3.5+, Go 1.24+ with a go.mod `go` line of 1.24 or later, rustls with aws-lc-rs, recent browsers). If the Dashboard edge offers hybrid ML-KEM, those clients get it automatically.
- **HTTPS inspection:** confirm that clients sending hybrid key shares still connect through the MX. If they fail, exclude the affected destinations until firmware handles hybrid groups. [UNVERIFIED MX behaviour]

## Verification

```sh
# Dashboard / API key exchange (OpenSSL 3.5+ client)
openssl s_client -connect api.meraki.com:443 -tls1_3 -groups X25519MLKEM768 </dev/null 2>&1 | grep -iE 'group|Protocol'
# A failure with only the hybrid group offered = no hybrid support at that edge.
```

- For non-Meraki VPN, check Security & SD-WAN > Monitor > VPN status and the event log for the negotiated parameters. On the peer side (ASA/FortiGate/IOS XE), the SA details show the DH group and whether any additional key exchange ran.
- AutoVPN tunnel crypto is not exposed beyond status. Ask Cisco/Meraki support for a statement before you claim PQ protection.

## Interim hardening

- Keep MX firmware current. PQ protection can only arrive as firmware and cloud updates.
- Use IKEv2 with strong DH and AES-256 on every non-Meraki tunnel. Retire IKEv1 peers.
- Protect Dashboard accounts with SAML SSO and MFA, restrict API key scope and rotate API keys. Dashboard compromise exposes every PSK and secret.
- For long-lived sensitive data between sites, add an inner PQ layer (application TLS with hybrid ML-KEM) instead of relying on AutoVPN alone.
- Inventory sites by data sensitivity and identify flows that need PQ termination outside Meraki.

## Gaps and roadmap

- AutoVPN key exchange details and PQC plans: undocumented in sources reached. [UNVERIFIED]
- MX client VPN and HTTPS inspection hybrid-group behaviour: [UNVERIFIED].
- The Cisco roadmap's Meraki row was only partly readable. Re-check it for dates.

## Sources

- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf (fetched 2026-12-04; Meraki Dashboard row partly extracted)
- https://documentation.meraki.com/Platform_Management/Product_Information/Compatibility_and_Firmware/Firmware_Upgrades/Meraki_Device-to-Cloud_Connectivity_-_FIPS (fetched 2026-12-05)
- https://documentation.meraki.com/Platform_Management/Dashboard_Administration/Design_and_Configure/Architectures_and_Best_Practices/Cisco_Meraki_Best_Practice_Design/Meraki_Cloud_Architecture (fetched 2026-12-05)
- https://blogs.cisco.com/developer/post-quantum-key-exchange-on-cisco-routers-ipsec-series-part-9 (IOS XE `pqc mlkem768`; fetched 2026-12-04 by a sibling agent for the `ipsec` skill)
- https://datatracker.ietf.org/doc/html/draft-ietf-ipsecme-ikev2-mlkem ; https://www.rfc-editor.org/rfc/rfc9370 (IETF)
- Standards primer: see the `pki` and `overview` skills in the security plugin.
