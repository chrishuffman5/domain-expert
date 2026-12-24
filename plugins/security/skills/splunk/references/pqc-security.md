# Splunk Enterprise: Post-Quantum Cryptography

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Scope: self-managed Splunk Enterprise and universal/heavy forwarders, where the customer owns splunkd TLS. Splunk Cloud Platform TLS is operated by Splunk; check its own documentation and your stack's release before assuming the 10.4 behavior applies there [UNVERIFIED]. For algorithm standards and certificate hierarchy strategy, see the `pki` skill.

## Quantum exposure inventory

| Channel | Crypto | HNDL risk (key exchange) | Signature/auth risk |
|---|---|---|---|
| Splunk-to-Splunk (S2S) forwarding, port 9997 (`outputs.conf` / `inputs.conf [splunktcp-ssl]`) | TLS, often mTLS | High: raw events (credentials, PII, security telemetry) cross WANs and are trivially capturable | Forwarder/indexer certs from a private CA |
| HTTP Event Collector (HEC), port 8088 | TLS server, token auth | High: same event payloads, often from cloud/edge sources over the internet | HEC tokens are bearer secrets, not PKI |
| Management port (splunkd REST, 8089), deployment server, cluster manager, search-head cluster, indexer replication | TLS, mTLS | High: replicated buckets, knowledge objects, `pass4SymmKey`-protected traffic | Cluster certs |
| Splunk Web (8000) | TLS server | Medium: analyst sessions and search results | Web server cert |
| KV Store (MongoDB, 8191) | TLS | Medium (usually host-local or cluster-internal) | KV Store cert |
| SAML SSO, LDAP | Signatures, TLS to IdP/LDAP | Low for HNDL | SAML assertion signing (forgery later) |
| SmartStore (S3/Azure/GCS remote store) | TLS to object store endpoint | High: whole buckets in transit | Decided by the cloud endpoint and Splunk's client stack |

Prioritize S2S, HEC and cluster replication: they carry the long-lived, sensitive raw data that harvest-now-decrypt-later targets.

## Vendor PQC status

- **Splunk Enterprise 10.4 and higher** supports ML-KEM key exchange on **TLS 1.3 connections only**. Supported groups: hybrid `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`; pure `MLKEM512`, `MLKEM768`, `MLKEM1024`. Classical groups remain supported. Splunk describes 10.4 as a "first milestone"; not all components support PQC. (Splunk PQC doc)
- **Component coverage in 10.4** (Splunk PQC doc):

