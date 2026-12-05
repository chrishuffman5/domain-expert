# Falcon LogScale Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- Self-hosted, local disk: segment files are built in the local data directory; the docs read do not describe LogScale encryption of local segments. Use volume/disk encryption.
- Self-hosted, bucket storage (S3, GCS, Azure Blob): copies are optionally encrypted by LogScale with AES-256 during upload. Each file gets its own key derived from a seed string: `S3_STORAGE_ENCRYPTION_KEY`, `GCP_STORAGE_ENCRYPTION_KEY` or `AZURE_STORAGE_ENCRYPTION_KEY`. The seed is kept in global cluster data, and LogScale tracks which seed encrypted each file, so seed changes are handled.
- On S3 you can use LogScale encryption, AWS server-side encryption, or both; if the bucket enforces SSE, LogScale's own layer can be disabled (`BUCKET_STORAGE_SSE_COMPATIBLE` is related).
- Kafka (and ZooKeeper before 1.108) data: encryption at rest is Kafka's and the volume's concern.
- Falcon LogScale cloud (CrowdStrike-operated): no at-rest statement in the LogScale docs read; see the `crowdstrike` skill's encryption reference for CrowdStrike's public cloud statements.

## Transport encryption

- Outbound HTTPS (bucket storage, webhook actions, auth providers): TLS on with no configuration, Mozilla intermediate profile by default.
- Internal traffic (clients to LogScale, node to node, LogScale to Kafka/ZooKeeper): encrypted only when you supply a keystore and truststore (`TLS_KEYSTORE_LOCATION`, `TLS_TRUSTSTORE_LOCATION` and their `_PASSWORD`/`_TYPE`); `TLS_SERVER` turns on by default once a keystore is defined. Plaintext is the effective default.
- mTLS: `TLS_CLIENT_AUTH` default `false`. Protocols/ciphers: `TLS_PROTOCOLS`, `TLS_CIPHER_SUITES` (Java JSSE names; example lists TLSv1.2 and TLSv1.3). Store types JKS, PKCS12 (recommended), JCEKS.
- Kafka-to-Kafka TLS is configured separately in Kafka. TLS library: the JVM's JSSE.

## Post-quantum status

- No PQC statement in the LogScale TLS or bucket storage docs (2026-12-05).
- Self-hosted hybrid ML-KEM on the JVM needs JEP 527 (Candidate, unscheduled); put a PQC-capable proxy or ingress in front instead. Bucket AES-256 is not Shor-exposed.

## Actions

1. Configure keystore/truststore so internal and client traffic is TLS; set `TLS_CLIENT_AUTH=true` for node-to-node where feasible.
2. Set an `*_STORAGE_ENCRYPTION_KEY` seed (or enforce SSE-KMS) for bucket storage; store the seed in a secrets manager, since decryption needs it.
3. Enable TLS on Kafka listeners and inter-broker links.
4. Terminate external ingest and UI on a hybrid ML-KEM proxy/ingress.
5. Encrypt local data volumes.

## Verification gaps

- Default value of bucket encryption and of the seed: not stated on the bucket storage page.
- Local segment encryption and LogScale cloud at-rest/key custody: not stated in the docs read (2026-12-05).

## Sources

- https://library.humio.com/deployment/configuration-tls.html (fetched 2026-12-05)
- https://library.humio.com/deployment/cluster-management-storage-bucket.html (fetched 2026-12-05)
- https://library.humio.com/falcon-logscale-self-hosted/envar-s3_storage_encryption_key.html (located via search 2026-12-05, not fetched)
