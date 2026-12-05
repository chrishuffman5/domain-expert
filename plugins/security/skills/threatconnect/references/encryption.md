# ThreatConnect Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running version.

## Storage encryption

- **Cloud / Dedicated Cloud:** no ThreatConnect at-rest statement (algorithm, KMS, BYOK) was found on threatconnect.com or knowledge.threatconnect.com as of 2026-12-05 [UNVERIFIED]. Ask ThreatConnect for its security documentation or FedRAMP package.
- **On-premises:** the platform database and file stores sit on hosts you run; use volume encryption and encrypted backups.
- **Environment Server (playbook/app runtime):** sensitive values are kept in a local keychain encrypted with a master password, which must be supplied at every restart. Treat the master password as a secret; it is the key protecting app credentials on that host.

## Transport encryption

- Browser, API v3 and TAXII 2 endpoints: HTTPS on `https://{instance}.threatconnect.com`. TLS versions and groups are not stated in the pages read.
- **Environment Server to Dedicated Cloud:** outbound 443 (HTTPS, app downloads) and outbound 62000 to the message broker. By default 62000 is a raw TCP socket; set `queueTransport` to `websocket` to carry it over HTTP/S through a proxy. Browsers use `wss://<instance>:62000`.
- The Environment Server is Java: it trusts only certificates in `config/keystore.jks` shipped in the install bundle. If the instance certificate changes, older bundles fail with `SSLHandshakeException ... PKIX path building failed`; import the new root with `keytool` or use a new bundle's keystore.
- Private/self-signed CAs must be added to the Java `cacerts` store and the Python CA bundle used by apps.
- The broker token (`brokerToken`) authenticates the broker connection; it is not an encryption control.

## Post-quantum status

- No ThreatConnect PQC statement found (searches of threatconnect.com and knowledge.threatconnect.com, 2026-12-05).
- SaaS TLS is vendor-controlled. On-prem, PQ key exchange depends on the fronting proxy/load balancer (OpenSSL 3.5+ for X25519MLKEM768).
- The Java Environment Server cannot negotiate hybrid ML-KEM until its JDK does (pending JEP 527, Candidate, unscheduled); Python apps follow their OpenSSL build.

## Actions

1. Confirm with ThreatConnect whether broker port 62000 is TLS-protected in your deployment; if a proxy is in the path, use `queueTransport: websocket` over HTTPS.
2. Rotate and vault the Environment Server keychain master password; never script it in plain text.
3. Pin and refresh `keystore.jks` whenever the instance certificate rotates.
4. On-prem: front the platform with a TLS 1.3, hybrid-capable proxy and encrypt database volumes.

## Verification gaps

- SaaS at-rest encryption, key management, TLS versions and FIPS status not stated in the pages read as of 2026-12-05.
- Whether the raw socket on 62000 is encrypted is not stated in the Environment Server guide.
- `threatconnect.com/blog/...` URLs redirected to dataminr.com on 2026-12-05; the ownership change behind the redirect was not verified.

## Sources

- https://knowledge.threatconnect.com/docs/threatconnect-environment-server-installation-guide (fetched 2026-12-05)
- https://docs.threatconnect.com/en/latest/ (located via search 2026-12-05, not fetched)
