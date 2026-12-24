# Google Cloud Pub/Sub Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your topics' `kmsKeyName` and the client runtimes you run.

## Storage encryption

- "By default, Pub/Sub encrypts customer content at rest" with Google-managed keys. The page read does not name the algorithm.
- Pub/Sub encrypts each incoming message individually as soon as it is received. **Message attributes are not encrypted at the application layer**: keep secrets in the data field.
- **CMEK (per topic)**: envelope encryption. Pub/Sub creates a DEK per topic (rotated about every six hours); Cloud KMS wraps it with the KEK set on the topic. Cloud EKM (external keys) is supported; Autokey can create key rings and keys on demand.
- Use **global** Cloud KMS keys for CMEK topics; regional keys only when a message storage policy restricts storage to that Region with `enforceInTransit`, or every client uses the same regional endpoint.
- Changing a topic's CMEK does **not** re-encrypt previously published messages.
- Key unavailable: publish and pull/StreamingPull fail with `FAILED_PRECONDITION`, push delivery stops; after the key returns, publishing recovers within 12 hours and delivery within 2 hours. Treat key disable/destroy as an outage switch.
- BigQuery and Cloud Storage subscriptions write into those services; at rest there, the destination dataset/bucket encryption settings apply (not stated on the Pub/Sub page read).

## Transport encryption

- Pub/Sub states every message is encrypted in transit as well as at rest; clients reach `pubsub.googleapis.com` (gRPC or REST) over TLS. Google-internal hops use ALTS.
- Push subscriptions: Pub/Sub POSTs to your HTTPS endpoint, so that leg uses your endpoint's TLS. Enable push authentication (Google-signed OIDC token) and verify it in the handler.
- Regional endpoints plus a message storage policy with `enforceInTransit` keep publish/subscribe traffic within allowed Regions.
- VPC Service Controls restricts which networks and identities can reach the API; it does not change TLS.

## Post-quantum status

- Google states that Google Cloud API endpoints, including `*.googleapis.com`, have implemented NIST ML-KEM (FIPS 203) in hybrid mode; Pub/Sub API traffic gets it when the client offers `X25519MLKEM768`.
- Clients must negotiate it: Go 1.24+ with `go 1.24`+ in `go.mod`, Node 22.20+/24.9+, Python/C++ on OpenSSL 3.5+ (or BoringSSL-based gRPC); JDK-native Java needs JDK 27+ or 25.0.5+ (JEP 527).
- Google-internal ALTS already has PQ confidentiality. Cloud KMS offers ML-KEM, ML-DSA and SLH-DSA keys (GA) for application-level use; CMEK KEKs for Pub/Sub are symmetric.
- Push endpoints are outside this: their PQ status is your server's TLS stack.

## Actions

1. Use CMEK on topics with regulated data (global Cloud KMS key, or Autokey); alert on KMS key state changes.
2. Move sensitive values out of message attributes into the data field, or encrypt them client-side.
3. Enable authenticated push and terminate push endpoints on a TLS 1.3 stack that offers `X25519MLKEM768`.
4. Upgrade client runtimes to PQ-capable versions and test with `openssl s_client -connect pubsub.googleapis.com:443 -tls1_3 -groups X25519MLKEM768`.
5. Pair regional endpoints with a message storage policy (`enforceInTransit`) where data residency matters.

## Verification gaps

- At-rest algorithm for Google-managed keys and Cloud HSM key protection level not stated on the Pub/Sub encryption page read.
- Snapshot coverage under CMEK not stated.
- Minimum TLS version for `pubsub.googleapis.com` not stated on the pages read.

## Sources

- https://docs.cloud.google.com/pubsub/docs/encryption (fetched 2026-12-05)
- https://cloud.google.com/blog/products/identity-security/pqc-in-plaintext-google-clouds-post-quantum-cryptography-roadmap (fetched 2026-12-05)
- https://docs.cloud.google.com/docs/security/encryption-in-transit (verified by an earlier round: GCP LBs hybrid ML-KEM default since Oct 2026, ALTS ML-KEM)
- https://cloud.google.com/pubsub/docs/cmek (located via search 2026-12-05, not fetched)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
