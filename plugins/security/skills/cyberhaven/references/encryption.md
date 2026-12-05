# Cyberhaven Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant and sensor version.

## Storage encryption

- **SaaS backend:** hosted on Google Cloud Platform. Cyberhaven states its storage "employs industry-leading data at rest encryption" and that key management uses "proven industry standards" on Google's key management infrastructure. No algorithm is named.
- **Residency:** SaaS data stored in North America (US data centers) by default; other regions on request where Google Cloud supports them.
- **Tenancy:** each customer gets dedicated resources.
- **Customer-managed keys (BYOK/HYOK):** not mentioned in the Security Policy as of 2026-12-05.
- **Endpoint:** sensor local caches and queued events: encryption not stated. Rely on OS disk encryption (BitLocker/FileVault) on endpoints.
- Lineage records, file copies and screenshots held in the tenant are long-lived sensitive data. Treat the tenant as a high-value store.

## Transport encryption

- **Endpoint sensors to backend:** "encrypted via the latest version of TLS" (no version, cipher or group list published).
- **Backend internal traffic:** containers talk over TLS and are isolated from external traffic through Google Cloud's VPN.
- **Browser extension and admin console:** HTTPS to the tenant; the browser's TLS stack negotiates, and whether Cyberhaven endpoints accept hybrid groups is not stated.
- **Sensor packages** are code-signed using Microsoft (Windows) and Apple (macOS) signing mechanisms.
- **Cloud app integrations (API connectors):** TLS to each SaaS API; the SaaS provider's endpoint decides the groups.

## Post-quantum status

- No PQC statement in Cyberhaven's Security Policy as of 2026-12-05.
- The backend runs on Google Cloud, whose load balancers offer `X25519MLKEM768` by default since Oct 2026 (see the `gcp` skill in the cloud-platforms plugin), but it is not documented whether Cyberhaven's tenant endpoints terminate on them. Probe it yourself.
- Sensor-to-cloud key exchange depends on the sensor's TLS library, which is not documented.

## Actions

1. Ask Cyberhaven in writing for: TLS versions and key-exchange groups on sensor, extension and console endpoints; at-rest algorithm and key ownership; BYOK availability; PQC roadmap. Record answers in your crypto inventory.
2. Probe the tenant endpoint: `openssl s_client -connect <tenant-endpoint>:443 -tls1_3 -groups X25519MLKEM768` (OpenSSL 3.5+) and check `Negotiated TLS1.3 group`.
3. Enforce disk encryption on every endpoint running the sensor.
4. Limit screenshot and file-copy capture to policies that need them, and set the shortest retention your investigations allow.
5. Keep sensor-to-cloud traffic out of TLS inspection only if Cyberhaven requires it, and log that exception.

## Verification gaps

- At-rest algorithm, key hierarchy and BYOK: not stated in the Security Policy as of 2026-12-05.
- TLS versions, cipher suites, named groups and certificate pinning for sensor and extension: not stated.
- Data retention defaults: not read for this baseline.

## Sources

- https://www.cyberhaven.com/legal/security-policy (fetched 2026-12-05)
