# OpenSearch Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Self-managed: not covered in the pages read; use volume encryption.
- Amazon OpenSearch Service: AES-256 with AWS KMS (symmetric keys only). Covers indexes, logs, swap, automated snapshots. **Not manual snapshots**: encrypt the S3 bucket.

## Transport encryption

- JDK TLS via the security plugin. PEM, JKS or PKCS12.
- Built-in protocol list: TLS 1.3, 1.2, 1.1 (the bundled JDK disables 1.1).
- **Transport (node-to-node) TLS is mandatory; REST TLS is optional.** Enable REST TLS.
- Amazon service node-to-node encryption: TLS 1.2.

```yaml
plugins.security.ssl.http.enabled: true
plugins.security.ssl.http.enabled_protocols: ["TLSv1.3", "TLSv1.2"]
plugins.security.ssl.transport.enabled_protocols: ["TLSv1.3", "TLSv1.2"]
```

## Post-quantum status

- JVM engine: key exchange comes from the JDK. OpenJDK JEP 527 (hybrid X25519MLKEM768 as preferred default group) is still Candidate with no delivery release. One third-party test reported Amazon Corretto 27 negotiating X25519MLKEM768; treat JVM PQ support as unconfirmed until your JDK vendor documents it. Amazon OpenSearch Service is not listed on AWS's PQ readiness page.

## Actions

1. Enable REST TLS; drop TLS 1.1 from the protocol list explicitly.
2. On the Amazon service, enable encryption at rest and node-to-node at domain creation, and encrypt manual-snapshot buckets.

## Sources

- https://docs.opensearch.org/latest/security/configuration/tls/
- https://docs.aws.amazon.com/opensearch-service/latest/developerguide/encryption-at-rest.html
- https://docs.aws.amazon.com/opensearch-service/latest/developerguide/ntn.html
