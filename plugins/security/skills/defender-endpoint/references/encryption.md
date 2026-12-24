# Microsoft Defender for Endpoint Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-05. Documentation baseline, not a runtime audit: verify against your tenant and sensor versions.

## Storage encryption

- **Service data:** stored in a customer-dedicated, segregated tenant in Microsoft Azure, in the tenant's geolocation chosen at provisioning (EU, UK, US, Australia, Switzerland, India or UAE). The Defender tenant region cannot be moved after creation. Components fail over to a paired region in the same geography; UAE Synapse-dependent workloads are zonal only.
- **Retention:** 180 days in the portal; advanced hunting 30 days; inactive devices kept up to 180 days; data erased no later than 180 days after contract end.
- **Encryption at rest:** the MDE and Defender XDR data storage pages do not state the algorithm, key hierarchy or a customer-managed key option as of 2026-12-05.
- **Streamed copies** (Sentinel, Log Analytics, Event Hubs, storage) follow the destination's encryption; for Log Analytics CMK see `defender-cloud`.
- **On the device:** sensor caches and quarantine are local; their encryption is not documented. Enforce BitLocker/FileVault/LUKS on endpoints.

## Transport encryption

- **Sensor to cloud:** HTTPS from the OS or Defender client services. On Windows the TLS stack is SChannel; Linux, macOS and mobile TLS libraries are not stated in pages read.
- **No TLS inspection:** for streamlined connectivity, exclude `*.endpoint.security.microsoft.com` (`*.endpoint.security.microsoft.us` for US Gov) from SSL/TLS inspection and MITM proxying, or onboarding and connectivity fail. For standard connectivity, exclude only the listed Defender blob URLs, never all of `*.blob.core.windows.net`.
- **Proxies** must not require authentication for Defender destinations; a system-wide proxy is recommended.
- **Disconnected Windows devices** must update certificate trust lists offline from an internal file or web server.
- TLS versions and cipher suites required by MDE endpoints: not stated on the network configuration page.

## Post-quantum status

- Microsoft does not document PQC for the MDE sensor-to-cloud channel as of 2026-12-05.
- Windows SChannel ML-KEM groups (`x25519_mlkem768`, `secp256r1_mlkem768`, `secp384r1_mlkem1024`) are TLS 1.3 only and disabled by default; minimum builds are Windows 11 24H2/25H2 26100.8514, 26H2 28000.2173 and Windows Server 2025 29550 (Learn, fetched 2026-12-05). Whether MDE cloud endpoints accept them is not stated.
- DVM certificate inventory and `DeviceTvmCertificateInfo` give a classical-certificate inventory for Windows devices (see Actions).

## Actions

1. Run DVM certificate inventory (DVM Standalone, or the DVM add-on for MDE Plan 2). In advanced hunting, summarize `DeviceTvmCertificateInfo` by `SignatureAlgorithm` and `KeySize` (both string columns). Only certificates in the Windows local machine store are covered.
2. Use `DeviceTvmSoftwareInventory` to find OpenSSL below 3.5 and OpenSSH below 10.0, which cannot negotiate ML-KEM by default.
3. Pilot SChannel ML-KEM groups (ECC Curve Order policy or TLS cmdlets) on a ring that includes MDE connectivity tests before fleet rollout; larger ClientHello messages can break middleboxes.
4. Keep Defender URLs out of TLS inspection exactly as Microsoft lists them, and no wider.
5. Choose the Defender tenant geography deliberately at provisioning; it cannot be moved.

## Verification gaps

- At-rest algorithm and CMK for MDE service data: not stated on the data storage pages as of 2026-12-05.
- TLS versions, suites and named groups on MDE endpoints and the non-Windows sensors' TLS libraries: not stated in pages read.

## Sources

- https://learn.microsoft.com/en-us/defender-endpoint/data-storage-privacy (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/defender-xdr/data-privacy (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/defender-endpoint/configure-environment (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)
- https://learn.microsoft.com/defender-vulnerability-management/tvm-certificate-inventory (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/defender-xdr/advanced-hunting-devicetvmcertificateinfo-table (fetched 2026-12-05)
