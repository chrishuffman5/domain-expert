# Suricata and Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation (EVE schema re-checked; other markers re-checked without a vendor source). Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass. No OISF Suricata documentation page was fetched. TLS codepoints and sizes are from the IETF draft. Every Suricata keyword or EVE field not already used elsewhere in this skill is marked.

Suricata does not negotiate application crypto. It inspects it. PQC affects Suricata in three ways: handshake parsing (larger ClientHello, multi-packet QUIC Initials), fingerprint baselines (JA3/JA4), and its usefulness as a passive **crypto inventory** source through EVE `tls`, `quic` and `ssh` events.

## 1. Quantum exposure inventory

| Surface | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Observed TLS/QUIC/SSH flows | Key exchange of monitored hosts | Harvest-now-decrypt-later (HNDL) on classical-only flows | High. This is what you inventory |
| Observed certificates | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium |
| EVE shipping (Filebeat/Fluent Bit/Kafka/syslog) | Inherited TLS of the shipper | HNDL on alert and metadata contents | Medium |
| suricata-update rule downloads | HTTPS from the source host's TLS stack, plus optional signature checks | Tampering later | Low/medium |
| Inline IPS | No crypto, but it must pass large handshakes | Availability | High during PQ rollout |

## 2. Vendor PQC status

- No OISF release note or doc page describing PQC-specific features was confirmed in this pass. [UNVERIFIED]
- Suricata exposes TLS JA3/JA4 sticky buffers (`ja3.hash`, `ja3.string`, `ja4.hash`; see the main SKILL.md). Those are the practical hooks for group-level detection today.
- A dedicated rule keyword for TLS supported groups or the selected key-share group was not confirmed. [UNVERIFIED] Check `suricata --list-keywords | grep -i tls` on your build.
- EVE `tls` events do not log supported groups or the selected key share: the 8.0.4 EVE schema lists `tls.client_handshake` (`ciphers`, `exts`, `sig_algs`, `version`), `tls.server_handshake` (`cipher`, `exts`, `version`), `ja3`/`ja3s` (`hash`, `string`) and `ja4`, with no groups or key_share field (EVE index, fetched 2026-12-05). Use `ja3.string` (which carries the groups list) or the key_share byte rules for group-level visibility.

## 3. What hybrid ML-KEM looks like on the wire

| Group | Codepoint | Client key_share | Server key_share |
|---|---|---|---|
| X25519MLKEM768 | 4588 / 0x11EC | 1216 bytes | 1120 bytes |
| SecP256r1MLKEM768 | 4587 / 0x11EB | 1249 bytes | 1153 bytes |
| SecP384r1MLKEM1024 | 4589 / 0x11ED | 1665 bytes | 1665 bytes |
| X25519Kyber768Draft00 (obsolete) | 25497 / 0x6399 | 1216 bytes | 1120 bytes |

- The ClientHello is roughly 1.7–2 KB and spans **two TCP segments**. Suricata's TLS parser works on reassembled stream data, so app-layer keywords still match. Raw per-packet `content` rules without `flow`/app-layer context can miss bytes that land in the second segment.
- **QUIC** ClientHellos span several Initial packets. Older QUIC parsers that only decoded the first Initial lose SNI/JA4 for PQ clients. Confirm on your version with a Chrome capture. [UNVERIFIED]
- **JA3** includes the elliptic-curves (supported_groups) list, so adding 4588 changes the JA3 hash of every updated browser and runtime. **JA4** does not hash group values, so it is mostly stable across the PQ rollout. Prefer JA4 for allow/deny lists and re-baseline JA3 lists after client updates.
- In SSH, the EVE `ssh` record and `ssh.software` show client/server software. Negotiated KEX (`mlkem768x25519-sha256`, `sntrup761x25519-sha512@openssh.com`) is not confirmed in EVE. [UNVERIFIED] Use Zeek ssh.log if you need KEX inventory.

## 4. Configuration: detection and inventory

