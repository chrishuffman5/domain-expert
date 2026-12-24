# Elastic Stack (ELK) Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the stack version and deployment type in use.

Read this for: at-rest encryption per deployment type (Cloud Hosted, Serverless, ECE, ECK, self-managed), customer-managed keys, Elasticsearch TLS versions and JDK dependence, PQ exposure per component, actions.

## Storage encryption

- **Elastic Cloud Hosted:** data, objects and settings encrypted at rest by default with Elastic-managed encryption. The algorithm is not named.
- **Customer-managed key (Hosted):** AWS KMS, Azure Key Vault or Google Cloud KMS (external key stores such as CipherTrust supported per provider). Envelope model: your key wraps the data encryption keys. Protects deployment data and snapshots. Add at creation or to an existing deployment; once set it cannot be edited or removed (yet). AWS keys rotate automatically every 31 days.
- **Key revocation:** within 30 minutes Elastic Cloud locks the deployment's data directories; restoring the key resumes; permanent revocation crypto-shreds the data.
- **Snapshots in your own repository** are not encrypted with the CMK; encrypt the bucket/filesystem yourself.
- **Serverless:** encrypted at rest by default, fully managed by Elastic.
- **ECE, ECK, self-managed:** "no encryption at rest out of the box". Use disk-level encryption (dm-crypt or similar) on every data node; Elastic does not support disk-encryption issues.
- **Secrets:** keep passwords and keys in the Elasticsearch/Kibana keystores; enable Kibana encrypted saved objects (set a stable encryption key in `kibana.yml`) so connector and alerting secrets are encrypted.

## Transport encryption

- **Elasticsearch (HTTP 9200, transport 9300):** TLS via the JDK. TLS 1.2 and 1.3 are enabled by default on every supported JDK including the bundled one; TLS 1.0/1.1 and SSLv3 are disabled by default. A JDK-enabled version is used only if listed in `ssl.supported_protocols`. Re-enabling 1.0/1.1 requires editing `jdk.tls.disabledAlgorithms` via `es.java.security`: never do it.
- **Kibana:** Node.js/OpenSSL for its HTTPS server and the connection to Elasticsearch.
- **Beats, Elastic Agent, Fleet Server, APM Server:** Go `crypto/tls`, configured with `ssl.*` output settings.
- **Logstash:** JDK, like Elasticsearch.
- Require TLS on both the HTTP and transport layers, with verified certificates on every client (`verification_mode: full`; key not re-fetched this round [UNVERIFIED]).

## Post-quantum status

- No Elastic PQC statement found on the pages read. PQ is inherited per component runtime:
  - Elasticsearch and Logstash (bundled JDK): hybrid by default on JDK 27+ and 25.0.5+ (JEP 527). Elasticsearch 9.5.5+ and 9.6, and the current 9.4.10 and 8.19.27, bundle JDK 27 (Elastic source, checked 2026-12-24), so they inherit the hybrid default; 9.5.0 to 9.5.4 bundle JDK 26 and stay classical. Verify with `GET /_nodes/jvm`. Check Logstash's bundled JDK separately (21.x is classical).
  - Kibana: Node 22.20+/24.9+ bundle OpenSSL 3.5, which offers `X25519MLKEM768` by default; check the Node version Kibana ships.
  - Beats/Elastic Agent/Fleet Server: Go 1.24+ with go.mod `go` >= 1.24 offers hybrid by default.
- Elastic Cloud endpoint PQ support is not documented. At-rest encryption is symmetric.

## Actions

1. Self-managed/ECE/ECK: encrypt every data-node disk and snapshot repository.
2. Elastic Cloud Hosted with regulated data: add a CMK (cannot be removed later, so plan the key's lifecycle first).
3. Keep `ssl.supported_protocols` at TLS 1.2/1.3 and never re-enable 1.0/1.1; never set a classical-only `jdk.tls.namedGroups`.
4. Set a stable Kibana saved-objects encryption key and keep secrets in keystores.
5. Prioritize Agent/Beats-to-Logstash/Elasticsearch and cross-cluster links for PQ (raw logs); front Kibana/Fleet with a PQ-capable proxy until the JDK supports hybrids. Verify with `openssl s_client -connect <host>:9200 -tls1_3 -groups X25519MLKEM768`.

## Verification gaps

- Elastic-managed at-rest algorithm and Cloud endpoint TLS groups: not stated as of 2026-12-05.
- Go version of current Beats/Agent builds and Node version bundled with Kibana: not checked this round.

## Sources

- https://www.elastic.co/docs/deploy-manage/security/data-security (fetched 2026-12-05)
- https://www.elastic.co/docs/deploy-manage/security/encrypt-deployment-with-customer-managed-encryption-key (fetched 2026-12-05)
- https://www.elastic.co/docs/deploy-manage/security/supported-ssltls-versions-by-jdk-version (fetched 2026-12-05)
- https://www.elastic.co/guide/en/elasticsearch/reference/current/security-settings.html (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
