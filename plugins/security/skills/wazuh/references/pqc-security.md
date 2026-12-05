# Wazuh: Post-Quantum Cryptography Security

Last verified: 2026-12-05 against vendor documentation. Claims marked [UNVERIFIED] were not confirmed in a vendor source.

Research note: on 2026-12-05 the 4.11 authd reference was fetched and the authd claims below were checked against it (it documents the cipher option as `ciphers`, not `ssl_cipher`, and a TLS 1.2-only default). Other Wazuh-specific option names come from the existing skill references and from Wazuh documentation pages located via search but not fetched. Check every option against the reference manual for your installed version, especially before upgrading to 5.0, whose reference docs exist as beta/rc and may rename these options.

## Quantum exposure inventory

| Leg | Crypto | Who controls it | Quantum risk |
|---|---|---|---|
| Agent enrollment (`wazuh-authd`, TCP 1515) | TLS (bundled OpenSSL). Optionally verifies the manager certificate and the agent certificate | You | **Harvest-now-decrypt-later (HNDL), urgent.** The agent's pre-shared key is delivered inside this session |
| Agent-manager events (`wazuh-remoted`, TCP 1514) | Symmetric encryption with the per-agent key from `client.keys` (`crypto_method` aes or blowfish) | You | Shor's algorithm does not break this directly. Exposure is inherited: anyone who recovers the key from a recorded enrollment can decrypt all of this traffic |
| Manager cluster (worker to master, TCP 1516) | Symmetric key from the `<cluster><key>` setting [UNVERIFIED cipher details] | You | Same pattern as 1514: the shared key is safe from Shor if it is distributed out of band |
| Wazuh server API (TCP 55000) | HTTPS (embedded Python ssl module), JWT tokens | You | HNDL on API sessions and credentials. JWT signature forgery is a later, lower risk |
| Filebeat to indexer (TCP 9200) | TLS via Go crypto/tls in filebeat-oss 7.10.2 | You | HNDL on all alert data. The Go runtime of that build predates ML-KEM, so it is classical only |
| Indexer HTTP/transport (9200/9300) | TLS via OpenSearch security plugin on the bundled JDK (JSSE) | You | HNDL on cluster replication and queries |
| Dashboard (443) | HTTPS via Node.js/OpenSSL of the bundled OpenSearch Dashboards | You | HNDL on analyst sessions |
| Package/update signing | Wazuh repository GPG keys (RSA) [UNVERIFIED algorithm] | Wazuh | Signature forgery later. Long-lived repo keys matter |
| Agent certificates / manager CA (if `ssl_agent_ca` is used) | X.509 RSA/ECDSA | You | Authentication forgery later. Keep the CA short-lived |

Priority order: enrollment (1515) first, then the indexer, Filebeat, API and dashboard (bulk data and credentials), then signatures.

## Vendor PQC status

- No PQC support, configuration option or roadmap was found in Wazuh documentation as of 2026-12-04 [UNVERIFIED: research was limited by the fetch budget].
- authd (4.11 reference, fetched 2026-12-05): "By default only TLS v1.2 is allowed"; the only TLS knobs are `ciphers` (TLS 1.2-style list) and `ssl_auto_negotiate` (default `no`). No key-exchange group setting is documented. So enrollment on 1515 cannot negotiate hybrid ML-KEM by default, whatever the bundled OpenSSL version; whether `ssl_auto_negotiate yes` enables TLS 1.3 is not stated [UNVERIFIED]. The API's group/version settings were not checked [UNVERIFIED].
- Which OpenSSL version 4.x bundles is not documented in the sources reviewed [UNVERIFIED]. Only OpenSSL 3.5+ offers X25519MLKEM768 by default.
- Indexer: OpenSearch has no ML-KEM setting [UNVERIFIED]. Hybrid TLS in Java is pending JEP 527 (still a Candidate with no target release as of 2026-12), so the indexer stays classical until a JDK ships it and Wazuh ships an indexer on that JDK.
- Filebeat: Wazuh pins filebeat-oss 7.10.2 (see `architecture.md`). That release was built years before Go 1.24, so it cannot negotiate ML-KEM.

## Configuration

What you can set today (names as in Wazuh 4.x docs; check them against your version):

Enrollment server (`/var/ossec/etc/ossec.conf` on the manager):

```xml
<auth>
  <port>1515</port>
  <use_password>yes</use_password>          <!-- shared enrollment password -->
  <ssl_agent_ca>/var/ossec/etc/rootCA.pem</ssl_agent_ca>   <!-- require agent certs -->
  <ssl_verify_host>yes</ssl_verify_host>
  <ssl_manager_cert>/var/ossec/etc/sslmanager.cert</ssl_manager_cert>
  <ssl_manager_key>/var/ossec/etc/sslmanager.key</ssl_manager_key>
  <ssl_auto_negotiate>no</ssl_auto_negotiate>
  <ciphers>HIGH:!ADH:!EXP:!MD5:!RC4:!3DES:!CAMELLIA:@STRENGTH</ciphers>
</auth>
```

Agent side (`<client><enrollment>` block): set `<server_ca_path>` so the agent verifies the manager certificate (manager identity verification). Without it, an active attacker can intercept enrollment today, whether or not quantum computers exist.

Agent messaging: keep `<crypto_method>aes</crypto_method>` in the agent's `<client>` block. Never use `blowfish`.

Indexer (`opensearch.yml`), where the bundled JDK supports it:

