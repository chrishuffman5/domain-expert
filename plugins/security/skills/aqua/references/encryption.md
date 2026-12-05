# Aqua Security Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Aqua SaaS:** Aqua's public trust pages (Security, Trust Center) make only a general data-protection commitment; no at-rest algorithm, KMS or customer-managed-key (BYOK) option is stated as of 2026-12-05. Ask Aqua for the SOC 2 report or security whitepaper.
- **Self-hosted:** the Console and Gateway keep state in PostgreSQL (configuration, audit and pubsub databases). Aqua adds no database encryption of its own in the Helm chart; encrypt the volume or use a managed PostgreSQL with storage encryption.
- **DB passwords:** `global.db.passwordFromSecret.enabled` (default `false`) loads them from a Kubernetes Secret; otherwise `global.db.external.password` is plain text in Helm values. Enable Secret loading and etcd encryption at rest (see the `containers:kubernetes` skill).
- Enforcers keep no customer data store of note; Trivy keeps a local vulnerability DB cache (public data).

## Transport encryption

Helm chart defaults (`aquasecurity/aqua-helm`, `server` chart):

| Channel | Setting | Default |
|---|---|---|
| Console web UI | `web.TLS.enabled` + `web.TLS.secretName` | `false` |
| Gateway | `gateway.TLS.enabled` | `false` |
| Enforcer to Gateway mTLS | `gateway.TLS.aqua_verify_enforcer` (`1` enables) | `0` |
| Envoy listener / Envoy to Gateway | `envoy.TLS.listener.enabled`, `envoy.TLS.cluster.enabled` | `false` |
| Config / audit / pubsub DB | `global.db.ssl`, `global.db.auditssl`, `global.db.pubsubssl` | `false` |
| DB TLS mode | `global.db.sslmode` (allow, prefer, require, verify-ca, verify-full) | `require` |
| External DB CA cert | `global.db.externalDbCerts.enable` + `certSecretName` | `false` |

- Insecure defaults: every TLS toggle above is off in the chart. Without your own certs, traffic relies on whatever the ingress/service mesh provides.
- TLS versions, cipher settings and the TLS library Aqua components use are not stated in the chart README.
- SaaS: the TLS versions offered on Aqua SaaS endpoints are not stated on the pages read.

## Post-quantum status

- No PQC statement, roadmap, CBOM or quantum-vulnerable-crypto check found in Aqua or Trivy docs as of 2026-12-05.
- Self-hosted PQ key exchange depends on the TLS library Aqua ships in Console/Gateway, which Aqua does not document; test each listener with `openssl s_client -groups X25519MLKEM768`. Ingress or mesh in front of Aqua decides the client leg (see `containers:kubernetes`).
- Use Aqua/Trivy SBOMs to find workload images with OpenSSL below 3.5, Go below 1.24, or any JDK, since JDK hybrid TLS is pending JEP 527 (Candidate, no target release as of 2026-12; see SKILL.md PQC section).

## Actions

1. Turn on `web.TLS`, `gateway.TLS` and `gateway.TLS.aqua_verify_enforcer: "1"` in every self-hosted deployment.
2. Set `global.db.ssl`/`auditssl`/`pubsubssl: true` with `sslmode: verify-full` and `externalDbCerts` for external PostgreSQL.
3. Load DB passwords from Secrets (`passwordFromSecret`) and encrypt the PostgreSQL volume.
4. SaaS customers: obtain Aqua's at-rest and TLS statement and BYOK position in writing.

## Verification gaps

- Aqua SaaS at-rest algorithm, key custody, and BYOK: not stated on aquasec.com trust pages as of 2026-12-05.
- TLS minimum version / cipher configuration for Console and Gateway: not stated in the Helm README as of 2026-12-05.
- The README uses both `externalDbCerts` and `externalDBCerts`; check the chart's values.yaml.
- Most product docs (docs.aquasec.com) require a customer login and were not read.

## Sources

- https://github.com/aquasecurity/aqua-helm/blob/main/server/README.md (fetched 2026-12-05)
- https://www.aquasec.com/trust/security/ (fetched 2026-12-05)
- https://www.aquasec.com/trust/trust-center/ (located via search 2026-12-05, not fetched)