| Component | Hybrid ML-KEM | Pure ML-KEM | PQC certificates |
|---|---|---|---|
| HEC | Yes | Yes | Yes |
| S2S forwarding | Yes | Yes | Yes |
| Splunk Web | Yes | Yes | Yes |
| Management port (splunkd) | Yes | Yes | Yes |
| Python (Splunk's bundled Python) | Yes | Yes | Yes |
| Session resumption | Yes | Yes | Yes |
| Windows (HEC, S2S, mgmt, Web tested) | Yes | Yes | Yes |
| Go sidecars | Partial: `X25519MLKEM768` only | No | Not listed |
| FIPS mode | No | No | No |
| KV Store (MongoDB) | No | No | No |
| CLI | No | No | No |

- **PQC certificates**: TLS 1.3 server-authentication certificates with PQC keys are supported. Splunk tested RSA leaf under PQC-signed CA, PQC leaf under RSA CA, and PQC leaf under PQC CA. The page does not name the signature algorithm; ML-DSA is the presumed algorithm but is not stated by Splunk [UNVERIFIED]. (Splunk PQC doc)
- **FIPS**: PQC is not available when Splunk runs in FIPS mode. Splunk states that OpenSSL 3.5.4 (which includes PQC) has entered FIPS 140-3 validation testing but is not yet validated. (Splunk PQC doc)
- **Bundled OpenSSL**: the 10.4 PQC page does not state the bundled OpenSSL version. Splunk moved its platform to OpenSSL 3.x before 10.x (Splunk "Importance of OpenSSL 3.0" blog); that 10.4 ships OpenSSL 3.5.x is implied by the feature set but not stated [UNVERIFIED].
- **Splunk 10.0 to 10.3**: no PQC support documented; the PQC page applies to 10.4+. Treat earlier releases as classical-only.
- **Defaults**: the page does not say whether PQC groups are offered by default. Configure `groups` explicitly rather than relying on defaults.

## Configuration

Server side, `$SPLUNK_HOME/etc/system/local/server.conf` (Splunk PQC doc):

```ini
[sslConfig]
enableSplunkdSSL = true
sslVersions = tls1.3
serverCert = $SPLUNK_HOME/etc/auth/mycerts/server-pqc.pem
sslRootCAPath = $SPLUNK_HOME/etc/auth/mycerts/ca.pem
sslPassword = <key password>

[tls1.3]
# Highest-priority group both peers support is negotiated.
# Keep X25519 as a classical fallback (Splunk calls it out for Chrome/Splunk Web).
groups = X25519MLKEM768, SecP256r1MLKEM768, X25519
```

Rules:

- `sslVersions = tls1.3` is required for PQC; TLS 1.2 connections never negotiate ML-KEM. Before forcing TLS 1.3 everywhere, confirm every forwarder and API client speaks TLS 1.3 (9.4 already enforces TLS 1.2+; see `references/versions/9.4.md`).
- Put the hybrid group first and keep one classical group last during migration; dropping all classical groups breaks any client not on 10.4+.
- Prefer hybrid (`X25519MLKEM768`) over pure `MLKEM*` groups: hybrid stays secure if ML-KEM is broken, and Go sidecars only speak `X25519MLKEM768`.
- Use `SecP256r1MLKEM768` / `SecP384r1MLKEM1024` only where a NIST-curve hybrid is required by policy (e.g. CNSA 2.0 alignment favours ML-KEM-1024).
- Changes to `[tls1.3] groups` can be reloaded per server channel (HEC, S2S, management port, Splunk Web); client-side group changes (forwarder `outputs.conf` side) need a restart. (Splunk PQC doc)
- Upgrade **both ends**: a 10.4 indexer with a pre-10.4 universal forwarder negotiates classical X25519/P-256. Upgrade indexers first, then forwarders, then verify.
- Do not enable FIPS mode on instances where PQC is required; you must pick one until Splunk ships a validated PQC-capable module. Document the decision (FedRAMP/CMMC environments usually must stay FIPS and accept classical TLS for now).
- Per-channel settings: S2S and HEC inherit `[sslConfig]`/`[tls1.3]` unless overridden in `inputs.conf`/`outputs.conf`. Whether `[tls1.3] groups` can be overridden per input stanza is not documented [UNVERIFIED]; keep the setting in `server.conf`.

Inheritance path: splunkd, HEC, S2S, Splunk Web and Splunk's Python all use Splunk's bundled OpenSSL; Go sidecars use Go `crypto/tls`; KV Store uses MongoDB's TLS stack (no PQC). Host OpenSSL (RHEL crypto-policies, Debian OpenSSL 3.5) does not change splunkd behavior.

PQC certificates: generate with your private CA (see the `pki` skill and the CA's own skill). Public CAs cannot issue PQC TLS certificates yet, so PQC leaves only make sense for internal channels (S2S, cluster, management) with a private CA whose roots every peer trusts. Migrate key exchange first; certificates later.

## Verification

```bash
# Prove the server accepts the hybrid group (OpenSSL 3.5+ client required)
openssl s_client -connect idx01.example.com:9997 -tls1_3 -groups X25519MLKEM768 </dev/null 2>/dev/null \
  | grep -Ei 'Negotiated TLS1.3 group|Server Temp Key|Protocol'
openssl s_client -connect splunk.example.com:8088 -tls1_3 -groups X25519MLKEM768 </dev/null   # HEC
openssl s_client -connect splunk.example.com:8089 -tls1_3 -groups X25519MLKEM768 </dev/null   # mgmt

# Prove classical fallback still works (or is refused, if you removed it on purpose)
openssl s_client -connect idx01.example.com:9997 -tls1_3 -groups X25519 </dev/null

# Check a certificate's algorithm
openssl x509 -in $SPLUNK_HOME/etc/auth/mycerts/server-pqc.pem -noout -text | grep -i 'Public Key Algorithm\|Signature Algorithm'

# Check effective config
$SPLUNK_HOME/bin/splunk btool server list sslConfig --debug
$SPLUNK_HOME/bin/splunk btool server list tls1.3 --debug
```

- S2S uses Splunk's own protocol inside TLS; `s_client` proves the handshake only. Confirm forwarders connect with `index=_internal sourcetype=splunkd component=TcpOutputProc` and look for SSL errors after changes.
- Packet capture: in Wireshark, the ServerHello `key_share` extension shows the selected group (X25519MLKEM768 is codepoint 0x11EC / 4588).
- Fleet-wide: if Zeek or a network sensor watches forwarder-to-indexer traffic, inventory the negotiated group with the SPL in the next section.

## Detection content: inventory PQC adoption from network logs

Zeek `ssl.log` records `version`, `cipher`, `curve` (the negotiated group), `server_name` and `established`; `x509.log` records `certificate.key_alg`, `certificate.sig_alg`, `certificate.key_type`, `certificate.key_length`. Sourcetypes depend on your add-on (e.g. `bro:ssl:json` from the Splunk Add-on for Zeek, `corelight_ssl` from Corelight); adjust.

```spl
index=zeek sourcetype IN ("bro:ssl:json","corelight_ssl") established=true
| eval pq_kex=if(match(curve,"(?i)mlkem|kyber|^(unknown-)?(4587|4588|4589|25497)$"),"pq-hybrid","classical")
| stats count dc(id.orig_h) as clients by version pq_kex curve
| sort - count
```

```spl
index=zeek sourcetype IN ("bro:ssl:json","corelight_ssl") established=true NOT version="TLSv13"
| stats count values(version) as versions by id.resp_h id.resp_p server_name
| sort - count
```

The string Zeek writes into `curve` for hybrid groups depends on the Zeek version (named value or an unknown codepoint) [UNVERIFIED]; the regex matches both. TLS 1.2 sessions can never be post-quantum, so the second search is the migration backlog. Suricata EVE `tls` events do not log the negotiated group by default; use Zeek, a TLS-terminating proxy, or the server's own logs for key-exchange visibility.

## Interim hardening (pre-10.4, FIPS mode, KV Store, CLI)

- Set `sslVersions = tls1.2, tls1.3` minimum now (the 10.4.0 default; earlier releases default to `tls1.2`) and move to `tls1.3` as the fleet allows; it is the prerequisite for PQC.
- Use AES-256-GCM cipher suites where the cipher list is configurable; Grover's algorithm halves effective symmetric strength.
- Keep S2S and HEC off untrusted networks where possible; if they must cross the internet, front HEC with a PQC-capable load balancer or proxy (AWS ALB/NLB `ELBSecurityPolicy-TLS13-*-PQ-2025-09`, Cloudflare, Azure Front Door Standard/Premium) and keep the proxy-to-Splunk leg on a private network.
- Short-lived internal certificates and automated renewal so swapping to PQC certificates is a renewal, not a project.
- Keep KV Store on localhost/cluster-internal networks until MongoDB-based PQC support lands.
- Inventory: list every `sslConfig`, `splunktcp-ssl`, `http` (HEC) and `tcpout` stanza with `btool` so the 10.4 upgrade has a channel-by-channel checklist.

## Gaps and roadmap

- FIPS mode + PQC: blocked on FIPS 140-3 validation of OpenSSL 3.5.4 (in testing per Splunk). No date given.
- KV Store, CLI: no PQC in 10.4; Splunk says to monitor release notes.
- Go sidecars: only `X25519MLKEM768`.
- Splunk Cloud Platform: no PQC statement found for the Splunk-operated endpoints [UNVERIFIED].
- SAML/token signing with ML-DSA: not mentioned by Splunk.

## Sources

- Splunk, "Post-quantum cryptography support in Splunk Enterprise 10.4": https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/post-quantum-cryptography-support-in-splunk-enterprise-10.4 (fetched 2026-12-04)
- Splunk, "Configure TLS protocol version support for secure connections between Splunk platform instances" (10.4): https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/configure-tls-protocol-version-support-for-secure-connections-between-splunk-platform-instances (located via search 2026-12-04, not fetched)
- Splunk, "About TLS encryption and cipher suites" (10.4): https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/install-splunk-enterprise-securely/about-tls-encryption-and-cipher-suites (fetched 2026-12-05)
- Splunk blog, "Importance of OpenSSL 3.0": https://www.splunk.com/en_us/blog/platform/openssl-3.html (located via search 2026-12-04, not fetched)
- AWS ELB PQ TLS policies and SDK details: https://docs.aws.amazon.com/sdkref/latest/guide/pqtls-details.html (verified by an earlier agent in this effort)
- IETF RFC 10024, "PQ/T Hybrids for TLS 1.3" (August 2026): https://www.rfc-editor.org/rfc/rfc10024.html (located via search 2026-12-04, not fetched)
- NIST FIPS 203 (ML-KEM): https://csrc.nist.gov/pubs/fips/203/final (standards background; see the `pki` skill)
