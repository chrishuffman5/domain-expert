# Zeek and Post-Quantum Cryptography

Last verified: 2026-12-04 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: the shared web-fetch budget was exhausted during this pass, so Zeek documentation pages were found through search but not fetched. TLS codepoints and sizes below come from the IETF draft. Every Zeek field and event name that was not confirmed in fetched docs is marked.

Zeek does not negotiate application crypto. It observes it. PQC matters to Zeek in three ways. It must keep parsing handshakes that are now larger. It is the best passive source for a **crypto inventory** (which flows already use hybrid ML-KEM and which do not). And its own cluster transport (Broker) uses TLS.

## 1. Quantum exposure inventory

| Surface | Crypto | Quantum risk | Urgency |
|---|---|---|---|
| Observed TLS/QUIC/SSH traffic | Key exchange of monitored hosts | Harvest-now-decrypt-later (HNDL) on any flow still using classical ECDHE | High. This is what you inventory |
| Observed certificates (x509.log) | RSA/ECDSA signatures | Forgery once a CRQC exists | Medium. Track long-lived internal roots |
| Zeek cluster (manager/logger/proxy/workers over Broker) | TLS when Broker SSL options are set | HNDL on log/event traffic between nodes | Medium. Usually inside a management network |
| Log shipping (Kafka, syslog-TLS, Filebeat) | Inherited from the shipper's TLS stack | HNDL on log contents | Medium |
| Captured PCAP / log archives at rest | Symmetric (disk/object encryption) | Grover only. AES-256 is sufficient | Low |

## 2. Vendor PQC status

- No Zeek release note or doc page stating PQC-specific features was confirmed in this pass. [UNVERIFIED]
- Zeek's SSL analyzer exposes TLS extension events, including `ssl_extension_key_share` and `ssl_extension_elliptic_curves`. Those are the hooks for group-level PQC detection. The event docs exist for Zeek 8.0/8.2 (located via search, not fetched). Check the exact signatures for your version.
- The policy script `protocols/ssl/ssl-log-ext.zeek` adds handshake detail to ssl.log, such as client curves and supported versions (located via search, not fetched). Its key-share fields (`client_key_share_groups`, `server_key_share_group`) are [UNVERIFIED]. Run `zeek -NN` or read the script to confirm them in your version.
- Whether `SSL::ec_curves` maps 4588 to the name `X25519MLKEM768` in your version is [UNVERIFIED]. An unmapped code typically shows as `unknown-4588`. Match on both.

## 3. What hybrid ML-KEM looks like on the wire

These values are from the IETF draft draft-ietf-tls-ecdhe-mlkem:

| Group | Codepoint | Client key_share | Server key_share |
|---|---|---|---|
| X25519MLKEM768 | 4588 / 0x11EC | 1216 bytes | 1120 bytes |
| SecP256r1MLKEM768 | 4587 / 0x11EB | 1249 bytes | 1153 bytes |
| SecP384r1MLKEM1024 | 4589 / 0x11ED | 1665 bytes | 1665 bytes |
| X25519Kyber768Draft00 (pre-standard, obsolete) | 25497 / 0x6399 | 1216 bytes | 1120 bytes |

- The ClientHello grows to roughly 1.7–2 KB and spans **two TCP segments**. Zeek reassembles the TCP stream before the SSL analyzer runs, so this is normally transparent. A capture with heavy loss shows up as handshakes missing from ssl.log, plus `capture_loss.log` and `weird.log` noise.
- In **QUIC** the ClientHello spans several Initial packets (CRYPTO frames). Verify that your Zeek version's QUIC analyzer logs SNI and handshake detail for multi-packet Initials before you rely on quic.log for inventory. [UNVERIFIED]
- In ssl.log, the `curve` field for TLS 1.3 reflects the group the server selected. A value of `X25519MLKEM768` or `unknown-4588` means the session negotiated hybrid PQ. `x25519` means classical, even when the client offered PQ.
- **JA3** includes the supported-groups list, so a client that adds 4588 gets a new JA3. **JA4** hashes cipher suites, extension types and signature algorithms but not group values, so adding a group usually leaves JA4 unchanged. Re-baseline JA3 allowlists after browser or OS updates.
- **SSH**: OpenSSH 10.0+ defaults to `mlkem768x25519-sha256`. Older OpenSSH 9.x used `sntrup761x25519-sha512@openssh.com`. ssh.log records the negotiated `kex_alg`. Treat either value as PQ-hybrid.

## 4. Configuration: inventory scripts

Load the extended SSL logging. Field names vary by version, so confirm them first.

```zeek
# local.zeek
@load protocols/ssl/ssl-log-ext
```

Minimal custom script that tags offers and selections, using the `ssl_extension_key_share` event:

