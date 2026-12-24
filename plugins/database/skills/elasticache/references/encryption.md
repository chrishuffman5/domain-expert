# Amazon ElastiCache Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- Supported: Valkey 7.2+, Redis OSS 4.0.10+; Memcached on serverless only.
- Keys: AWS-owned key or customer-managed **symmetric** KMS key.
- General cipher not stated; XTS-AES-256 is named for i8ge NVMe instances.
- **Node-based clusters: at-rest encryption is set at creation only.** Always on for serverless.

## Transport encryption

- Valkey and Redis OSS: minimum TLS 1.2 from April 28, 2026. Memcached 1.6.12+: TLS 1.2 and 1.3. Public endpoints: TLS 1.3 only.
- No mutual TLS.
- Node-based: must be enabled. **AWS now allows enabling in-transit encryption on existing Valkey 7.2+ and Redis OSS 7+ clusters** (via `TransitEncryptionMode=preferred`, migrate clients, then `required`). Older engines still need a new cluster.
- Always on for serverless.

```bash
aws elasticache modify-replication-group --replication-group-id my-rg \
  --transit-encryption-enabled --transit-encryption-mode preferred --apply-immediately
# after all clients use TLS:
aws elasticache modify-replication-group --replication-group-id my-rg \
  --transit-encryption-mode required --apply-immediately
```

## Post-quantum status

- AWS lists ElastiCache PQ support for the **control plane only**; the data plane (client to cache) is not PQ.

## Actions

1. Enable at-rest encryption at creation; it cannot be added to node-based clusters later.
2. Move existing Valkey 7.2+ / Redis OSS 7+ clusters to `required` transit encryption.
3. Treat cache traffic as classically protected for PQC planning.

## Verification gaps

- General at-rest cipher not stated.

## Sources

- https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/at-rest-encryption.html
- https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/in-transit-encryption.html
- https://aws.amazon.com/security/post-quantum-cryptography/aws-pq-readiness-confidentiality/