The JA3 string format is `version,ciphers,extensions,groups,point_formats`, with groups dash-separated. This rule flags clients that offer X25519MLKEM768:

```
alert tls any any -> any any (msg:"PQC client offers X25519MLKEM768"; \
    flow:established,to_server; ja3.string; \
    pcre:"/^[^,]*,[^,]*,[^,]*,([0-9]+-)*4588(-[0-9]+)*,/"; \
    flowbits:set,pqc.offered; flowbits:noalert; sid:9100001; rev:1;)
```

Raw match on the key_share entry for X25519MLKEM768 in a ClientHello (group 0x11EC, length 0x04C0):

```
alert tls any any -> any any (msg:"PQC hybrid key_share in ClientHello"; \
    flow:established,to_server; content:"|16 03|"; depth:2; \
    content:"|11 EC 04 C0|"; distance:0; \
    classtype:policy-violation; sid:9100002; rev:1;)
```

Server selection of X25519MLKEM768 (ServerHello key_share length 0x0460):

```
alert tls any any -> any any (msg:"PQC hybrid selected by server"; \
    flow:established,to_client; content:"|16 03|"; depth:2; \
    content:"|11 EC 04 60|"; distance:0; sid:9100003; rev:1;)
```

Run these as `noalert` + flowbits or as low-priority `policy` alerts to build inventory without SOC noise. Test them against a PCAP before you deploy (`suricata -r pq.pcap -S local.rules`).

Inventory from EVE:

```bash
# JA4 + SNI inventory per server, to correlate with rule 9100003 alerts
jq -r 'select(.event_type=="tls") | [.dest_ip,.tls.sni,.tls.version,.tls.ja4] | @tsv' eve.json | sort | uniq -c
# Servers that never selected PQ (no 9100003 alert seen)
jq -r 'select(.event_type=="alert" and .alert.signature_id==9100003) | .src_ip' eve.json | sort -u > pq_servers.txt
```

## 5. Verification

- From a monitored host, generate PQ and classical sessions: `openssl s_client -connect host:443 -groups X25519MLKEM768` and `-groups X25519` (OpenSSL 3.5+). Confirm that only the first triggers 9100003.
- Check stream health: `stats.log` counters `tcp.reassembly_gap` and `app_layer.flow.tls` must not drop after browsers update.
- In IPS mode, confirm that no drops or `stream-events` alerts hit two-segment ClientHellos. Some middleboxes that assumed a single-packet ClientHello broke when PQ defaults landed.

## 6. Interim hardening

- Keep `stream.reassembly.depth` and the TLS parser limits high enough for 2 KB+ ClientHellos and 5–10 KB certificate chains, which ML-DSA chains will need.
- Ship EVE over TLS 1.3 from a PQ-capable shipper (Go 1.24+ or OpenSSL 3.5+ based). Encrypt archives with AES-256.
- Track the classical-only internal server list as a migration KPI.

## 7. Gaps and roadmap

- EVE field for the negotiated key-exchange group: none in the 8.0.4 schema (checked 2026-12-05). Native rule keyword for it: unconfirmed. [UNVERIFIED]
- Multi-Initial QUIC ClientHello reassembly per version: unconfirmed. [UNVERIFIED]
- TLS 1.3 traffic stays opaque past the handshake. Hybrid KEX does not change decryption options.

## Sources

- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- https://www.rfc-editor.org/rfc/rfc10024 — PQ/T hybrid key agreement for TLS 1.3 (located via search 2026-12-04, not fetched)
- OISF, Suricata 8.0.4 EVE index: https://docs.suricata.io/en/suricata-8.0.4/_generated/eve-index.html (fetched 2026-12-05)
- OISF, SSL/TLS keywords: https://docs.suricata.io/en/latest/rules/tls-keywords.html (located via search 2026-12-05, not fetched)
- OISF, JA3/JA4 keywords: https://docs.suricata.io/en/latest/rules/ja-keywords.html (located via search 2026-12-05, not fetched)
- Standards primer: see the `pki` and `overview` skills.
