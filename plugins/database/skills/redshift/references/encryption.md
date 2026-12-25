# Amazon Redshift Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-04. Documentation baseline, not a runtime audit: verify against the running version. Cross-engine comparison and PQC planning context: `../../overview/references/encryption-pqc-briefing.md`.

## Storage encryption

- On by default for new clusters. Four-tier hierarchy: root key, cluster key, database key, data keys. AWS KMS; HSM only via CloudHSM Classic. Cipher not stated on the page read.
- A default-encrypted cluster can be changed to unencrypted. Guard against it with an SCP or Config rule.

## Transport encryption

- ACM certificates; ECDHE supported. FIPS mode via `use_fips_ssl`.
- **`require_ssl` is `true` by default** for newly created and restored clusters (`default.redshift-2.0`) and new workgroups since January 2025. Existing and custom parameter groups keep their own value.
- Minimum TLS 1.2 is enforced from October 31, 2026.

```bash
aws redshift modify-cluster-parameter-group --parameter-group-name my-pg \
  --parameters ParameterName=require_ssl,ParameterValue=true
```

## Post-quantum status

- Not listed on AWS's PQ readiness page.

## Actions

1. Verify `require_ssl=true` on every cluster and workgroup.
2. Block decryption of encrypted clusters by policy.

## Sources

- https://docs.aws.amazon.com/redshift/latest/mgmt/working-with-db-encryption.html
- https://docs.aws.amazon.com/redshift/latest/mgmt/security-encryption-in-transit.html
- https://docs.aws.amazon.com/redshift/latest/mgmt/connecting-ssl-support.html
- https://docs.aws.amazon.com/redshift/latest/mgmt/behavior-changes.html
