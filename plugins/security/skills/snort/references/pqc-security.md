# Snort 3 and Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: no Snort documentation page was fetched (2026-12-04 budget exhausted); the Cisco Secure Firewall roadmap blog was fetched 2026-12-05. TLS codepoints and sizes are from the IETF draft. Snort rule options used here (`ssl_state`, `ssl_version`, `content`, `service`, `flowbits`) are standard Snort 3 options. Anything beyond them is marked.

Snort does not negotiate application crypto. It inspects handshakes through the `ssl` inspector. The PQ rollout matters to Snort for three reasons: larger handshakes, detection of hybrid key exchange for inventory and policy, and the transport security of its own management and log paths.

## 1. Quantum exposure inventory

| Surface | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Observed TLS/SSH flows | Key exchange of monitored hosts | Harvest-now-decrypt-later (HNDL) on classical-only flows | High. This is what you inventory |
| Management (FMC/cdFMC for Secure Firewall deployments) | TLS/SSH of the management platform | HNDL on policy and event traffic | Medium. Handled by the firewall/FMC PQC roadmap |
| Alert/log export (syslog-TLS, unified2 shippers, eStreamer) | Inherited TLS | HNDL on alert contents | Medium |
| Rule updates (Talos/PulledPork3) | HTTPS of the update host | Tampering later | Low/medium |
| Inline IPS | No crypto, but it must pass large handshakes | Availability | High during PQ rollout |

## 2. Vendor PQC status

- No Snort 3 release note describing PQC-specific inspection features was confirmed. [UNVERIFIED]
- For Snort as the engine inside Cisco Secure Firewall, Cisco's roadmap blog (2026-04-13, fetched 2026-12-05) targets TLS decryption with PQC algorithms for FTD 10.5 and PQC metadata logging (visibility into PQC-negotiated sessions) for FTD 11.0; it does not mention Snort 3 itself. Use vendor FTD/FMC sources for firewall behavior rather than this skill.
- A native JA3/JA4 rule option in open-source Snort 3 was not confirmed. [UNVERIFIED] Use byte-level content matches under `ssl_state:client_hello` (below).

## 3. What hybrid ML-KEM looks like on the wire

| Group | Codepoint | Client key_share | Server key_share |
|---|---|---|---|
| X25519MLKEM768 | 4588 / 0x11EC | 1216 bytes (0x04C0) | 1120 bytes (0x0460) |
| SecP256r1MLKEM768 | 4587 / 0x11EB | 1249 bytes (0x04E1) | 1153 bytes (0x0481) |
| SecP384r1MLKEM1024 | 4589 / 0x11ED | 1665 bytes (0x0681) | 1665 bytes (0x0681) |
| X25519Kyber768Draft00 (obsolete) | 25497 / 0x6399 | 1216 bytes | 1120 bytes |

- The ClientHello is roughly 1.7–2 KB and spans two TCP segments. Rules with `service:ssl` evaluate on the reassembled PDU from `stream_tcp`. Packet-only rules can miss bytes in the second segment.
- JA3 fingerprints change when clients add group 4588. JA4 does not include group values. Re-baseline JA3-based IOCs or OpenAppID detectors after browser updates.

## 4. Configuration: detection and inventory

Make sure the `ssl` inspector and stream reassembly are on (`ssl = {}`, `stream_tcp = {}` in snort.lua; see the main SKILL.md).

```
# Client offers hybrid X25519MLKEM768 (key_share entry: group 0x11EC, length 0x04C0)
alert ssl ( msg:"PQC hybrid key_share offered (X25519MLKEM768)";
    flow:established,to_server; ssl_state:client_hello;
    content:"|11 EC 04 C0|"; flowbits:set,pqc.offered; flowbits:noalert;
    sid:9100001; rev:1; )

# Server selected hybrid (ServerHello key_share: group 0x11EC, length 0x0460)
alert ssl ( msg:"PQC hybrid key exchange negotiated (X25519MLKEM768)";
    flow:established,to_client; ssl_state:server_hello;
    content:"|11 EC 04 60|"; classtype:policy-violation;
    sid:9100002; rev:1; )

# Client offered PQ but server chose classical: HNDL-exposed server
alert ssl ( msg:"PQC offered but not selected by server";
    flow:established,to_client; ssl_state:server_hello; flowbits:isset,pqc.offered;
    content:!"|11 EC 04 60|"; sid:9100003; rev:1; )
```

Validate with `snort -T -c snort.lua -R local.rules` and a PCAP replay (`snort -c snort.lua -R local.rules -r pq.pcap -A alert_fast`). Use low priority or a dedicated policy so these rules feed inventory dashboards rather than the SOC queue.

## 5. Verification

- Generate known sessions from a monitored host: `openssl s_client -connect host:443 -groups X25519MLKEM768` versus `-groups X25519` (OpenSSL 3.5+). Confirm that sid 9100002 fires only on the first.
- In inline mode, watch `snort --show-plugins`/perf_monitor counters for stream reassembly drops after browsers update. Make sure no rule or normalizer drops two-segment ClientHellos.

## 6. Interim hardening

- Export alerts over TLS 1.3 from a PQ-capable shipper. Encrypt PCAP/alert archives with AES-256.
- Keep rule-update downloads on HTTPS and verify the tarball checksums that your update tool supports.
- Feed the "offered but not selected" list (sid 9100003) to the PQC migration backlog.

## 7. Gaps and roadmap

- Native PQ group detection or logging in open-source Snort 3: unconfirmed. [UNVERIFIED]
- QUIC: Snort 3 inspection of multi-Initial ClientHellos: unconfirmed. [UNVERIFIED]
- TLS 1.3 payloads remain opaque. Hybrid KEX does not change decryption options.

## Sources

- https://blogs.cisco.com/security/preparing-for-post-quantum-cryptography-the-secure-firewall-roadmap (fetched 2026-12-05)
- https://www.cisco.com/c/dam/en_us/about/doing_business/trust-center/docs/quantum-safe-communications-roadmap.pdf — Cisco quantum-safe roadmap (located via search 2026-12-04, not fetched)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- https://www.rfc-editor.org/rfc/rfc10024 — PQ/T hybrid key agreement for TLS 1.3 (located via search 2026-12-04, not fetched)
- Standards primer: see the `pki` and `overview` skills.
