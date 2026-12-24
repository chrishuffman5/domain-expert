# Google BigQuery Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Always on, AES (key size not stated on the page read). Google-managed key-encryption keys, or customer-managed keys (CMEK) in Cloud KMS.
- Set a dataset default CMEK so new tables inherit it: `bq update --default_kms_key=projects/.../cryptoKeys/k dataset`.

## Transport encryption

- Client to Google edge: TLS; versions not stated on the page read. Edge uses BoringSSL.
- Internal Google traffic: ALTS, AES-128-GCM by default.

## Post-quantum status

- Google documents that the **internal ALTS handshake** uses a combined elliptic-curve and quantum-safe exchange, ML-KEM among the algorithms.
- Client-to-edge PQ status is not stated on the page read.

## Actions

1. Use CMEK for regulated datasets; set dataset defaults.
2. Treat client-to-edge as unconfirmed for PQ until Google documents it.

## Sources

- https://docs.cloud.google.com/bigquery/docs/encryption-at-rest
- https://docs.cloud.google.com/docs/security/encryption-in-transit
