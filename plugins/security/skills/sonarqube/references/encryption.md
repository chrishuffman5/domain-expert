# SonarQube Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version (Server, Community Build or Cloud).

## Storage encryption

- **SonarQube Server / Community Build (self-managed):** state lives in the external database (see `architecture.md`), the Elasticsearch index on local disk, and the data/temp/log directories. SonarQube does not document its own at-rest encryption for these; rely on database TDE/volume encryption and disk encryption of the host.
- Settings encryption (secret key file used to encrypt property values such as passwords in `sonar.properties`) exists in SonarQube docs; the current key setting name and algorithm were not re-checked 2026-12-05 [UNVERIFIED].
- **SonarQube Cloud:** databases, snapshots and backups are "encrypted at rest to AES-256 standards, in all environments, with Sonar-managed keys". Logs sit in protected S3 buckets "encrypted with AWS-managed keys". No customer-managed key option is stated.
- Cloud hosting: EU default (AWS eu-central-1, Frankfurt), US option (us-east-1); backups in eu-west-1 / us-west-2. Only source from the most recent scans is stored; deleting a project deletes its source and issues.

## Transport encryption

- **Server:** "SonarQube only supports plain HTTP for inbound traffic, a reverse proxy is necessary to terminate SSL/TLS encryption." The proxy must set `X-Forwarded-Proto: https` (mandatory with HTTPS or SAML). Bind the web server to the proxy only with `sonar.web.host`; expose only the main port.
- TLS versions, ciphers and PQ groups are therefore decided by your reverse proxy (NGINX, Apache, IIS, a cloud load balancer), not by SonarQube. Use CA-signed certificates; self-signed needs extra client-side trust steps for scanners.
- Database (JDBC) and Data Center Edition search-node TLS: not covered on the proxy page read.
- **Cloud:** web UI, web APIs and scanner traffic "require using version 1.2 of the TLS protocol (older versions 1.0 and 1.1 are denied)". TLS 1.3 is not mentioned.

## Post-quantum status

- No Sonar statement on PQ TLS for SonarQube Cloud endpoints (trust center, 2026-12-05).
- For self-managed Server, PQ key exchange is whatever the reverse proxy negotiates (for example an OpenSSL 3.5+ based proxy offers hybrid `X25519MLKEM768`).
- Analysis rules flag weak crypto but not RSA-2048/P-256; CBOM output needs a community plugin. See the SKILL.md PQC section.

## Actions

1. Put every self-managed instance behind a TLS-terminating reverse proxy, set `X-Forwarded-Proto`, and restrict the web port with `sonar.web.host`.
2. Configure the proxy for TLS 1.2+ (1.3 preferred) and, where its TLS library supports it, hybrid ML-KEM groups first.
3. Encrypt the database (TDE or volume) and the SonarQube data directory; protect the settings-encryption secret key file.
4. On SonarQube Cloud, pick the EU or US region deliberately; key management is Sonar-managed only.
5. Treat scanner tokens as secrets in CI (masked variables, short lifetimes).

## Verification gaps

- Self-managed at-rest encryption, JDBC TLS and DCE inter-node TLS: not stated on the pages read (2026-12-05).
- Cloud TLS 1.3, customer-managed keys and PQ TLS: not stated.

## Sources

- https://docs.sonarsource.com/sonarqube-server/server-installation/network-security/securing-behind-proxy (fetched 2026-12-05)
- https://www.sonarsource.com/trust-center/ (fetched 2026-12-05)
- https://docs.sonarsource.com/sonarqube-server/server-installation/networking-requirements (located via search 2026-12-05, not fetched)
