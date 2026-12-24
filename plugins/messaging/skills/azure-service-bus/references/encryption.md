# Azure Service Bus Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against the namespace's settings and the client stacks you run.

## Storage encryption

- Data at rest is encrypted by Microsoft by default with AES-256 (Azure Storage Service Encryption) [UNVERIFIED: Service Bus at-rest page not fetched in this pass].
- Customer-managed keys (Azure Key Vault) are a **Premium tier** feature, set per namespace [UNVERIFIED: CMK page not fetched in this pass]. Basic/Standard rely on Microsoft-managed keys only.
- Geo-disaster recovery and geo-replication copy data to a secondary namespace; give the secondary its own CMK configuration before failover.
- Payloads that must stay confidential beyond Microsoft's boundary need application-level (envelope) encryption before `SendMessageAsync`; Service Bus has no native client-side encryption.

## Transport encryption

- Endpoints: AMQP over TLS on 5671, AMQP over WebSockets on 443, HTTPS REST on 443 (`<namespace>.servicebus.windows.net`).
- "Azure Service Bus namespaces permit clients to send and receive data with TLS 1.2 and above." "Currently Azure Service Bus uses TLS 1.3 on public endpoints by default, but TLS 1.2 is still supported for backward compatibility."
- Raise the floor with the namespace property `MinimumTlsVersion` (Owner, Contributor or Azure Service Bus Data Owner role). A client below the floor completes the TLS handshake but its **request then fails** (401 in a trace); check every connected service first.
- Client TLS stack: .NET on Windows uses SChannel; .NET on Linux, Python and Node use OpenSSL; Java uses JSSE; Go uses `crypto/tls`.
- Private Endpoints keep traffic off the public internet; they do not change the TLS in use.

## Post-quantum status

- No hybrid ML-KEM statement for Service Bus endpoints found [UNVERIFIED]. The TLS 1.3 default on public endpoints is a prerequisite: TLS 1.2 can never carry ML-KEM.
- Windows SChannel groups `x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024` exist on Windows 11 24H2 / Server 2025 but are off by default; CNG ML-KEM/ML-DSA reached GA in KB5068861 (2025-11-11).
- Java clients need JDK 27+ or 25.0.5+ (JEP 527); Linux clients need OpenSSL 3.5+; Go clients need Go 1.24+ and `go 1.24`+ in `go.mod`.

## Actions

1. Set `MinimumTlsVersion` to 1.2 now, and to 1.3 once every client and connected Azure service is confirmed on TLS 1.3.
2. Production on Premium: configure a customer-managed key in Key Vault (with purge protection) and mirror it for the geo-DR secondary.
3. Prefer Microsoft Entra ID auth over SAS keys; SAS connection strings are bearer secrets that leak through logs.
4. Envelope-encrypt long-lived sensitive payloads at the application layer.
5. Inventory client stacks (SChannel, OpenSSL, JDK, Go) for the PQ prerequisites above and retest endpoints with `openssl s_client -groups X25519MLKEM768`.

## Verification gaps

- Service Bus at-rest algorithm, CMK tier restriction and CMK key types not re-fetched on 2026-12-05.
- Default `MinimumTlsVersion` for new namespaces not stated on the TLS page read.
- No Microsoft statement on hybrid ML-KEM for `*.servicebus.windows.net`.

## Sources

- https://learn.microsoft.com/en-us/azure/service-bus-messaging/transport-layer-security-enforce-minimum-version (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/azure/service-bus-messaging/transport-layer-security-configure-minimum-version (located via search 2026-12-05, not fetched)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (verified by an earlier round; SChannel groups off by default)
- https://support.microsoft.com/en-us/topic/november-11-2025-kb5068861-os-build-26100-7171-24e553d1-2338-433e-9cc3-61733148530c (verified by an earlier round)
- https://openjdk.org/jeps/527 (JEP 527). Delivery checked 2026-12-24 in the OpenJDK source: https://github.com/openjdk/jdk/blob/jdk-27-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java and https://github.com/openjdk/jdk25u/blob/jdk-25.0.5-ga/src/java.base/share/classes/sun/security/ssl/NamedGroup.java
