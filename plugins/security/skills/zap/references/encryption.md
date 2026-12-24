# ZAP Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the running ZAP version and add-ons.

## Storage encryption

- ZAP is a local tool: it stores sessions (requests, responses, alerts), configuration and the generated root CA on the host. Encryption of session files and `config.xml` is not stated in ZAP docs; treat them as plaintext and rely on disk encryption.
- **Root CA private key:** ZAP generates a root CA on first run. The certificate and key travel in `config.xml` in the ZAP home directory (copy it to move the CA), or via `-certfulldump <path>` / `-certload <path>`. Imported PEM files must contain the certificate and the **unencrypted** private key.
- Docs state the generated root CA and issued certificates are 2048-bit RSA "with SHA1"; root valid one year by default, issued certificates 368 days.
- Captured traffic contains whatever the target sent: session tokens, credentials and PII from authenticated scans. CI artifacts (reports, session dumps) inherit that sensitivity.

## Transport encryption

- ZAP is a man-in-the-middle proxy: it terminates the client's TLS with certificates issued from its root CA, then opens its own TLS to the target. The two legs are negotiated independently.
- Outbound TLS uses the Java runtime ZAP runs on (ZAP needs Java 17+; the HTTPS Info add-on needs Java 21+). There is no JDK sibling skill in this marketplace; check your JDK's TLS defaults.
- The Network add-on exposes Connection, Client Certificates (PKCS#11, PKCS#12), Local Servers/Proxies and Server Certificates options; TLS protocol option names and defaults were not on the index page read.
- The vendor warns: anyone holding the root certificate can "smuggle data into your system"; never trust the ZAP root on production machines.
- ZAP API/daemon mode: protect the API with an API key and bind to localhost or a CI-private network.

## Post-quantum status

- No ZAP documentation reports the negotiated TLS key-exchange group or PQC. The HTTPS Info add-on (DeepViolet library, re-released 2026) shows negotiated cipher suites, strength ratings and the certificate chain; named groups and ML-KEM are not mentioned.
- Hybrid ML-KEM in JDK TLS is on by default in JDK 27+ and 25.0.5+ (JEP 527), so on an older JDK ZAP cannot negotiate or observe ML-KEM. Probe PQC with `openssl s_client -groups X25519MLKEM768` (OpenSSL 3.5+).

## Actions

1. Never install the ZAP root CA in a production or personal trust store; use a dedicated browser profile or container.
2. Protect `config.xml` and certificate dumps like a CA private key; regenerate the root per engagement or CI run.
3. Encrypt hosts and CI artifact storage that hold ZAP sessions and reports; set retention.
4. Set an API key and restrict the daemon's listen address.
5. Use HTTPS Info for cipher/certificate posture and a dedicated probe for PQC.

## Verification gaps

- Whether current releases still sign the generated CA with SHA-1 (docs page may lag code); TLS protocol options and defaults in the Connection screen; session file encryption: not confirmed as of 2026-12-05.

## Sources

- https://www.zaproxy.org/docs/desktop/addons/network/options/servercertificates/ (fetched 2026-12-05)
- https://www.zaproxy.org/docs/desktop/addons/network/options/ (fetched 2026-12-05)
- https://www.zaproxy.org/blog/2026-03-19-introducing-deepviolet/ (fetched 2026-12-05)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
