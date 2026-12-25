# Microsoft Intune Encryption and Post-Quantum Status

> Baseline from vendor documentation fetched 2026-12-24, except where a source is dated otherwise. Documentation baseline, not a runtime audit: verify in your tenant.

## Storage encryption

### Service data

> Source: https://learn.microsoft.com/en-us/intune/privacy/data-handling/data-storage-processing

- The Intune data storage page does not state an at-rest algorithm, key hierarchy, or customer-managed key option.
- Data location follows the Entra directory country or region, with exceptions such as support and notification email.

> Source: https://learn.microsoft.com/en-us/compliance/assurance/assurance-encryption

- Microsoft states in general terms that its online services encrypt customer content with BitLocker volume encryption plus application-layer encryption. That page does not name Intune. Do not present it as an Intune-specific commitment.

### App packages and app data

> Source: https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool/blob/master/README.md

- `.intunewin` content is encrypted, but the package includes the decryption information. It gives no confidentiality to someone who holds the file.

> Source: https://learn.microsoft.com/en-us/intune/app-management/protection/data-protection-framework

- App protection Level 1 requires org data encryption on iOS and Android. The page does not name an algorithm.

### BitLocker through Intune

> Source: https://learn.microsoft.com/en-us/intune/intune-service/protect/encrypt-devices

- Silent encryption needs Windows 10 1803+ (administrators) or 1809+ (standard users) or Windows 11, Entra join or hybrid join, TPM 1.2+, native UEFI, Secure Boot, and WinRE.
- A TPM startup PIN or startup key breaks silent enablement. Set both to Do not allow.
- In the disk encryption profile, set Require Device Encryption to Enabled, Allow Warning For Other Disk Encryption to Disabled, and Allow Standard User Encryption to Enabled.
- Use the endpoint security disk encryption profile. The settings catalog lacks the TPM startup controls.
- Modern Standby devices get used-space-only encryption. To require full encryption, set "Enforce drive encryption type on operating system drives". Check with `powercfg /a` and `manage-bde -status c:`.
- Silent enablement escrows the recovery key to Entra ID before it encrypts. A device object holds at most 200 recovery keys; beyond that, silent encryption fails.
- Reading keys needs `microsoft.directory/bitlockerKeys/key/read` and is audited.
- Deleting the Intune object of an Entra joined device suspends BitLocker on its OS volume.

### Cloud PKI keys

> Source: https://learn.microsoft.com/en-us/intune/cloud-pki/

- Licensed CAs keep keys in Azure Managed HSM. CAs created during a trial use software keys. Create production CAs after licensing, not from the trial.
- Limit: 3 CAs per tenant, counting root, issuing, and bring-your-own CA.
- CRLs are valid for 7 days and republished every 3.5 days and on revocation. Relying parties can hold a cached CRL, so revocation alone is not an instant block.

## Transport encryption

> Source: https://learn.microsoft.com/en-us/intune/fundamentals/endpoints

- Client traffic uses HTTPS on 443. Some endpoints also need TCP 80, so port 443 alone is not a complete rule. Delivery Optimization peers use TCP 7680.
- Do not apply TLS inspection to `*.manage.microsoft.com`, `*.dm.microsoft.com`, Device Health Attestation, Defender for Endpoint, EPM, or Microsoft Store API endpoints. It is unsupported.
- Some tasks need unauthenticated proxy access to `manage.microsoft.com`, `*.azureedge.net`, and `graph.microsoft.com`.
- Allow HTTP partial responses for scripts and Win32 apps. Windows device actions need WNS (`*.notify.windows.com`, `*.wns.windows.com`).
- The page does not give a minimum TLS version or cipher suites for the service.

> Source: https://learn.microsoft.com/en-us/windows/win32/secauthn/protocols-in-tls-ssl--schannel-ssp-

- Windows 11 lists TLS 1.0 to 1.3 as enabled by default. Disable TLS 1.0 and 1.1 by policy after checking old applications.

## Post-quantum status

> Source: https://learn.microsoft.com/en-us/intune/cloud-pki/

- Cloud PKI offers RSA 2048, 3072, and 4096 with SHA-256, SHA-384, or SHA-512. No elliptic-curve or post-quantum option is listed.
- The Intune pages reviewed say nothing about post-quantum support. No dedicated search was run, so treat this as unknown.

> Source: https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later

- Schannel hybrid ML-KEM groups are for TLS 1.3 only and off by default. Client capability does not show that Intune endpoints negotiate them.

## Actions

1. Exempt the listed Intune endpoints from TLS inspection and give the SYSTEM account a proxy path.
2. Confirm BitLocker state and recovery key escrow in Devices > Monitor > Encryption report before retiring other key stores.
3. Turn on client-driven recovery password rotation, and limit who can read recovery keys.
4. Recreate any Cloud PKI CA that was made during a trial before issuing production certificates.
5. Inventory certificate profiles by algorithm and lifetime for later post-quantum migration.

## Verification gaps

- Intune-specific at-rest algorithm and customer-managed keys: not stated in the pages read as of 2026-12-24.
- Minimum TLS version and cipher suites for Intune endpoints: not stated.
- Default BitLocker cipher and key length: not named on the Intune page. Set and verify it explicitly.
- Post-quantum roadmap for Intune or Cloud PKI: not found; no dedicated search.

## Sources

- https://learn.microsoft.com/en-us/intune/privacy/data-handling/data-storage-processing (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/compliance/assurance/assurance-encryption (fetched 2026-12-24)
- https://github.com/microsoft/Microsoft-Win32-Content-Prep-Tool/blob/master/README.md (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/intune/app-management/protection/data-protection-framework (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/intune/intune-service/protect/encrypt-devices (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/intune/cloud-pki/ (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/intune/fundamentals/endpoints (fetched 2026-12-24)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/protocols-in-tls-ssl--schannel-ssp- (fetched 2026-12-05)
- https://learn.microsoft.com/en-us/windows/win32/secauthn/tls-supported-groups-in-windows-11-24h2-and-later (fetched 2026-12-05)

Fetched: 2026-12-24