```yaml
plugins.security.ssl.http.enabled_protocols: ["TLSv1.3"]
plugins.security.ssl.transport.enabled_protocols: ["TLSv1.3"]
```

Getting PQC today (inherited path):

- **Reverse proxy:** terminate the dashboard (443) and API (55000) on nginx or HAProxy linked against OpenSSL 3.5+ (`ssl_ecdh_curve X25519MLKEM768:X25519;` in nginx), then proxy to Wazuh on loopback or a private segment. This protects the analyst and automation legs.
- **Enrollment tunnel:** run enrollment over a PQC-capable channel, such as an OpenSSH 10.0 bastion (`mlkem768x25519-sha256` is the default KEX) or IPsec/WireGuard with PQ pre-shared keys. Alternatively, import agent keys out of band with `manage_agents` instead of using 1515 over untrusted networks.
- **Filebeat to indexer:** keep it on a private segment or loopback, or tunnel it, until Filebeat is replaced by a Go 1.24+ shipper.

## Verification

From a host with OpenSSL 3.5+:

```bash
# Does the endpoint offer hybrid ML-KEM? Look for "Negotiated TLS1.3 group: X25519MLKEM768"
openssl s_client -connect wazuh-manager:1515 -tls1_3 -groups X25519MLKEM768 -brief </dev/null   # expect failure on 4.11 defaults: authd allows TLS 1.2 only
openssl s_client -connect wazuh-manager:55000 -tls1_3 -groups X25519MLKEM768 -brief </dev/null
openssl s_client -connect wazuh-indexer:9200 -tls1_3 -groups X25519MLKEM768 -brief </dev/null
openssl s_client -connect wazuh-dashboard:443 -tls1_3 -groups X25519MLKEM768 -brief </dev/null
# A handshake failure with -groups X25519MLKEM768 means classical only. Retry without -groups to see the fallback group.

# Bundled OpenSSL version on the manager (path varies by version) [UNVERIFIED path]
strings /var/ossec/lib/libcrypto.so* 2>/dev/null | grep -m1 '^OpenSSL [0-9]'

# Certificate algorithms in use
openssl x509 -in /etc/wazuh-indexer/certs/indexer-01.pem -noout -text | grep -E 'Public Key Algorithm|Signature Algorithm|Not After'
```

For a packet capture, `tshark -r cap.pcap -Y tls.handshake.type==2 -T fields -e tls.handshake.extensions_key_share_group` shows the group the server selected (0x11ec = X25519MLKEM768).

## Interim hardening

- TLS 1.3 only on the indexer, API and dashboard where every client supports it. authd allows only TLS 1.2 by default (4.11); keep `ssl_auto_negotiate` off unless you have tested that it negotiates TLS 1.3 and not older versions.
- Enroll with manager verification (`server_ca_path`) plus a password or agent certificates. Never leave port 1515 open to the internet.
- Re-key agents periodically (re-enroll or replace `client.keys` entries) to limit how much traffic one recovered key decrypts.
- Distribute the cluster `<key>` out of band and rotate it.
- Replace the installer-generated demo certificates (`wazuh-certs-tool.sh`) with a private CA that has short leaf lifetimes and automated reissue, so a later ML-DSA CA swap is routine. See the `pki` skill.
- Use Wazuh itself for readiness. Use syscollector package inventory and the vulnerability detector to list agents with OpenSSL earlier than 3.5 or OpenSSH earlier than 10.0, and SCA policies to flag `KexAlgorithms`/`Ciphers` settings that exclude `mlkem768x25519-sha256`.

## Gaps and roadmap

- No published Wazuh PQC roadmap [UNVERIFIED].
- authd: TLS 1.2-only default and no key-exchange group setting (4.11 reference). API group setting and bundled OpenSSL version undocumented [UNVERIFIED].
- Indexer is blocked on JDK hybrid TLS (JEP 527, a Candidate with no target release as of 2026-12) and on OpenSearch adopting it.
- Filebeat 7.10.2 is classical only. Wazuh 5.0 architecture changes may replace this leg, so re-check on upgrade [UNVERIFIED].
- Repository/package signing is classical.

## Sources

- Wazuh authd configuration reference (4.11): https://documentation.wazuh.com/4.11/user-manual/reference/ossec-conf/auth.html (fetched 2026-12-05)
- Wazuh 5.0-rc authd and manager identity verification: https://documentation.wazuh.com/5.0-rc/user-manual/reference/wazuh-manager-conf/auth.html , https://documentation.wazuh.com/5.0-rc/user-manual/agent/agent-enrollment/security-options/manager-identity-verification.html (located via search 2026-12-04, not fetched)
- Windows SChannel TLS supported groups (for Windows agents' OS stack): https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-04 by wave 1)
- NIST FIPS 203 ML-KEM: https://csrc.nist.gov/pubs/fips/203/final (standards reference; not fetched in this batch)
- NIST IR 8547 transition timeline: https://csrc.nist.gov/pubs/ir/8547/ipd (standards reference; not fetched in this batch)
- IETF RFC 10024, PQ/T hybrid key agreement for TLS 1.3: https://www.rfc-editor.org/rfc/rfc10024 (located via search 2026-12-04, not fetched)
- Go 1.24+ X25519MLKEM768 default, OpenSSH 10.0 default `mlkem768x25519-sha256`, JEP 527 status (Candidate, no target release): verified by wave 1 agents (see the `pki` and `overview` skills)
