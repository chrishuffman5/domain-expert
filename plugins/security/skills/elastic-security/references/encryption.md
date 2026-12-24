# Elastic Security Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. Elasticsearch engine detail: `elasticsearch` skill (database plugin) `references/encryption.md`. Agent-side detail: `elastic-defend` skill.

## Storage encryption

- **Self-managed Elasticsearch: no built-in at-rest encryption** for indices (alerts, events, cases, timelines). Use volume encryption, and encrypt snapshot repositories separately (see the `elasticsearch` skill).
- **Elastic Cloud Hosted**: "By default, Elastic already encrypts your deployment data and snapshots at rest" (algorithm not stated). **Customer-managed keys** (AWS KMS, Azure Key Vault, Google Cloud KMS; external stores such as CipherTrust) need the **Enterprise subscription**. The CMK wraps data encryption keys; it cannot be changed or removed once set. Revoking it locks the deployment within 30 minutes and, if never restored, crypto-shreds the data. Snapshots in a custom repository are not covered by the CMK.
- **Kibana saved objects** (connector credentials such as PagerDuty keys and email passwords, plus rule actions): encrypted with `xpack.encryptedSavedObjects.encryptionKey` in `kibana.yml` (the docs placeholder says min 32 bytes; generate with `kibana-encryption-keys`). If it is unset, Kibana "might disable features that rely on encrypted saved objects". Rotate with `keyRotation.decryptionOnlyKeys`; existing objects are re-encrypted only on update or through the rotate API. Every Kibana instance on a cluster should use the same primary key. The algorithm is not named on the page.
- Elastic Agent policies on endpoints are encrypted on disk (see `elastic-defend`).

## Transport encryption

- **Elasticsearch HTTP and transport**: JDK TLS, auto-configured on first start (8.0+), TLS 1.2 and 1.3 enabled by default (see the `elasticsearch` skill).
- **Kibana**: Node.js TLS for the browser leg (`server.ssl.*`) and the Kibana-to-Elasticsearch leg; self-managed default for the browser leg not re-read (see gaps).
- **Elastic Agent / Fleet Server / Beats**: Go `crypto/tls`, default `[TLSv1.2, TLSv1.3]`, `verification_mode: full` (see `elastic-defend`).
- **Outbound connectors** (webhook, email, ticketing): TLS from Kibana's Node.js runtime.
- Elastic Cloud: Elastic-operated TLS endpoints.

## Post-quantum status

- Elastic publishes no PQC statement for Elastic Security. Each leg inherits its runtime: JDK (hybrid TLS needs JDK 27+ or 25.0.5+, JEP 527; Elasticsearch 9.5.5+ and 9.6 bundle JDK 27), Node.js (22.20+/24.9+ bundle OpenSSL 3.5; the Node version per Kibana release was not checked), Go (1.24+ default X25519MLKEM768 subject to the go.mod `go` line).
- Elastic Agent's `ssl.curve_types` lists only classical curves, so ML-KEM cannot be pinned there.
- The SKILL.md PQC section has the ECS/ES|QL inventory query for observing PQ adoption across monitored TLS traffic.

## Actions

1. Self-managed: set `xpack.encryptedSavedObjects.encryptionKey` (same value on every Kibana) and handle it as a secret; rotate with `decryptionOnlyKeys`, never by replacing it outright.
2. Self-managed: encrypt Elasticsearch data volumes and snapshot repositories; Elastic Cloud Enterprise tier: decide on a CMK and document the revocation runbook.
3. Enable TLS on the Kibana browser leg and keep Elasticsearch's auto-configured TLS; never disable `xpack.security`.
4. Front Kibana and Fleet Server with an OpenSSL 3.5+ proxy if harvest-now-decrypt-later matters before the JDK/Node runtimes offer hybrid groups.

## Verification gaps

- Saved-object encryption algorithm, Elastic Cloud default at-rest cipher and Serverless CMK support are not stated on the pages read (2026-12-05).
- Node.js version bundled with each Kibana release, and whether self-managed Kibana serves HTTPS to browsers by default, were not checked.

## Sources

- https://www.elastic.co/docs/deploy-manage/security/encrypt-deployment-with-customer-managed-encryption-key (fetched 2026-12-05)
- https://www.elastic.co/docs/deploy-manage/security/secure-saved-objects (fetched 2026-12-05)
- https://www.elastic.co/docs/reference/fleet/elastic-agent-ssl-configuration (fetched 2026-12-05)
- https://www.elastic.co/docs/deploy-manage/security (cited by the `elasticsearch` skill, fetched 2026-12-04)
- https://openjdk.org/jeps/527 (fetched 2026-12-05)
