# Splunk Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify with `splunk btool` against the running version.

## Storage encryption

- **Splunk Enterprise (self-managed):** no native index (bucket) encryption is described on the pages read; use OS/volume encryption on indexers and search heads, and server-side encryption on SmartStore buckets (S3/Azure/GCS) [UNVERIFIED: not stated on the pages read 2026-12-05].
- Passwords in `.conf` files are encrypted with the instance's `splunk.secret` key (`$SPLUNK_HOME/etc/auth/splunk.secret`) [UNVERIFIED: not re-fetched 2026-12-05]. Protect and back up that file; cluster members that share secrets need the same one.
- FIPS 140-3 approved suites are listed under Transport encryption.
- **Splunk Cloud Platform:** Splunk-operated storage; Enterprise Managed Encryption Keys (EMEK) let customers supply their own key (located via search 2026-12-05, not fetched; check edition and region eligibility).

## Transport encryption

- **10.4.0+:** "supports both Transport Layer Security (TLS) versions 1.2 and 1.3 by default"; default `sslVersions` changed from `tls1.2` to `tls1.2,tls1.3`. SSLv2/SSLv3 always off; TLS 1.0/1.1 off by default (temporary re-enable: `deprecatedTlsVersionSupport = true` in `[sslConfig]`, logged as a warning).
- Defaults: TLS 1.2 `cipherSuite` is ECDHE AES-GCM/AES-SHA256 suites; `ecdhCurves = prime256v1, secp384r1, secp521r1`. TLS 1.3 `[tls1.3]` ciphers `TLS_AES_256_GCM_SHA384:TLS_CHACHA20_POLY1305_SHA256:TLS_AES_128_GCM_SHA256`; groups set with `groups`.
- FIPS 140-3: only AES-GCM suites and `secp384r1`/`secp256r1` are approved; drop ChaCha20.
- Channels: splunkd management (8089), Splunk Web, S2S (`splunktcp-ssl` / `outputs.conf`), HEC, KV Store, cluster replication; per-channel certificate setup is in Splunk's TLS certificate docs. Replace any shipped default certificates with your own CA's certificates and enable peer verification on S2S [UNVERIFIED: default-cert behavior not on the page read].
- LDAP: `TLS_PROTOCOL_MIN 3.3` = TLS 1.2, `3.4` = TLS 1.3 (needs an OpenLDAP with TLS 1.3).
- TLS library: Splunk's bundled OpenSSL (version not stated on the 10.4 TLS page); Go sidecars use Go `crypto/tls`; KV Store uses MongoDB's stack.

## Post-quantum status

- 10.4+ offers ML-KEM groups on TLS 1.3 only (hybrid `X25519MLKEM768`, `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`; pure `MLKEM*`) for HEC, S2S, splunkd and Splunk Web. Not in FIPS mode, KV Store or CLI; Go sidecars only `X25519MLKEM768`. Splunk Cloud PQ status not stated.
- Details, config and verification: `pqc-security.md`.

## Actions

1. Upgrade indexers then forwarders to 10.4+, keep `sslVersions = tls1.2, tls1.3` (move to `tls1.3` when every peer supports it), and set `[tls1.3] groups` with a hybrid group first.
2. Enable TLS with your own CA certificates and certificate verification on S2S, HEC, management and Splunk Web.
3. Encrypt indexer/search-head volumes and SmartStore buckets; protect `splunk.secret`.
4. Decide FIPS vs PQC per environment and record it.
5. On Splunk Cloud, evaluate EMEK if customer-held keys are required.

## Verification gaps

- Native at-rest index encryption, `splunk.secret` mechanics, default certificate behavior and bundled OpenSSL version: not stated on the 10.4 TLS page (2026-12-05).
- Splunk Cloud at-rest algorithm and PQ TLS: not fetched.

## Sources

- https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/install-splunk-enterprise-securely/about-tls-encryption-and-cipher-suites (fetched 2026-12-05)
- https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/post-quantum-cryptography-support-in-splunk-enterprise-10.4 (fetched 2026-12-04)
- https://help.splunk.com/en/splunk-enterprise/administer/manage-users-and-security/10.4/secure-splunk-platform-communications-with-transport-layer-security-certificates/configure-tls-certificates-for-inter-splunk-communication (located via search 2026-12-05, not fetched)
- https://help.splunk.com/en/splunk-cloud-platform/administer/manage-users-and-security/10.5.2605/manage-credentials-and-keys/secure-data-with-enterprise-managed-encryption-keys (located via search 2026-12-05, not fetched)
- https://www.splunk.com/en_us/about-splunk/splunk-data-security-and-privacy/cloud-security-at-splunk.html (located via search 2026-12-05, not fetched)
