# Wazuh Encryption and Post-Quantum Status

> Baseline from vendor documentation, December 2026. Describes 4.14 unless marked 5.0. Documentation baseline, not a runtime audit: verify against the running version.

**5.0 differences:** agents use HTTPS on 1517 with TLS 1.3 minimum and configurable groups including hybrid ML-KEM; `wazuh-manager-authd` (1515) requires TLS 1.3; Filebeat is removed. See `versions/5.0.md`.

## Storage encryption

- **No application-level at-rest encryption documented** for the manager, indexer or dashboard in the pages read: alerts (`/var/ossec/logs/alerts`), archives, the indexer's indices and snapshots are protected by disk/volume encryption you supply [UNVERIFIED: not stated in pages read 2026-12-05].
- **Agent keys:** each agent's pre-shared key lives in `client.keys` on agent and manager in a file protected by OS permissions, not encrypted [UNVERIFIED]. Treat it as a secret; whoever reads it can decrypt that agent's 1514 traffic.
- **Certificates and keys:** authd uses `etc/sslmanager.cert` / `etc/sslmanager.key` by default; indexer, Filebeat and dashboard keys sit as PEM files from `wazuh-certs-tool.sh`. Restrict file permissions and keep CA keys off the hosts.
- **Indexer snapshots** to object storage: use the bucket's server-side encryption (KMS) [UNVERIFIED for Wazuh-specific guidance].

## Transport encryption

- **Enrollment (`wazuh-authd`, 1515):** TLS. 4.14 defaults: "By default only TLS v1.2 is allowed"; `ssl_auto_negotiate` = `no`; `ciphers` = `HIGH:!ADH:!EXP:!MD5:!RC4:!3DES:!CAMELLIA:!kRSA:@STRENGTH`; `ssl_verify_host` = `no`; `use_password` = `no`; `ssl_agent_ca` unset (agent certificates not required). No key-exchange group setting is documented. Insecure defaults: no password, no agent certificate check, no host verification.
- **Agent events (`wazuh-remoted`, 1514):** symmetric encryption with the per-agent key (`crypto_method` aes or blowfish); use aes.
- **Manager API (55000):** HTTPS from the embedded Python stack; JWT auth. **Cluster (1516):** shared `<cluster><key>`.
- **Filebeat to indexer (9200), indexer transport (9300), dashboard (443):** TLS from the installer's certificates; Filebeat OSS 7.10.2 (Go), OpenSearch security plugin (JDK/JSSE), OpenSearch Dashboards (Node.js/OpenSSL).
- **Windows agents** use Wazuh's bundled OpenSSL for 1515, not SChannel [UNVERIFIED].

## Post-quantum status

- 5.0 offers hybrid ML-KEM groups on the 1517 listener. On 4.14, because authd allows only TLS 1.2 by default, enrollment cannot negotiate hybrid ML-KEM groups (TLS 1.3 only) unless the version policy changes; whether `ssl_auto_negotiate yes` yields TLS 1.3 is not stated [UNVERIFIED].
- Indexer gets hybrid TLS only on JDK 27+ or 25.0.5+ (JEP 527); check its bundled JDK; Filebeat 7.10.2 predates Go ML-KEM. Details: `pqc-security.md`.

## Actions

1. Harden authd: `use_password` or `ssl_agent_ca`, `ssl_verify_host yes`, and agent-side `server_ca_path`; never expose 1515 to the internet.
2. Encrypt manager and indexer volumes and snapshot buckets; protect `client.keys`.
3. Replace installer demo certificates with a private CA and short-lived leaves.
4. Front the dashboard and API with an OpenSSL 3.5+ reverse proxy for hybrid TLS.

## Verification gaps

- At-rest options, API TLS versions, bundled OpenSSL version, and the effect of `ssl_auto_negotiate` on TLS 1.3 were not stated in the page read.

## Sources

- https://documentation.wazuh.com/4.14/user-manual/reference/ossec-conf/auth.html
- https://documentation.wazuh.com/current/user-manual/reference/wazuh-manager-conf/remote.html
- https://documentation.wazuh.com/current/release-notes/release-5-0-0.html
