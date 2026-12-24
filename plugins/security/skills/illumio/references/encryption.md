# Illumio Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version. TLS facts come from the Core 24.2 Common Criteria guide (RHEL 9.4 FIPS mode, single-node PCE) and may differ in other releases.

## Storage encryption

- **PCE data** (policy, labels, workloads, the full flow map, API keys): at-rest encryption of the PCE databases is not addressed in the Common Criteria guide [UNVERIFIED]. Use encrypted volumes on PCE nodes and encrypt backups; Illumio SaaS at-rest/BYOK statements were not reached.
- **Keys on disk:** `web_service_private_key` must be PEM, unencrypted and not password-protected, so file permissions and disk encryption are its only protection.
- **Cluster secret:** `service_discovery_encryption_key` (16 bytes, base64, identical on every node) lives in the runtime config; protect it like a private key.

## Transport encryption

- **PCE TLS:** runtime parameter `min_tls_version` defaults to `tls1_2`. `insecure_tls_weak_ciphers_enabled` **defaults to `true`**; Illumio recommends `false` for most deployments.
- **Ports:** `front_end_https_port` 8443 (web console, REST API), `front_end_event_service_port` 8444 (defaults); the guide does not name which ports VENs use, though VENs connect to the front end on 8443 (see `architecture.md`); `front_end_management_https_port` can split admin traffic off.
- **Certificate:** X.509 PEM, SHA256WithRSA, RSA 2048+ (RSASSA-PSS not supported), EKU must include both TLS Web Server and TLS Web Client Authentication; set via `web_service_certificate` and `trusted_ca_bundle`.
- **TLS library:** PCE uses system OpenSSL (`libcrypto`/`libssl`); the evaluated platform follows the RHEL 9 OpenSSL FIPS provider. Metrics collection must be off (`metrics_collection_enabled: False`) in FIPS mode. See the `rhel` skill for crypto-policy behaviour.
- **PCE cluster:** multi-node clusters authenticate nodes with client certificates.
- **Remote syslog:** PCE TLS client supports `DHE_RSA_WITH_AES_128_GCM_SHA256`.
- **SecureConnect (workload IPsec):** Linux↔Linux IKEv2; Windows↔Windows and Windows↔Linux **IKEv1**. Auth is PSK (one random 64-character key per organization, shared by all workloads) or certificates (PCE does not issue them). Documented IKE proposals: `aes256-sha256-modp2048`, `aes256-sha1-modp2048`, `aes256-sha1-modp1024`, `aes256-sha384-prfsha384-ecp384`. ESP: `sha1-aes256`, `sha256-aes256`, `aes256`, `sha256-null`, `sha1-null!`. No AES-GCM, ML-KEM or FIPS mention.

## Post-quantum status

- No Illumio hybrid ML-KEM, ML-DSA PCE certificate, or PQ IKE option documented as of 2026-12-05. PCE TLS inherits the OS OpenSSL: on RHEL 10.1+ the DEFAULT policy offers hybrid groups, on RHEL 9 only with `DEFAULT:PQ` (untested with the PCE [UNVERIFIED]). SecureConnect is classical, and some proposals (modp1024, SHA-1, null ESP) are weak even today.
- Inventory, verification and hardening: `references/pqc-security.md`.

## Actions

1. Set `insecure_tls_weak_ciphers_enabled: false` on every PCE node and confirm `min_tls_version` is at least `tls1_2`.
2. SecureConnect: use certificate authority mode, not the org-wide PSK; avoid modp1024, SHA-1 and null-ESP proposals where the OS lets you pin them.
3. Keep PCE 8443/8444 on a management network or behind a PQ-capable load balancer for remote VENs.
4. Encrypt PCE node volumes and backups; restrict access to the runtime env file holding keys.
5. Get PQ data-in-transit from TLS 1.3 hybrid in the application or a PQ IPsec gateway, not SecureConnect.

## Verification gaps

- PCE database at-rest encryption, SaaS key management, Linux IPsec stack used by SecureConnect, how to restrict SecureConnect proposals, and TLS 1.3 support: not stated in the documents read as of 2026-12-05.

## Sources

- https://product-docs-repo.illumio.com/Tech-Docs/Core/24.2/Common_Criteria/lllumio_Core_Common_Criteria_Guide_24.2.20.pdf (fetched 2026-12-05)
- https://product-docs-repo.illumio.com/Tech-Docs/Core/26.1/Admin/out/en/pce-administration/connectivity-settings/secureconnect-setup.html (fetched 2026-12-05)
- https://product-docs-repo.illumio.com/Tech-Docs/Core/26.1/Install-Upgrade-Admin/out/en/ven-installation-and-upgrade/prepare-for-ven-installation/prerequisites-for-ven-installation.html (located via search 2026-12-05, not fetched)