```zeek
module PQC;

export {
    redef enum Log::ID += { LOG };
    const hybrid_groups: set[count] = { 4587, 4588, 4589, 25497 } &redef;
    type Info: record {
        ts: time &log; uid: string &log; id: conn_id &log;
        client_offered_pq: bool &log &default=F;
        server_selected_pq: bool &log &default=F;
    };
}

global state: table[string] of Info &create_expire=2min;

event zeek_init() { Log::create_stream(PQC::LOG, [$columns=Info, $path="pqc"]); }

event ssl_extension_key_share(c: connection, is_client: bool, curves: index_vec)
    {
    if ( c$uid !in state )
        state[c$uid] = Info($ts=network_time(), $uid=c$uid, $id=c$id);
    for ( i in curves )
        if ( curves[i] in hybrid_groups )
            {
            if ( is_client ) state[c$uid]$client_offered_pq = T;
            else             state[c$uid]$server_selected_pq = T;
            }
    }

event ssl_established(c: connection)
    {
    if ( c$uid in state ) { Log::write(PQC::LOG, state[c$uid]); delete state[c$uid]; }
    }
```

Check the event signature against `Zeek_SSL.events.bif` for your version before you deploy this script.

Inventory queries (zeek-cut / JSON logs):

```bash
# Share of TLS sessions by negotiated group
zeek-cut curve < ssl.log | sort | uniq -c | sort -rn
# Internal servers that still negotiate classical-only (HNDL exposure list)
zeek-cut id.resp_h id.resp_p server_name curve < ssl.log \
  | awk '$4 !~ /MLKEM|4588|4587|4589/' | sort -u
# SSH KEX inventory
zeek-cut id.resp_h kex_alg < ssh.log | sort | uniq -c
# Certificate key algorithms (find RSA-2048 long-lived internal roots; spot ML-DSA pilots)
zeek-cut certificate.key_alg certificate.sig_alg certificate.key_length < x509.log | sort | uniq -c
```

How ML-DSA or composite certificate OIDs render in `certificate.sig_alg` depends on the OpenSSL that Zeek links. OpenSSL 3.5+ knows the names, and older builds show a numeric OID. [UNVERIFIED]

## 5. Verification

- Generate a known PQ handshake from a sensor-visible host with `openssl s_client -connect host:443 -groups X25519MLKEM768` (OpenSSL 3.5+), then confirm that ssl.log shows the hybrid group for that uid.
- Generate a classical one with `-groups X25519` and confirm `x25519`.
- Replay a PCAP with `zeek -r pq.pcap local` to confirm parsing after any Zeek upgrade.

## 6. Interim hardening for Zeek itself

- Enable Broker TLS between cluster nodes, or isolate cluster traffic on a dedicated management VLAN/IPsec. Build Zeek against OpenSSL 3.5+ so Broker can negotiate hybrid groups if it does not pin curves. Whether Broker pins curves is [UNVERIFIED].
- Ship logs over TLS 1.3 from a PQ-capable shipper. Encrypt archives with AES-256.
- Feed the PQC inventory log to the SIEM and track the classical-only server count as a migration KPI.

## 7. Gaps and roadmap

- Native PQC labelling in ssl.log (group name mapping for 4587/4588/4589) is unconfirmed. [UNVERIFIED]
- QUIC multi-Initial ClientHello parsing completeness is unconfirmed. [UNVERIFIED]
- Passive decryption is unaffected: TLS 1.3 forward secrecy already prevents it. Hybrid KEX changes nothing for keylog-based decryption, but some tools have had bugs exporting keylog secrets for ML-KEM sessions (see the Wireshark issue below).

## Sources

- https://docs.zeek.org/en/v8.2.1/_sources/scripts/base/bif/plugins/Zeek_SSL.events.bif.zeek.rst.txt (located via search 2026-12-04, not fetched)
- https://docs.zeek.org/en/lts/scripts/policy/protocols/ssl/ssl-log-ext.zeek.html (located via search 2026-12-04, not fetched)
- https://docs.zeek.org/en/lts/logs/ssl.html (located via search 2026-12-04, not fetched)
- https://datatracker.ietf.org/doc/draft-ietf-tls-ecdhe-mlkem/05/ (located via search 2026-12-04, not fetched)
- https://www.rfc-editor.org/rfc/rfc10024 — PQ/T hybrid key agreement for TLS 1.3 (located via search 2026-12-04, not fetched)
- https://gitlab.com/wireshark/wireshark/-/issues/20240 — keylog export issue with ML-KEM (secondary, located via search 2026-12-04, not fetched)
- Standards primer (FIPS 203/204/205, NIST IR 8547, CNSA 2.0): see the `pki` and `overview` skills.
